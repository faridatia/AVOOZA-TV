import 'dart:convert';
import 'dart:typed_data';
import 'package:flutter/foundation.dart' show compute;
import 'package:http/http.dart' as http;

enum MediaKind { live, movie, series, radio }

class PlaylistEntry {
  final String name, url, group, logo;
  final MediaKind kind;
  final int added;
  final List<String> artworkAlternatives;
  const PlaylistEntry(this.name, this.url, this.group, this.logo, this.kind,{this.artworkAlternatives=const [],this.added=0});
}

Uri? webUri(String input) {
  final uri = Uri.tryParse(input.trim());
  return uri != null && (uri.scheme == 'https' || uri.scheme == 'http') &&
      uri.host.isNotEmpty && uri.userInfo.isEmpty ? uri : null;
}

/// Resolve only artwork advertised by the user's source. Preserve alternate
/// URLs so an unavailable first field does not hide a valid second one.
List<String> artworkUrls(Uri base, Iterable<Object?> values) {
  final candidates = <String>{};
  void add(Object? value, int depth) {
    if (depth > 4 || candidates.length >= 12) return;
    if (value is List) {
      for (final item in value.take(12)) { add(item,depth+1); }
      return;
    }
    if (value is Map) {
      for (final key in const ['url','src','image','image_url','poster','cover','path','file_path','original','large','medium']) {
        add(value[key],depth+1);
      }
      return;
    }
    if (value is! String) return;
    var raw = value.trim().replaceAll('&amp;', '&');
    if (raw.isEmpty || ['null','none','n/a','0','-','undefined','false','no image'].contains(raw.toLowerCase())) return;
    if (raw.startsWith('http%3A') || raw.startsWith('https%3A') ||
        raw.startsWith('http%3a') || raw.startsWith('https%3a')) {
      try { raw = Uri.decodeComponent(raw); } catch (_) { return; }
    }
    final parsed = Uri.tryParse(raw);
    if (parsed == null) return;
    if (!parsed.hasScheme && !raw.startsWith('/') && !raw.contains('/') &&
        !RegExp(r'\.(jpg|jpeg|png|webp|gif|avif|bmp)(\?|$)',caseSensitive:false).hasMatch(raw)) return;
    final resolved = webUri(base.resolveUri(parsed).toString());
    if (resolved != null) candidates.add(resolved.toString());
  }
  for(final value in values) { add(value,0); }
  return candidates.toList(growable:false);
}
String artworkUrl(Uri base, Iterable<Object?> values) {
  final found = artworkUrls(base,values);
  return found.isEmpty ? '' : found.first;
}

// A name such as "NDTV 24X7", "RUS: 2x2", or "Arena Sport 1X2"
// is not episode evidence. Bare X notation needs a VOD file or series group.
final _seasonEpisode=RegExp(r'\bS\d{1,2}\s*E\d{1,3}\b',caseSensitive:false);
final _numericEpisode=RegExp(r'\b\d{1,2}x\d{2,3}\b',caseSensitive:false);
final _vodExtension=RegExp(r'\.(mp4|mkv|avi|mov|webm|m4v)$',caseSensitive:false);

String seriesTitle(String title) {
  final marker=_seasonEpisode.firstMatch(title)??_numericEpisode.firstMatch(title);
  if(marker==null||marker.start==0)return title.trim();
  final before=title.substring(0,marker.start).replaceFirst(RegExp(r'[\s._|:-]+$'),'').trim();
  return before.isEmpty?title.trim():before;
}
String seriesTitleKey(String title)=>seriesTitle(title).trim().toLowerCase().replaceAll(RegExp(r'\s+'),' ');
/// A language prefix can be removed only for an unambiguous provider lookup.
String providerSeriesTitleKey(String title)=>seriesTitleKey(title).replaceFirst(
  RegExp(r'^\s*\[?(?:ar|en|fr|nl|de|es|it|tr|be|ma|us|uk|ru|rus|pt|pl|al|srb)\]?\s*[:|_-]\s*'),'').trim();

