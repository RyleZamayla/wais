import 'package:cashcompass/core/db/database.dart';
import 'package:cashcompass/core/db/providers.dart';
import 'package:cashcompass/main.dart';
import 'package:drift/drift.dart' show driftRuntimeOptions;
import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

/// Lets database streams deliver (real async), then advances animations a bounded amount.
/// Not pumpAndSettle: loading spinners animate forever.
Future<void> settle(WidgetTester t) async {
  for (var i = 0; i < 3; i++) {
    await t.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 150)));
    await t.pump(const Duration(milliseconds: 400));
  }
}

/// Dispose the tree inside the test so Drift's stream clean-up timers are flushed
/// before the framework's pending-timer check.
Future<void> finish(WidgetTester tester) async {
  await tester.pumpWidget(const SizedBox());
  await tester.pump(const Duration(seconds: 1));
}

Future<AppDatabase> boot(WidgetTester tester) async {
  final db = AppDatabase(NativeDatabase.memory());
  addTearDown(() => tester.runAsync(db.close));
  await tester.pumpWidget(ProviderScope(overrides: [databaseProvider.overrideWithValue(db)], child: const CashCompassApp()));
  await settle(tester);
  await tester.tap(find.text('Accounts'));
  await settle(tester);
  return db;
}

void main() {
  driftRuntimeOptions.dontWarnAboutMultipleDatabases = true;

  testWidgets('add a card account from the Accounts tab', (tester) async {
    await boot(tester);
    expect(find.text('Assets'), findsOneWidget);
    expect(find.text('Liabilities'), findsOneWidget);

    await tester.tap(find.byTooltip('Add account'));
    await settle(tester);

    // Switch group to Card, which reveals the billing-cycle fields.
    await tester.tap(find.byType(DropdownButtonFormField<int>));
    await settle(tester);
    await tester.tap(find.text('Card').last);
    await settle(tester);
    expect(find.text('Statement day'), findsOneWidget);
    expect(find.text('Amount owed'), findsOneWidget);

    await tester.enterText(find.widgetWithText(TextFormField, 'Name'), 'Test Card');
    await tester.enterText(find.widgetWithText(TextFormField, 'Amount owed'), '1,500.50');
    await tester.scrollUntilVisible(find.text('Save'), 200, scrollable: find.byType(Scrollable).first);
    await tester.tap(find.text('Save'));
    await settle(tester);

    expect(find.text('Test Card'), findsOneWidget);
    expect(find.textContaining('1,500.50'), findsWidgets);
    await finish(tester);
  });

  testWidgets('blank name is rejected', (tester) async {
    await boot(tester);
    await tester.tap(find.byTooltip('Add account'));
    await settle(tester);
    await tester.tap(find.text('Save'));
    await settle(tester);
    expect(find.text('Please enter a name'), findsOneWidget);
    await finish(tester);
  });
}
