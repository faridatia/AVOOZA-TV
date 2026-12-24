import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import '../lib/main.dart';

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
}