/// Explicit stream routes and live groups outrank episode-like channel names.
MediaKind mediaKind(Uri uri, String group, String name) {
  final path=uri.path.toLowerCase(),text=group.toLowerCase();
  final radio=RegExp(r'\b(radio|music|quran|coran|audio)\b').hasMatch(text) ||
      text.contains('راديو') || text.contains('قرآن') ||
      RegExp(r'\.(mp3|aac|ogg|flac)$').hasMatch(path);
  if(path.contains('/series/'))return MediaKind.series;
  if(path.contains('/movie/'))return MediaKind.movie;
  if(path.contains('/live/'))return radio?MediaKind.radio:MediaKind.live;
  if(radio)return MediaKind.radio;
  if(RegExp(r'\b(live|channels?|chaînes?|zenders?)\b').hasMatch(text)||text.contains('قنوات'))return MediaKind.live;
  final seriesGroup=text.contains('مسلسلات')||
      RegExp(r'\b(series?|séries?|tv[- ]shows?|seasons?)\b').hasMatch(text);
  // Known VOD grouping is reliable, but title-only inference requires a
  // conventional marker and a genuine show title before it.
  final videoFile=_vodExtension.hasMatch(path);
  // A 24/7 service or an X-like channel identifier on a live-style URL
  // is not a show, even when a provider's group is poorly labelled.
  if(!videoFile && RegExp(r'\b(?:24\s*[x/]\s*7|\d{1,2}x\d)\b',caseSensitive:false).hasMatch(name) &&
      !_seasonEpisode.hasMatch(name))return MediaKind.live;
  if(seriesGroup)return MediaKind.series;
  if(RegExp(r'\b(television|tv)\b').hasMatch(text))return MediaKind.live;
  final marker=_seasonEpisode.firstMatch(name)??(videoFile?_numericEpisode.firstMatch(name):null);
  if(marker!=null && marker.start>0 && seriesTitle(name).isNotEmpty)return MediaKind.series;
  if(RegExp(r'\b(vod|movies?|films?|cinema|cinéma)\b').hasMatch(text)||
      text.contains('أفلام')||videoFile)return MediaKind.movie;
  return MediaKind.live;
}

/// Do not treat explicitly labelled channel logos as film posters.
bool possiblePosterUrl(String url) {
  final uri = webUri(url);
  if (uri == null) return false;
  final path = uri.path.toLowerCase();
  return !RegExp(r'(?:^|[/_.-])(?:logos?|channel[-_]?logos?|tvg[-_]?logos?|placeholder|no[-_]?image|default[-_]?logo)(?:[/_.-]|$)').hasMatch(path)
      && !path.endsWith('.svg');
}

/// Avoid the same provider-wide image being sold visually as unrelated films.
Set<String> genericArtwork(Iterable<(String,Iterable<String>)> items) {
  final firstTitle=<String,String>{};
  final repeated=<String>{};
  for(final item in items) {
    final title=item.$1.trim().toLowerCase();
    for(final url in item.$2.where((u)=>u.isNotEmpty)) {
      final prior=firstTitle.putIfAbsent(url,()=>title);
      if(prior!=title) repeated.add(url);
    }
  }
  return repeated;
}

