import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import '../lib/pro.dart';

void main() {
  testWidgets('preview shows all three plans and never charges', (tester) async {
    await tester.binding.setSurfaceSize(const Size(500,1800));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    var called = false;
    await tester.pumpWidget(MaterialApp(home:PlanPage(lang:'en',demo:true,
      onTrial:()=>called=true,onAnnual:()=>called=true,onLifetime:()=>called=true)));
    await tester.pumpAndSettle();
    expect(find.text('15 days free'),findsOneWidget);
    expect(find.text('Target: €5 / year'),findsOneWidget);
    expect(find.text('Target: €10'),findsOneWidget);
    for(final button in tester.widgetList<FilledButton>(find.byType(FilledButton))) {
      expect(button.onPressed,isNull);
    }
    expect(called,isFalse);
  });
  testWidgets('actual price and lifetime choice when trial is not eligible', (tester) async {
    await tester.binding.setSurfaceSize(const Size(500,1600));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    var lifetime = false;
    await tester.pumpWidget(MaterialApp(home:PlanPage(lang:'en',
      annualPrice:'€4.99',lifetimePrice:'€9.99',onLifetime:()=>lifetime=true)));
    expect(find.text('15 days free'),findsNothing);
    expect(find.text('€4.99 / year'),findsOneWidget);
    expect(find.text('€9.99'),findsOneWidget);
    await tester.tap(find.text('Buy lifetime'));
    expect(lifetime,isTrue);
  });
}
