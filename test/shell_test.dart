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
}