// Prefer provider-supplied categories; infer only recognizable labels.
String inferredGroup(String title, MediaKind kind) {
  final n = title.toLowerCase();
  if (kind == MediaKind.series) {
    final show=seriesTitle(title);
    if(show!=title.trim()&&show.isNotEmpty)return show;
  }
  final country = RegExp(r'^\s*[\[\(]?([A-Za-z]{2,3})[\]\)]?\s*[:|_-]').firstMatch(title);
  const countries = {
    'MA':'Morocco', 'BE':'Belgium', 'FR':'France', 'NL':'Netherlands',
    'DZ':'Algeria', 'TN':'Tunisia', 'EG':'Egypt', 'UK':'United Kingdom',
    'GB':'United Kingdom', 'US':'United States', 'DE':'Germany', 'ES':'Spain',
    'IT':'Italy', 'TR':'Türkiye', 'PT':'Portugal', 'SA':'Saudi Arabia',
    'CA':'Canada', 'AR':'Arabic', 'EN':'English',
  };
  if (country != null) {
    final label = countries[country.group(1)!.toUpperCase()];
    if (label != null) return label;
  }
  if (kind == MediaKind.live) {
    if (RegExp(r'\b(sports?|sporting|football|soccer)\b').hasMatch(n) || n.contains('رياضة') || n.contains('رياضية')) return 'Sports';
    if (RegExp(r'\b(news|actualités|noticias|nieuws)\b').hasMatch(n) || n.contains('أخبار')) return 'News';
    if (RegExp(r'\b(kids|cartoons?|children|jeunesse)\b').hasMatch(n) || n.contains('أطفال')) return 'Kids';
    if (RegExp(r'\b(documentary|documentaries|documentaire)\b').hasMatch(n)) return 'Documentary';
    if (RegExp(r'\b(music|musique)\b').hasMatch(n)) return 'Music';
  }
  return 'Other';
}

String _metadataValue(String metadata, String key) {
  final exp = RegExp(
    r'(?:^|\s)' + RegExp.escape(key) + r'''\s*=\s*(?:"([^"]*)"|'([^']*)'|([^\s,]+))''',
    caseSensitive: false,
  );
  final m = exp.firstMatch(metadata);
  return (m?.group(1) ?? m?.group(2) ?? m?.group(3) ?? '').trim();
}

/// Accept only source-supplied timestamps, never infer from the filename.
int playlistAdded(String metadata) {
  for(final key in const ['tvg-added','date-added','added','last-modified','tvg-date']){
    final value=_metadataValue(metadata,key);
    if(value.isEmpty)continue;
    final n=int.tryParse(value);
    if(n!=null && n>1000000000)return n>1000000000000?n~/1000:n;
    final date=DateTime.tryParse(value);
    if(date!=null)return date.millisecondsSinceEpoch~/1000;
  }
  return 0;
}
List<PlaylistEntry> parsePlaylist(String data, Uri base) {
  final header = data.toUpperCase();
  if (header.contains('#EXT-X-TARGETDURATION') || header.contains('#EXT-X-STREAM-INF')) return [];
  final result = <PlaylistEntry>[];
  final keys = <String>{};
  String name = '', group = '', section = '';
  List<String> images=[]; String artworkMetadata='';
  bool item = false;
  for (final raw in const LineSplitter().convert(data)) {
    final line = raw.trim().replaceFirst('\uFEFF', '');
    final upper = line.toUpperCase();
    if (upper.startsWith('#EXTINF:')) {
      item = true;
      String? quote;
      int comma = -1;
      for (int i = 0; i < line.length; i++) {
        final c = line[i];
        if (quote != null) {
          if (c == quote) quote = null;
        } else if (c == '"' || (c == "'" && i > 0 && line[i-1] == '=')) {
          quote = c;
        } else if (c == ',') {
          comma = i; break;
        }
      }
      final metadata = comma < 0 ? line : line.substring(0, comma);
      group = _metadataValue(metadata, 'group-title');
      if (group.isEmpty) group = _metadataValue(metadata, 'tvg-group');
      if (group.isEmpty) group = _metadataValue(metadata, 'group');
      artworkMetadata=metadata;
      name = comma < 0 ? '' : line.substring(comma + 1).trim();
      if (name.isEmpty) name = _metadataValue(metadata, 'tvg-name');
    } else if (upper.startsWith('#EXTGRP:')) {
      section = line.substring(8).trim();
      if (item && group.isEmpty) group = section;
    } else if (line.isNotEmpty && !line.startsWith('#') && item) {
      final resolved = Uri.tryParse(line);
      final uri = resolved == null ? null : webUri(base.resolveUri(resolved).toString());
      if (uri != null) {
        final title = name.isEmpty ? 'Untitled' : name;
        final providedGroup = group.isEmpty ? section : group;
        final kind = mediaKind(uri, providedGroup, title);
        final vod=kind==MediaKind.movie || kind==MediaKind.series;
        final fields=vod?const ['poster','tvg-poster','cover','cover-big','movie-image','image','tvg-image','stream-icon','tvg-logo','logo','icon']:
          const ['tvg-logo','logo','poster','tvg-poster','cover','stream-icon','cover-big','movie-image','image','tvg-image','icon'];
        images=artworkUrls(base, fields.map((key)=>_metadataValue(artworkMetadata,key)));
        final category = providedGroup.isEmpty || providedGroup.toLowerCase() == 'other'
            ? inferredGroup(title, kind) : providedGroup;
        final key = uri.toString() + '\n' + category;
        if (keys.add(key)) result.add(PlaylistEntry(
          title, uri.toString(), category, images.isEmpty?'':images.first, kind,
          artworkAlternatives:images.skip(1).toList(),added:(kind==MediaKind.movie||kind==MediaKind.series)?playlistAdded(artworkMetadata):0));
      }
      item = false; name = ''; group = ''; images = []; artworkMetadata='';
    }
  }
  return result;
}

