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

  test('trial days remaining derives from server seconds',(){
    expect(trialDaysRemaining(1296000),15);
    expect(trialDaysRemaining(86401),2);
    expect(trialDaysRemaining(1),1);
    expect(trialDaysRemaining(0),0);
    expect(trialDaysRemaining(-1),0);
  });
  testWidgets('preview home displays 15-day information and opens plans without payment',(tester)async{
    await tester.binding.setSurfaceSize(const Size(400,1100));
    addTearDown(()=>tester.binding.setSurfaceSize(null));
    await tester.pumpWidget(MaterialApp(
      builder:(context,child)=>ProAccessScope(child:child!,preview:true,paid:false,trialActive:false,daysLeft:0,
        buildPlans:(details)=>PlanPage(lang:'nl',demo:true,details:details)),
      home:const Scaffold(body:ProStatusCard(lang:'nl')),
    ));
    expect(find.text('15 dagen gratis proberen'),findsOneWidget);
    expect(find.text('Testversie • geen aankopen'),findsOneWidget);
    await tester.tap(find.text('15 dagen gratis proberen'));
    await tester.pumpAndSettle();
    expect(find.text('15 dagen gratis'),findsOneWidget);
    for(final button in tester.widgetList<FilledButton>(find.byType(FilledButton))){
      expect(button.onPressed,isNull);
    }
    expect(tester.takeException(),isNull);
  });
  testWidgets('verified trial displays remaining days, without asking to restart',(tester)async{
    await tester.binding.setSurfaceSize(const Size(400,1250));
    addTearDown(()=>tester.binding.setSurfaceSize(null));
    await tester.pumpWidget(const MaterialApp(home:PlanPage(lang:'en',trialRunning:true,daysLeft:8,details:true)));
    expect(find.text('8 days remaining'),findsOneWidget);
    expect(find.text('Start trial'),findsNothing);
    expect(find.text('No automatic payment when the trial ends.'),findsOneWidget);
  });
}

