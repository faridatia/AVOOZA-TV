import 'package:flutter_test/flutter_test.dart';
import '../lib/playlist.dart';

void main() {
  final base = Uri.parse('https://example.com/get.php');
  test('preserves HTTPS, titles containing commas, groups and relative URLs', () {
    final entries = parsePlaylist('''
#EXTM3U
#EXTINF:-1 group-title="Belgium, NL",Channel, One
https://example.com/live/u/p/42.ts
#EXTINF:-1 group-title="Films",Movie
movie/u/p/43.mp4
#EXTINF:-1 group-title="Series",Show S01E02
/series/u/p/44.mkv
#EXTINF:-1 group-title="Radio",Station
http://example.com/radio.mp3
''', base);
    expect(entries.length, 4);
    expect(entries[0].name, 'Channel, One');
    expect(entries[0].group, 'Belgium, NL');
    expect(entries[0].kind, MediaKind.live);
    expect(entries[1].url, 'https://example.com/movie/u/p/43.mp4');
    expect(entries[1].kind, MediaKind.movie);
    expect(entries[2].kind, MediaKind.series);
    expect(entries[3].kind, MediaKind.radio);
  });
  test('ignores malformed schemes and duplicate entries', () {
    final entries = parsePlaylist('''
#EXTM3U
#EXTINF:-1,One
https://example.com/1.ts
#EXTINF:-1,One
https://example.com/1.ts
#EXTINF:-1,Bad
file:///etc/file
''', base);
    expect(entries.length, 1);
    expect(webUri('https://'), isNull);
    expect(webUri('ftp://example.com'), isNull);
    expect(webUri('https://example.com'), isNotNull);
  });
  test('does not interpret HLS segments as TV channels', () {
    // A media playlist is a stream rather than a catalogue. It has EXTINF
    // entries with durations; playlist catalogue typically carries groups.
    expect(parsePlaylist('#EXTM3U\n#EXT-X-TARGETDURATION:6\n#EXTINF:6,\nsegment.ts', base), isEmpty);
  });
  test('handles single quotes, whitespace, groups, relative logos', () {
    final entries = parsePlaylist("#EXTM3U\n#EXTINF:-1 group-title = 'World News' tvg-logo = '/logo.png',News\nhttps://example.com/1.ts", base);
    expect(entries.single.group, 'World News');
    expect(entries.single.logo, 'https://example.com/logo.png');
  });
  test('uses cautious category fallback and preserves provider categories', () {
    final entries = parsePlaylist('#EXTM3U\n#EXTINF:-1,FR | Channel\nhttps://example.com/1.ts\n#EXTINF:-1,Example S01E02\nhttps://example.com/series/2.mp4', base);
    expect(entries[0].group, 'France');
    expect(entries[1].group, 'Example');
  });
  test('changes only the catalogue format at the same endpoint', () {
    final original = Uri.parse('https://example.com/get.php?type=m3u&output=ts');
    final preferred = preferredPlaylistUri(original);
    expect(preferred.scheme, 'https');
    expect(preferred.host, original.host);
    expect(preferred.queryParameters['type'], 'm3u_plus');
    expect(preferred.queryParameters['output'], 'ts');
  });
  test('classifies conventional 1x02 episode names as series', () {
    final entries = parsePlaylist('#EXTM3U\n#EXTINF:-1,Show 1x02\nhttps://example.com/episode.mp4', base);
    expect(entries.single.kind, MediaKind.series);
    expect(entries.single.group, 'Show');
  });
  test('preserves repeated query parameters in an enriched variant', () {
    final uri = Uri.parse('https://example.com/get.php?type=m3u&token=a&token=b');
    expect(preferredPlaylistUri(uri).queryParametersAll['token'], ['a', 'b']);
  });
  test('rejects lowercase HLS catalogue input', () {
    expect(parsePlaylist('#EXTM3U\n#ext-x-targetduration:6\n#EXTINF:6,\nsegment.ts', base), isEmpty);
  });

  test('artwork aliases and invalid placeholder fallback', () {
    final items = parsePlaylist("#EXTM3U\n#EXTINF:-1 tvg-logo=\"null\" poster=\"/cover.jpg\",Film\nhttps://example.com/movie/u/p/42.mp4",base);
    expect(items.single.logo,'https://example.com/cover.jpg');
    expect(artworkUrl(base,['https://','javascript:alert(1)','//cdn.example.com/image.png']), 'https://cdn.example.com/image.png');
  });
  test('compatible provider metadata is matched strictly by origin and ID', () {
    final source=Uri.parse('https://example.com/get.php?username=u&password=p&type=m3u');
    const entries=[
      PlaylistEntry('One','https://example.com/live/u/p/42.ts','France','',MediaKind.live),
      PlaylistEntry('Two','https://example.com/live/u/p/43.ts','France','https://example.com/current.png',MediaKind.live),
      PlaylistEntry('External','https://other.example/live/u/p/42.ts','France','',MediaKind.live),
      PlaylistEntry('Wrong user','https://example.com/live/x/p/42.ts','France','',MediaKind.live),
    ];
    expect(sameProviderArtworkApi(source,MediaKind.live)?.path,'/player_api.php');
    expect(sameProviderArtworkApi(source,MediaKind.movie)?.origin,source.origin);
    expect(sameProviderArtworkApi(source,MediaKind.series)?.queryParameters['action'],'get_series');
    expect(sameProviderArtworkApi(Uri.parse('https://example.com/list.m3u'),MediaKind.live),isNull);
    final enriched=mergeProviderArtwork(source,entries,MediaKind.live,[
      {'stream_id':42,'stream_icon':'/one.png'}, {'stream_id':43,'stream_icon':'/two.png'}
    ]);
    expect(enriched.map((e)=>e.logo),['https://example.com/one.png','https://example.com/current.png','','']);
    expect(enriched.map((e)=>e.url),entries.map((e)=>e.url));
  });
  test('multiple provider artwork candidates preserve order and valid alternates',(){
    expect(artworkUrls(base,['undefined','null','/one.jpg',{'url':'/two.webp'},['/one.jpg','https%3A%2F%2Fcdn.example.com%2Fthree.png'],'/image.php?a=1&amp;b=2']),[
      'https://example.com/one.jpg','https://example.com/two.webp','https://cdn.example.com/three.png','https://example.com/image.php?a=1&b=2']);
  });
  test('movie artwork map never matches a live stream or different origin',(){
    final src=Uri.parse('http://example.com/get.php?username=u&password=p');
    const entries=[
      PlaylistEntry('Film','http://example.com/movie/u/p/42.mp4','Films','',MediaKind.movie),
      PlaylistEntry('Channel','http://example.com/live/u/p/42.ts','France','',MediaKind.live),
      PlaylistEntry('Other','https://example.com/movie/u/p/42.mp4','Films','',MediaKind.movie)];
    final merged=mergeProviderArtwork(src,entries,MediaKind.movie,[{'stream_id':42,'cover_big':'/cover.jpg'}]);
    expect(merged.map((e)=>e.logo),['http://example.com/cover.jpg','','']);
  });
  test('M3U retains alternate logos and adds provider API candidates',(){
    final source=Uri.parse('https://example.com/get.php?username=u&password=p');
    final items=parsePlaylist('#EXTM3U\n#EXTINF:-1 tvg-logo="/first.svg" logo="/second.png",News\nhttps://example.com/live/u/p/42.ts',source);
    expect(items.single.logo,'https://example.com/first.svg');
    expect(items.single.artworkAlternatives,['https://example.com/second.png']);
    final enriched=mergeProviderArtwork(source,items,MediaKind.live,[{'stream_id':42,'stream_icon':'/third.webp'}]);
    expect(enriched.single.artworkAlternatives,['https://example.com/second.png','https://example.com/third.webp']);
    expect(enriched.single.logo,items.single.logo);
  });

  test('explicit live routes override film or series category labels',(){
    expect(mediaKind(Uri.parse('https://example.com/live/u/p/42.ts'),'Movies','Cinema HD'),MediaKind.live);
    expect(mediaKind(Uri.parse('https://example.com/live/u/p/43.ts'),'Series','Show HD'),MediaKind.live);
    expect(mediaKind(Uri.parse('https://example.com/movie/u/p/44.mp4'),'Live TV','Movie'),MediaKind.movie);
    expect(mediaKind(Uri.parse('https://example.com/live/u/p/45.ts'),'Radio','Station'),MediaKind.radio);
    expect(mediaKind(Uri.parse('https://example.com/46.ts'),'Movie channels','Cinema HD'),MediaKind.live);
  });
  test('M3U semantic poster takes precedence over broadcaster logo for VOD',(){
    final rows=parsePlaylist('#EXTM3U\n#EXTINF:-1 tvg-logo="/logos/live.png" poster="/film.jpg",Film\nhttps://example.com/movie/u/p/42.mp4',base);
    expect(rows.single.logo,'https://example.com/film.jpg');
    expect(rows.single.artworkAlternatives,['https://example.com/logos/live.png']);
  });

  test('live channel names containing X are not mistaken for series',(){
    for(final title in ['AL: NDTV 24X7','RUS: 2x2','Srb: Arena Sport 1X2']){
      expect(mediaKind(Uri.parse('https://example.test/u/p/42.ts'),'International',title),MediaKind.live);
      expect(mediaKind(Uri.parse('https://example.test/u/p/42'),'Other',title),MediaKind.live);
      expect(mediaKind(Uri.parse('https://example.test/u/p/42'),'Series',title),MediaKind.live);
    }
    expect(mediaKind(Uri.parse('https://example.test/series/u/p/1.mkv'),'Other','Show 1x02'),MediaKind.series);
    expect(mediaKind(Uri.parse('https://example.test/episode.mp4'),'Other','Show 1x02'),MediaKind.series);
    expect(mediaKind(Uri.parse('https://example.test/episode.m3u8'),'TV Shows','Show S01E01'),MediaKind.series);
  });
  test('series home has distinct shows and reuses authentic episode art',(){
    const items=[
      PlaylistEntry('First Show S01E01','https://example.test/1','Series','',MediaKind.series,added:10),
      PlaylistEntry('First Show S01E02','https://example.test/2','Series','https://example.test/first.jpg',MediaKind.series,added:20),
      PlaylistEntry('Second Show S01E01','https://example.test/3','Series','https://example.test/second.jpg',MediaKind.series,added:15),
      PlaylistEntry('NDTV 24X7','https://example.test/live','International','https://example.test/logo.png',MediaKind.live),
    ];
    final latest=latestLocalEntries((items,MediaKind.series));
    expect(latest.map((e)=>seriesTitle(e.name)),['First Show','Second Show']);
    expect(latest.first.url,'https://example.test/2');
    expect(latest.first.logo,'https://example.test/first.jpg');
  });
  test('series fallback uses exact normalized show title and refuses ambiguous matches',(){
    final src=Uri.parse('https://example.test/get.php?username=u&password=p');
    final index=providerSeriesArtworkIndex(src,[
      {'series_id':1,'name':'My Show','cover':'/my-show.jpg'},
      {'series_id':2,'name':'Another','cover':'/one.jpg'},
      {'series_id':3,'name':'Another','cover':'/two.jpg'},
      {'series_id':4,'name':'Generic One','cover':'/common.jpg'},
      {'series_id':5,'name':'Generic Two','cover':'/common.jpg'},
    ]);
    expect(index[providerSeriesTitleKey('FR: My Show S01E04')],['https://example.test/my-show.jpg']);
    expect(index.containsKey('another'),isFalse);
    expect(index['generic one'],isEmpty);
    expect(providerStreamId(src,const PlaylistEntry('My Show S01E01','https://example.test/series/u/p/42.mp4','Series','',MediaKind.series)),isNull);
  });
  test('Majestic channels do not appear in film hero, even when provider says films',(){
    final entries=parsePlaylist('''
#EXTM3U
#EXTINF:-1 group-title="Films",Majestic | Action
https://example.test/u/p/1
#EXTINF:-1 group-title="Cinema",Majestic | Arabic
https://example.test/movie/u/p/2.ts
#EXTINF:-1 group-title="Films",Majestic | Cinema
https://example.test/u/p/3.m3u8
#EXTINF:-1 group-title="Films" tvg-logo="/new-film.jpg",New Film [2026]
https://example.test/movie/u/p/4.mp4
#EXTINF:-1 group-title="Films",The Majestic [2001]
https://example.test/movie/u/p/5.mp4
#EXTINF:-1 group-title="Series",Example Show S01E01
https://example.test/series/u/p/6.mkv
''',base);
    expect(entries.take(3).map((e)=>e.kind),[MediaKind.live,MediaKind.live,MediaKind.live]);
    expect(latestLocalEntries((entries,MediaKind.movie)).map((e)=>e.name),['New Film [2026]','The Majestic [2001]']);
    expect(latestLocalEntries((entries,MediaKind.series)).single.name,'Example Show S01E01');
  });
  test('credentials named movie or series do not accidentally become stream routes',(){
    expect(mediaKind(Uri.parse('https://example.test/movie/password/12.ts'),'Cinema','Cinema 1'),MediaKind.live);
    expect(mediaKind(Uri.parse('https://example.test/user/series/12.ts'),'Movies','Cinema 2'),MediaKind.live);
    expect(mediaKind(Uri.parse('https://example.test/live/movie/series/12.ts'),'Movies','Cinema 3'),MediaKind.live);
    expect(mediaKind(Uri.parse('https://example.test/stream/12.mp4'),'Series','Film [2020]'),MediaKind.movie);
    expect(mediaKind(Uri.parse('https://example.test/stream/12.mp4'),'Movie Collections','Film'),MediaKind.movie);
    expect(mediaKind(Uri.parse('https://example.test/stream/12'),'Movies','Channel',declaredType:'live'),MediaKind.live);
  });
  test('home takes the poster-bearing films rather than first blank entries',(){
    final entries=[for(var i=0;i<30;i++)PlaylistEntry('Blank $i','https://example.test/$i','Films','',MediaKind.movie),
      const PlaylistEntry('A movie','https://example.test/31','Films','https://example.test/a.jpg',MediaKind.movie),
      const PlaylistEntry('B movie','https://example.test/32','Films','https://example.test/b.jpg',MediaKind.movie),
      const PlaylistEntry('C movie','https://example.test/33','Films','https://example.test/c.jpg',MediaKind.movie)];
    expect(latestLocalEntries((entries,MediaKind.movie)).take(3).map((e)=>e.name),['A movie','B movie','C movie']);
  });
  test('series home excludes movie collection categories but retains true episodes',(){
    const entries=[
      PlaylistEntry('Superman','https://example.test/series/u/p/1.mp4','Movie Collections','',MediaKind.series),
      PlaylistEntry('Example Show S01E01','https://example.test/series/u/p/2.mp4','Series','https://example.test/show.jpg',MediaKind.series),
    ];
    expect(latestLocalEntries((entries,MediaKind.series)).single.name,'Example Show S01E01');
  });

}

