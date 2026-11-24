import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'helpers/app_harness.dart';

void main() {
  testWidgets('shell shows the four tabs', (tester) async {
    await bootApp(tester);
    expect(find.descendant(of: find.byType(NavigationBar), matching: find.text('Journal')), findsOneWidget);
    expect(find.text('Insights'), findsOneWidget);
    expect(find.text('Accounts'), findsOneWidget);
    expect(find.text('More'), findsOneWidget);
    await tester.tap(find.text('More'));
    await settle(tester);
    expect(find.descendant(of: find.byType(AppBar), matching: find.text('Settings')), findsOneWidget);
    await finish(tester);
  });

  Finder journalButton() => find.descendant(of: find.byType(NavigationBar), matching: find.text('Journal'));
  int journalTab(WidgetTester tester) => tester.widget<TabBar>(find.byType(TabBar)).controller!.index;
  Future<void> openMonths(WidgetTester tester) async {
    await tester.tap(find.descendant(of: find.byType(TabBar), matching: find.text('Months')));
    await settle(tester);
    expect(journalTab(tester), 2);
  }

  testWidgets('double tapping Journal goes back to the Days tab', (tester) async {
    await bootApp(tester);
    await openMonths(tester);
    await tester.tap(journalButton());
    await tester.tap(journalButton());
    await settle(tester);
    expect(journalTab(tester), 0);
    await finish(tester);
  });

  testWidgets('a single tap, or two slow taps, leave the Journal tab alone', (tester) async {
    await bootApp(tester);
    await openMonths(tester);
    await tester.tap(journalButton());
    await settle(tester);
    expect(journalTab(tester), 2);
    await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 600)));
    await tester.tap(journalButton());
    await settle(tester);
    expect(journalTab(tester), 2);
    await finish(tester);
  });

  testWidgets('double tapping Journal from another tab lands on Days', (tester) async {
    await bootApp(tester);
    await openMonths(tester);
    await tester.tap(find.text('More'));
    await settle(tester);
    await tester.tap(journalButton());
    await tester.tap(journalButton());
    await settle(tester);
    expect(journalTab(tester), 0);
    await finish(tester);
  });
}