/// Represent each show once; use actual posters from its own episodes and
/// rank by provider timestamps where available. Never invent release dates.
List<PlaylistEntry> seriesRepresentatives(List<PlaylistEntry> entries) {
  final shows=<String,PlaylistEntry>{};
  for(final item in entries){
    if(item.kind!=MediaKind.series)continue;
    final key=seriesTitleKey(item.name);
    final old=shows[key];
    final representative=old==null||item.added>old.added?item:old;
    final images=[if(old!=null)...[old.logo,...old.artworkAlternatives],item.logo,...item.artworkAlternatives]
      .where(possiblePosterUrl).toSet().take(6).toList();
    shows[key]=PlaylistEntry(representative.name,representative.url,representative.group,
      images.isEmpty?'':images.first,MediaKind.series,added:representative.added,
      artworkAlternatives:images.skip(1).toList());
  }
  final generic=genericArtwork(shows.entries.map((e)=>(e.key,[e.value.logo,...e.value.artworkAlternatives])));
  return shows.values.map((entry){
    final images=[entry.logo,...entry.artworkAlternatives].where((url)=>possiblePosterUrl(url)&&!generic.contains(url)).toList();
    return PlaylistEntry(entry.name,entry.url,entry.group,images.isEmpty?'':images.first,entry.kind,
      added:entry.added,artworkAlternatives:images.skip(1).toList());
  }).toList();
}
List<PlaylistEntry> filterSeriesEpisodes((List<PlaylistEntry>,String) input)=>
  input.$1.where((e)=>e.kind==MediaKind.series&&seriesTitleKey(e.name)==input.$2).toList();
List<PlaylistEntry> latestLocalEntries((List<PlaylistEntry>,MediaKind) input) {
  final dated=<PlaylistEntry>[],undated=<PlaylistEntry>[],withArt=<PlaylistEntry>[];
  final keys=<String>{};
  final records=input.$2==MediaKind.series?seriesRepresentatives(input.$1):input.$1;
  for(final item in records.where((e)=>e.kind==input.$2)){
    final title=input.$2==MediaKind.series?seriesTitleKey(item.name):item.name.trim().toLowerCase();
    if(item.added<=0){
      if(!keys.add(title))continue;
      if(undated.length<12)undated.add(item);
      if(input.$2==MediaKind.series && withArt.length<12 &&
         [item.logo,...item.artworkAlternatives].any(possiblePosterUrl))withArt.add(item);
      continue;
    }
    if(dated.length>=12&&item.added<=dated.last.added)continue;
    dated.add(item);dated.sort((a,b)=>b.added.compareTo(a.added));
    if(dated.length>12)dated.removeLast();
  }
  if(dated.isNotEmpty)return dated;
  if(input.$2==MediaKind.series){
    final used=withArt.map((e)=>seriesTitleKey(e.name)).toSet();
    return [...withArt,...undated.where((e)=>!used.contains(seriesTitleKey(e.name)))].take(12).toList();
  }
  return undated;
}

