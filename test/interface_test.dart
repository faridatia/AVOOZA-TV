import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import '../lib/main.dart';
import '../lib/startup.dart';

void main() {
  testWidgets('Neon home preserves four destinations and settings', (tester) async {
    await tester.binding.setSurfaceSize(const Size(320, 720));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    int? destination;
    bool settings = false;
    await tester.pumpWidget(MaterialApp(
      home: Scaffold(body: HomePage(
        lang: 'en', openTab: (index) => destination = index,
        openSettings: () => settings = true,
      )),
    ));
    await tester.ensureVisible(find.text('Settings'));
    await tester.tap(find.text('Settings'));
    expect(settings, isTrue);
    await tester.ensureVisible(find.text('Live TV'));
    await tester.tap(find.text('Live TV'));
    expect(destination, 1);
    expect(tester.takeException(), isNull);
  });

  testWidgets('category search filters and opens the correct provider category', (tester) async {
    CategoryItem? opened;
    await tester.pumpWidget(MaterialApp(home: Scaffold(body: CategoryGrid(
      lang: 'en', title: 'Categories',
      categories: [CategoryItem('a', 'Belgium'), CategoryItem('b', 'Morocco')],
      onTap: (category) => opened = category,
    ))));
    await tester.enterText(find.byType(TextField), 'mor');
    await tester.pump();
    expect(find.text('Belgium'), findsNothing);
    expect(find.text('Morocco'), findsOneWidget);
    await tester.tap(find.text('Morocco'));
    expect(opened?.id, 'b');
  });
  test('latest movies follow provider dates, not fabricated recency', () {
    final catalog = HomeCatalogue.fromMovies([
      const HomeMovie('Older','', 'https://example.com/older', added: 5),
      const HomeMovie('Newer','', 'https://example.com/newer', added: 10),
      const HomeMovie('Undated','', 'https://example.com/unknown'),
    ]);
    expect(catalog.dated, isTrue);
    expect(catalog.movies.map((item) => item.title), ['Newer', 'Older']);
    expect(HomeCatalogue.fromMovies([const HomeMovie('Undated', '', 'https://example.com')]).dated, isFalse);
  });

  testWidgets('device setup shows friendly public ID and never displays the internal key', (tester) async {
    await tester.binding.setSurfaceSize(const Size(400, 900));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    String? selected;
    bool continued = false;
    await tester.pumpWidget(MaterialApp(home: DeviceSetupPage(
      lang: 'en', configured: false,
      loadIdentity: () async => const DeviceIdentity('A2-3T-BE-5Z', 'SECRET-TEST'),
      onAddSource: (source) async { selected = source; return true; },
      onContinue: () => continued = true,
    )));
    await tester.pumpAndSettle();
    expect(find.text('SECRET-TEST'), findsNothing);
    expect(find.text('A2-3T-BE-5Z'), findsOneWidget);
    expect(find.text('Website not connected'),findsOneWidget);
    expect(find.byTooltip('Show key'), findsNothing);
    await tester.ensureVisible(find.text('M3U URL'));
    await tester.tap(find.text('M3U URL'));
    await tester.pumpAndSettle();
    expect(selected, 'm3u');
    expect(find.text('Source saved'), findsOneWidget);
    await tester.ensureVisible(find.text('Continue'));
    await tester.tap(find.text('Continue'));
    expect(continued, isTrue);
  });

  testWidgets('wide home presents real playlist titles', (tester) async {
    await tester.binding.setSurfaceSize(const Size(1280, 720));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    await tester.pumpWidget(MaterialApp(home: Scaffold(body: HomePage(
      lang: 'en', openTab: (_) {}, openSettings: () {}, sourceConfigured: true,
      catalogue: Future.value(const HomeCatalogue([HomeMovie('Test Film','','https://example.com/film',added: 10)], true)),
    ))));
    await tester.pumpAndSettle();
    expect(find.text('Test Film'), findsWidgets);
    expect(find.text('Recently added films'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  test('country flags keep provider category names and avoid genre guesses', () {
    expect(categoryFlag('Belgium'),'🇧🇪');
    expect(categoryFlag('France'),'🇫🇷');
    expect(categoryFlag('MA | HD'),'🇲🇦');
    expect(categoryFlag('المغرب'),'🇲🇦');
    expect(categoryFlag('Documentary'),isNull);
  });
  testWidgets('empty artwork shows readable designed cards', (tester) async {
    await tester.pumpWidget(MaterialApp(home:Scaffold(body:Column(children:[
      const ChannelLogo(channel:Channel(name:'FR | France 2 HD',url:'https://example.com/1',group:'France',logo:'')),
      Expanded(child:PosterCard(title:'Example Film',image:'',rating:'',icon:Icons.movie,onTap:(){})),
    ]))));
    expect(find.text('F2'),findsOneWidget);
    expect(find.byType(PosterPlaceholder),findsOneWidget);
    expect(tester.takeException(),isNull);
  });

  test('catch-all catalogue opens films directly, real categories stay separate', () {
    expect(directMediaCatalogue([]),isTrue);
    expect(directMediaCatalogue([const CategoryItem('1','Other')]),isTrue);
    expect(directMediaCatalogue([const CategoryItem('1','Action')]),isFalse);
    expect(directMediaCatalogue([const CategoryItem('1','Other'),const CategoryItem('2','Action')]),isFalse);
  });
  test('provider details use actual artwork, preserving HTTP and HTTPS', () {
    final base=Uri.parse('http://example.com:8080/');
    expect(XtreamService.detailArtwork(base,{'info':{'movie_image':'/image.jpg'}}),'http://example.com:8080/image.jpg');
    expect(XtreamService.detailArtwork(base,{'info':{'movie_image':'null','cover':'https://images.example.com/cover.jpg'}}),'https://images.example.com/cover.jpg');
    expect(XtreamService.detailArtwork(base,{'info':{'backdrop_path':['https://images.example.com/background.jpg']}}),'https://images.example.com/background.jpg');
    expect(XtreamService.detailArtwork(base,{'info':{'movie_image':'file:///etc/file'}}),'');
  });
  testWidgets('missing poster requests details and retains fallback if unavailable', (tester) async {
    int calls=0;
    await tester.pumpWidget(MaterialApp(home:Scaffold(body:ProviderArtworkImage(
      image:'',fallback:const Text('No artwork'),loadImage:() async {calls++;return '';},
    ))));
    await tester.pumpAndSettle();
    expect(calls,1);
    expect(find.text('No artwork'),findsOneWidget);
    expect(tester.takeException(),isNull);
  });
  test('Xtream catalogue and detail metadata retain multiple candidates',(){
    final base=Uri.parse('http://example.com/');
    final movie=MovieItem.fromJson({'stream_id':1,'stream_icon':'/one.jpg','cover_big':'/two.jpg','images':[{'url':'/three.jpg'}]},base:base);
    expect(movie.poster,'http://example.com/two.jpg');
    expect(movie.artworkAlternatives,['http://example.com/one.jpg','http://example.com/three.jpg']);
    expect(XtreamService.detailArtworks(base,{'info':{'cover':'/one.jpg'},'movie_data':{'image':'/two.jpg'}}),
      ['http://example.com/one.jpg','http://example.com/two.jpg']);
  });
  testWidgets('when details have no images the final provider M3U fallback runs once',(tester)async{
    int details=0,backup=0;
    await tester.pumpWidget(MaterialApp(home:Scaffold(body:ProviderArtworkImage(
      image:'',fallback:const Text('No artwork'),loadCandidates:()async{details++;return [];},
      loadBackup:()async{backup++;return [];},
    ))));
    await tester.pumpAndSettle();
    expect(details,1);
    expect(backup,1);
    expect(find.text('No artwork'),findsOneWidget);
    expect(tester.takeException(),isNull);
  });
  testWidgets('channel logo requests fallback even when primary is absent',(tester)async{
    var calls=0;
    await tester.pumpWidget(MaterialApp(home:Scaffold(body:ChannelLogo(channel:Channel(
      name:'FR | France 2',url:'https://example.com/live/u/p/42.ts',group:'France',logo:'',
      loadLogo:()async{calls++;return [];},
    )))));
    await tester.pumpAndSettle();
    expect(calls,1);
    expect(find.text('F2'),findsOneWidget);
    expect(tester.takeException(),isNull);
  });
  testWidgets('country category renders a local rectangular flag and readable country name',(tester)async{
    await tester.pumpWidget(MaterialApp(home:Scaffold(body:CategoryGrid(
      lang:'fr',title:'Catégories',categories:[const CategoryItem('a','BE'),const CategoryItem('b','Documentary')],
      onTap:(_){},
    ))));
    await tester.pumpAndSettle();
    expect(find.byType(CountryTileFlag),findsOneWidget);
    expect(find.text('Belgique'),findsOneWidget);
    expect(find.text('Documentary'),findsOneWidget);
    expect(tester.takeException(),isNull);
  });

  test('Home catalogue rejects shared branding and explicit channel logo URLs', () {
    final catalog=HomeCatalogue.fromMovies([
      const HomeMovie('Film One','https://example.test/common.jpg','https://example.test/1',
        added:20,artworkAlternatives:['https://example.test/film-one.jpg']),
      const HomeMovie('Film Two','https://example.test/common.jpg','https://example.test/2',
        added:10,artworkAlternatives:['https://example.test/logos/channel.png','https://example.test/film-two.jpg']),
    ]);
    expect(catalog.movies.map((m)=>m.poster),[
      'https://example.test/film-one.jpg','https://example.test/film-two.jpg']);
  });
  test('Latest provider results exclude explicitly live records and sort by real dates', () {
    final movies=parseHomeMovies(([
      {'stream_id':1,'name':'Old Film','added':'5'},
      {'stream_id':2,'name':'Live channel','stream_type':'live','added':'999'},
      {'stream_id':3,'name':'New Film','added':'10'},
    ],'https://example.test/'));
    expect(movies.map((m)=>m.name),['New Film','Old Film']);
    final series=parseHomeSeries(([
      {'series_id':1,'name':'Old Show','last_modified':'5'},
      {'series_id':2,'name':'New Show','last_modified':'10'},
    ],'https://example.test/'));
    expect(series.map((m)=>m.name),['New Show','Old Show']);
  });
  testWidgets('home film carousel advances manually and displays series separately',(tester)async {
    await tester.binding.setSurfaceSize(const Size(1000,1000));
    addTearDown(()=>tester.binding.setSurfaceSize(null));
    await tester.pumpWidget(MaterialApp(home:Scaffold(body:HomePage(lang:'en',
      openTab:(_){},openSettings:(){},sourceConfigured:true,
      catalogue:Future.value(const HomeCatalogue([
        HomeMovie('First Film','','https://example.test/1',added:2),
        HomeMovie('Second Film','','https://example.test/2',added:1)],true)),
      seriesCatalogue:Future.value(const HomeCatalogue([
        HomeMovie('Series Title','','https://example.test/3',added:2)],true)),
    ))));
    await tester.pumpAndSettle();
    expect(find.text('Recently updated series'),findsOneWidget);
    expect(find.text('1 / 2'),findsOneWidget);
    await tester.tap(find.byTooltip('Next film'));
    await tester.pump();
    expect(find.text('2 / 2'),findsOneWidget);
    await tester.pumpWidget(const SizedBox.shrink());
    expect(tester.takeException(),isNull);
  });
  test('provider Home does not promote Majestic or blanks ahead of poster-bearing movies',(){
    final movies=parseHomeMovies(([
      {'stream_id':1,'name':'Majestic | Action','added':'999'},
      for(var i=0;i<20;i++){'stream_id':i+2,'name':'Blank $i'},
      {'stream_id':30,'name':'Actual Film','cover':'/film.jpg'},
    ],'https://example.test/'));
    expect(movies.first.name,'Actual Film');
    expect(movies.any((e)=>e.name.contains('Majestic')),isFalse);
    final home=HomeCatalogue.fromMovies(const [HomeMovie('Blank','','https://example.test/1'),
      HomeMovie('Actual Film','https://example.test/film.jpg','https://example.test/2')]);
    expect(home.movies.first.title,'Actual Film');
  });

}

