import 'dart:convert';
import 'package:http/http.dart' as http;

enum MediaKind { live, movie, series, radio }

class PlaylistEntry {
  final String name, url, group, logo;
  final MediaKind kind;
  const PlaylistEntry(this.name, this.url, this.group, this.logo, this.kind);
}

Uri? webUri(String input) {
  final uri = Uri.tryParse(input.trim());
  return uri != null && (uri.scheme == 'https' || uri.scheme == 'http') &&
      uri.host.isNotEmpty && uri.userInfo.isEmpty ? uri : null;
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
  String name = '', group = '', logo = '', section = '';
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
      logo = _metadataValue(metadata, 'tvg-logo');
      if (logo.isEmpty) logo = _metadataValue(metadata, 'logo');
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
        final artwork = logo.isEmpty ? null : Uri.tryParse(logo);
        final image = artwork == null ? null : webUri(base.resolveUri(artwork).toString());
        if (keys.add(key)) result.add(PlaylistEntry(
          title, uri.toString(), category, image?.toString() ?? '', kind));
      }
      item = false; name = ''; group = ''; logo = '';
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

class PlaylistCache {
  static String? _source;
  static Future<List<PlaylistEntry>>? _pending;
  static DateTime? _time;

  static void clear() { _source = null; _pending = null; _time = null; }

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
        final entries = parsePlaylist(utf8.decode(r.bodyBytes, allowMalformed: true), address);
        if (entries.isEmpty) throw FormatException('Empty or invalid playlist');
        return entries;
      }
      final preferred = preferredPlaylistUri(uri);
      if (preferred != uri) {
        try { return await fetch(preferred); } catch (_) { /* Original URL fallback. */ }
      }
      return await fetch(uri);
    } catch (_) {
      if (_source == source) clear();
      rethrow;
    }
  }
}