/// Some providers expose plain and enriched M3U variants at the same endpoint.
/// Change only the explicit format parameter, never the scheme or host.
Uri preferredPlaylistUri(Uri uri) {
  if (uri.queryParameters['type']?.toLowerCase() != 'm3u' ||
      !uri.path.toLowerCase().endsWith('/get.php')) return uri;
  return uri.replace(queryParameters: {...uri.queryParametersAll, 'type': ['m3u_plus']});
}

/// Compatible get.php playlists may expose artwork on the same authorized
/// provider API. Never send credentials to a different origin or follow redirects.
Uri? sameProviderArtworkApi(Uri source, MediaKind kind) {
  if (!source.path.toLowerCase().endsWith('/get.php') || kind==MediaKind.radio) return null;
  final user = source.queryParameters['username'];
  final password = source.queryParameters['password'];
  if (user == null || user.isEmpty || password == null || password.isEmpty) return null;
  return source.replace(path: source.path.substring(0, source.path.length - 'get.php'.length) + 'player_api.php',
      queryParameters: {'username': user, 'password': password,
        'action': kind==MediaKind.series?'get_series':kind==MediaKind.live?'get_live_streams':'get_vod_streams'}, fragment: '');
}

String? providerStreamId(Uri source, PlaylistEntry entry) {
  if(entry.kind==MediaKind.series||entry.kind==MediaKind.radio)return null; // episode ID is not a series ID
  final uri = webUri(entry.url);
  if (uri == null || uri.origin != source.origin) return null;
  final parts = uri.pathSegments;
  final prefix = source.pathSegments.take(source.pathSegments.length - 1).toList();
  if (parts.length < prefix.length + 3 ||
      List.generate(prefix.length,(i)=>parts[i] == prefix[i]).contains(false)) return null;
  final tail = parts.skip(prefix.length).toList();
  final expected = entry.kind == MediaKind.movie ? 'movie' : 'live';
  if (tail.length == 4 && tail.first == expected) tail.removeAt(0);
  if (tail.length != 3 || tail[0] != source.queryParameters['username'] ||
      tail[1] != source.queryParameters['password']) return null;
  return RegExp(r'^([0-9]+)(?:\.[a-zA-Z0-9]+)?$').firstMatch(tail.last)?.group(1);
}

/// Return artwork candidates only for exact stream IDs from the authorized API.
Map<String,List<String>> providerArtworkIndex(Uri source,List<dynamic> records) {
  final images=<String,List<String>>{};
  for(final record in records.whereType<Map>()){
    final id=record['stream_id']?.toString()??'';
    if(id.isEmpty)continue;
    final art=artworkUrls(source,[record['stream_icon'],record['cover_big'],record['cover'],
      record['poster'],record['movie_image'],record['thumbnail'],record['image'],record['logo'],
      record['tvg_logo'],record['tvg-logo'],record['icon'],record['images'],record['backdrop_path']]);
    if(art.isNotEmpty)images[id]=art;
  }
  return images;
}
List<PlaylistEntry> mergeProviderArtwork(Uri source,List<PlaylistEntry> entries,
    MediaKind kind,List<dynamic> records) {
  final images=providerArtworkIndex(source,records);
  return entries.map((entry){
    if(entry.kind!=kind)return entry;
    final id=providerStreamId(source,entry);
    final extra=images[id];
    if(extra==null)return entry;
    final all=[entry.logo,...entry.artworkAlternatives,...extra].where((x)=>x.isNotEmpty).toSet().toList();
    return PlaylistEntry(entry.name,entry.url,entry.group,all.isEmpty?'':all.first,entry.kind,
      artworkAlternatives:all.skip(1).toList(),added:entry.added);
  }).toList();
}

