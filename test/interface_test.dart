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

  testWidgets('device setup masks the key and selects the requested source', (tester) async {
    await tester.binding.setSurfaceSize(const Size(400, 900));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    String? selected;
    bool continued = false;
    await tester.pumpWidget(MaterialApp(home: DeviceSetupPage(
      lang: 'en', configured: false,
      loadIdentity: () async => const DeviceIdentity('AV-TEST', 'SECRET-TEST'),
      onAddSource: (source) async { selected = source; return true; },
      onContinue: () => continued = true,
    )));
    await tester.pumpAndSettle();
    expect(find.text('SECRET-TEST'), findsNothing);
    await tester.tap(find.byTooltip('Show key'));
    await tester.pumpAndSettle();
    expect(find.text('SECRET-TEST'), findsOneWidget);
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
}
