import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/intl.dart';

import 'helpers/app_harness.dart';

void main() {
  testWidgets('shell shows 4 tabs and today as month/day', (tester) async {
    await bootApp(tester);
    expect(find.text(DateFormat.Md('en').format(DateTime.now())), findsOneWidget);
    expect(find.text('Stats'), findsOneWidget);
    expect(find.text('Accounts'), findsOneWidget);
    expect(find.text('More'), findsOneWidget);
    await tester.tap(find.text('More'));
    await settle(tester);
    expect(find.descendant(of: find.byType(AppBar), matching: find.text('Settings')), findsOneWidget);
    await finish(tester);
  });
}