/// Exact normalized-title matching against the same provider's series API.
/// Ambiguous names with different IDs are excluded instead of guessing.
Map<String,List<String>> providerSeriesArtworkIndex(Uri source,List<dynamic> records) {
  final ids=<String,String>{}, images=<String,List<String>>{};
  final ambiguous=<String>{};
  for(final record in records.whereType<Map>()){
    final id=record['series_id']?.toString()??'';
    final name=(record['name']??record['title'])?.toString()??'';
    if((int.tryParse(id)??0)<=0||name.trim().isEmpty)continue;
    final key=providerSeriesTitleKey(name);
    if(ids.containsKey(key)&&ids[key]!=id){ambiguous.add(key);images.remove(key);continue;}
    if(ambiguous.contains(key))continue;
    ids[key]=id;
    final candidates=artworkUrls(source,[record['poster'],record['poster_path'],record['cover_big'],record['cover'],
      record['movie_image'],record['stream_icon'],record['images'],record['image']]).where(possiblePosterUrl);
    images[key]=[...?(images[key]),...candidates].toSet().take(6).toList();
  }
  final generic=genericArtwork(images.entries.map((e)=>(e.key,e.value)));
  return images.map((key,urls)=>MapEntry(key,urls.where((url)=>!generic.contains(url)).toList()));
}
Map<String,List<String>> _indexSeriesRecords((String,List<dynamic>) input)=>providerSeriesArtworkIndex(Uri.parse(input.$1),input.$2);

/// Shared API request, also used lazily when an advertised M3U logo is broken.
/// Keep cache bounded and expire negative results to avoid request storms.
Object? _decodeArtworkRecords(Uint8List bytes)=>jsonDecode(utf8.decode(bytes,allowMalformed:true));
Map<String,List<String>> _indexArtworkRecords((String,List<dynamic>) input)=>providerArtworkIndex(Uri.parse(input.$1),input.$2);

class PlaylistArtworkApi {
  static final _cache=<(String,MediaKind),(DateTime,Future<List<dynamic>>)>{};
  static final _indexes=<(String,MediaKind),(DateTime,Future<Map<String,List<String>>>)>{};
  static void clear(){_cache.clear();_indexes.clear();}
  static Future<List<dynamic>> records(Uri source,MediaKind kind) {
    final api=sameProviderArtworkApi(source,kind);
    if(api==null)return Future.value([]);
    final key=(api.toString(),kind);
    final previous=_cache[key];
    if(previous!=null && DateTime.now().difference(previous.$1)<const Duration(minutes:5))return previous.$2;
    if(_cache.length>=8)_cache.remove(_cache.keys.first);
    final pending=_fetch(api);
    _cache[key]=(DateTime.now(),pending);
    return pending;
  }
  static Future<List<dynamic>> _fetch(Uri api) async {
    final client=http.Client();
    try{
      final request=http.Request('GET',api)..followRedirects=false
        ..headers['Accept']='application/json'
        ..headers['User-Agent']='AVOOZA-Player/2.1';
      final response=await client.send(request).timeout(const Duration(seconds:8));
      if(response.statusCode!=200)return [];
      final bytes=<int>[];
      final clock=Stopwatch()..start();
      await for(final chunk in response.stream.timeout(const Duration(seconds:8))){
        bytes.addAll(chunk);
        if(bytes.length>20000000||clock.elapsed>const Duration(seconds:12))return [];
      }
      final data=bytes.length>256*1024?await compute(_decodeArtworkRecords,Uint8List.fromList(bytes)):_decodeArtworkRecords(Uint8List.fromList(bytes));
      return data is List?data:[];
    }catch(_){return [];}finally{client.close();}
  }
  static Future<List<String>> seriesArtwork(Uri source,String title) async {
    final api=sameProviderArtworkApi(source,MediaKind.series);
    if(api==null)return [];
    final key=(api.toString(),MediaKind.series);
    final prior=_indexes[key];
    final Future<Map<String,List<String>>> pending;
    if(prior!=null && DateTime.now().difference(prior.$1)<const Duration(minutes:5)){pending=prior.$2;}
    else{
      if(_indexes.length>=8)_indexes.remove(_indexes.keys.first);
      pending=records(source,MediaKind.series).then((list)=>list.length>800?
        compute(_indexSeriesRecords,(source.toString(),list)):providerSeriesArtworkIndex(source,list));
      _indexes[key]=(DateTime.now(),pending);
    }
    return (await pending)[providerSeriesTitleKey(title)]??[];
  }
  static Future<List<String>> fallback(Uri source,PlaylistEntry entry) async{
    if(entry.kind==MediaKind.series)return seriesArtwork(source,entry.name);
    final id=providerStreamId(source,entry);
    if(id==null)return [];
    final api=sameProviderArtworkApi(source,entry.kind);
    if(api==null)return [];
    final key=(api.toString(),entry.kind);
    final prior=_indexes[key];
    final Future<Map<String,List<String>>> pending;
    if(prior!=null&&DateTime.now().difference(prior.$1)<const Duration(minutes:5)){
      pending=prior.$2;
    }else{
      if(_indexes.length>=8)_indexes.remove(_indexes.keys.first);
      pending=records(source,entry.kind).then((list)=>list.length>800?compute(_indexArtworkRecords,(source.toString(),list)):providerArtworkIndex(source,list));
      _indexes[key]=(DateTime.now(),pending);
    }
    return (await pending)[id]??[];
  }
}
Future<List<PlaylistEntry>> enrichPlaylistArtwork(Uri source,List<PlaylistEntry> entries) async {
  try{
    final kinds=[MediaKind.live,MediaKind.movie].where((kind)=>
      sameProviderArtworkApi(source,kind)!=null && entries.any((entry)=>
        entry.kind==kind&&entry.logo.isEmpty&&providerStreamId(source,entry)!=null)).toList();
    final results=await Future.wait(kinds.map((kind)=>PlaylistArtworkApi.records(source,kind))).timeout(const Duration(seconds:12));
    var result=entries;
    for(var i=0;i<kinds.length;i++){result=mergeProviderArtwork(source,result,kinds[i],results[i]);}
    return result;
  }catch(_){return entries;}
}

