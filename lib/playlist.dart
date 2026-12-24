import 'dart:convert';
import 'dart:typed_data';
import 'package:flutter/foundation.dart' show compute;
import 'package:http/http.dart' as http;

enum MediaKind { live, movie, series, radio }

class PlaylistEntry {
  final String name, url, group, logo;
  final MediaKind kind;
  final List<String> artworkAlternatives;
  const PlaylistEntry(this.name, this.url, this.group, this.logo, this.kind,{this.artworkAlternatives=const []});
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

MediaKind mediaKind(Uri uri, String group, String name) {
  final path = uri.path.toLowerCase();
  final text = group.toLowerCase();
  if (path.contains('/series/') || text.contains('مسلسلات') ||
      RegExp(r'\b(series?|séries?|مسلسلات)\b').hasMatch(text) ||
      RegExp(r'\b(?:s\d{1,2}\s*e\d{1,3}|\d{1,2}x\d{1,3})\b', caseSensitive: false).hasMatch(name)) {
    return MediaKind.series;
  }
  if (path.contains('/movie/') ||
      RegExp(r'\b(vod|movies?|films?|cinema|cinéma)\b').hasMatch(text) ||
      text.contains('أفلام') ||
      RegExp(r'\.(mp4|mkv|avi|mov|webm)$').hasMatch(path)) {
    return MediaKind.movie;
  }
  if (RegExp(r'\b(radio|music|quran|coran|audio)\b').hasMatch(text) ||
      text.contains('راديو') || text.contains('قرآن') ||
      RegExp(r'\.(mp3|aac|ogg|flac)$').hasMatch(path)) {
    return MediaKind.radio;
  }
  return MediaKind.live;
}

// Prefer provider-supplied categories; infer only recognizable labels.
String inferredGroup(String title, MediaKind kind) {
  final n = title.toLowerCase();
  if (kind == MediaKind.series) {
    final episode = RegExp(r'\b(?:s\d{1,2}\s*e\d{1,3}|\d{1,2}x\d{1,3})\b', caseSensitive: false).firstMatch(title);
    if (episode != null && episode.start > 0) {
      final series = title.substring(0, episode.start).replaceFirst(RegExp(r'[\s._|:-]+$'), '');
      if (series.isNotEmpty) return series;
    }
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

List<PlaylistEntry> parsePlaylist(String data, Uri base) {
  final header = data.toUpperCase();
  if (header.contains('#EXT-X-TARGETDURATION') || header.contains('#EXT-X-STREAM-INF')) return [];
  final result = <PlaylistEntry>[];
  final keys = <String>{};
  String name = '', group = '', section = '';
  List<String> images=[];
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
      images = artworkUrls(base, ['tvg-logo','logo','poster','tvg-poster','cover','stream-icon','cover-big','movie-image','image','tvg-image','icon']
          .map((key)=>_metadataValue(metadata,key)));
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
        final category = providedGroup.isEmpty || providedGroup.toLowerCase() == 'other'
            ? inferredGroup(title, kind) : providedGroup;
        final key = uri.toString() + '\n' + category;
        if (keys.add(key)) result.add(PlaylistEntry(
          title, uri.toString(), category, images.isEmpty?'':images.first, kind,
          artworkAlternatives:images.skip(1).toList()));
      }
      item = false; name = ''; group = ''; images = [];
    }
  }
  return result;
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
  if (!source.path.toLowerCase().endsWith('/get.php') ||
      (kind != MediaKind.live && kind != MediaKind.movie)) return null;
  final user = source.queryParameters['username'];
  final password = source.queryParameters['password'];
  if (user == null || user.isEmpty || password == null || password.isEmpty) return null;
  return source.replace(path: source.path.substring(0, source.path.length - 'get.php'.length) + 'player_api.php',
      queryParameters: {'username': user, 'password': password,
        'action': kind == MediaKind.live ? 'get_live_streams' : 'get_vod_streams'}, fragment: '');
}

String? providerStreamId(Uri source, PlaylistEntry entry) {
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
      artworkAlternatives:all.skip(1).toList());
  }).toList();
}

/// Shared API request, also used lazily when an advertised M3U logo is broken.
/// Keep cache bounded and expire negative results to avoid request storms.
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
      final data=jsonDecode(utf8.decode(bytes,allowMalformed:true));
      return data is List?data:[];
    }catch(_){return [];}finally{client.close();}
  }
  static Future<List<String>> fallback(Uri source,PlaylistEntry entry) async{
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
      pending=records(source,entry.kind).then((list)=>providerArtworkIndex(source,list));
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
        DateTime.now().difference(_time!) < const Duration(minutes: 5)) {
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