List<PlaylistEntry> _decodePlaylist((Uint8List,String) data)=>parsePlaylist(utf8.decode(data.$1,allowMalformed:true),Uri.parse(data.$2));

class PlaylistCache {
  static String? _source;
  static Future<List<PlaylistEntry>>? _pending;
  static DateTime? _time;

  static void clear() { _source = null; _pending = null; _time = null; PlaylistArtworkApi.clear(); }

  static Future<List<PlaylistEntry>> get(String source) {
    if (_source == source && _pending != null && _time != null &&
        DateTime.now().difference(_time!) < const Duration(minutes: 15)) {
      return _pending!;
    }
    _source = source;
    _time = DateTime.now();
    final pending = _download(source);
    _pending = pending;
    return pending;
  }
  static Future<List<PlaylistEntry>> _download(String source) async {
    try {
      final uri = webUri(source);
      if (uri == null) throw FormatException('Invalid playlist URL');
      Future<List<PlaylistEntry>> fetch(Uri address) async {
        final r = await http.get(address, headers: const {
          'User-Agent': 'AVOOZA-Player/4.0', 'Accept': '*/*',
        }).timeout(const Duration(seconds: 60));
        if (r.statusCode != 200) throw StateError('HTTP ' + r.statusCode.toString());
        final entries = r.bodyBytes.length>256*1024
          ?await compute(_decodePlaylist,(r.bodyBytes,address.toString()))
          :_decodePlaylist((r.bodyBytes,address.toString()));
        if (entries.isEmpty) throw FormatException('Empty or invalid playlist');
        return entries;
      }
      final preferred = preferredPlaylistUri(uri);
      if (preferred != uri) {
        try {
          return await fetch(preferred);
        } catch (_) { /* Original URL fallback. */ }
      }
      return await fetch(uri);
    } catch (_) {
      if (_source == source) clear();
      rethrow;
    }
  }
}

