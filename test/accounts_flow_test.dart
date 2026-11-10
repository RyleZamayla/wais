import 'package:wais/core/db/database.dart';
import 'package:wais/core/db/providers.dart';
import 'package:wais/main.dart';
import 'package:drift/drift.dart' show driftRuntimeOptions;
import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import 'helpers/app_harness.dart';

Future<AppDatabase> boot(WidgetTester tester) async {
  final db = AppDatabase(NativeDatabase.memory());
  addTearDown(() => tester.runAsync(db.close));
  await tester.pumpWidget(ProviderScope(overrides: [databaseProvider.overrideWithValue(db)], child: const WaisApp()));
  await settle(tester);
  await tester.tap(find.text('Accounts'));
  await settle(tester);
  return db;
}

void main() {
  driftRuntimeOptions.dontWarnAboutMultipleDatabases = true;

  testWidgets('add a card account from the Accounts tab', (tester) async {
    await boot(tester);
    expect(find.textContaining('Assets'), findsOneWidget);
    expect(find.textContaining('Liabilities'), findsOneWidget);
    expect(find.text('Net worth'), findsOneWidget);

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

  testWidgets('create a new group from the account form and use it', (tester) async {
    useTallScreen(tester);
    final db = await boot(tester);
    await tester.tap(find.byTooltip('Add account'));
    await settle(tester);

    await tester.tap(find.byType(DropdownButtonFormField<int>));
    await settle(tester);
    await tester.tap(find.text('New group…'));
    await settle(tester);

    final dialog = find.byType(AlertDialog);
    await tester.enterText(find.descendant(of: dialog, matching: find.byType(TextField)), 'Crypto');
    await tester.tap(find.descendant(of: dialog, matching: find.text('Save')));
    await settle(tester);

    // The new group is selected in the dropdown and the dialog is gone.
    expect(dialog, findsNothing);
    expect(find.text('Crypto'), findsOneWidget);

    await tester.enterText(find.widgetWithText(TextFormField, 'Name'), 'Coin Wallet');
    await tester.tap(find.text('Save'));
    await settle(tester);

    expect(find.text('Coin Wallet'), findsOneWidget);
    final groups = await tester.runAsync(() => db.select(db.accountGroups).get());
    final accts = await tester.runAsync(() => db.select(db.accounts).get());
    final crypto = groups!.singleWhere((g) => g.name == 'Crypto');
    expect(accts!.single.groupId, crypto.id);
    await finish(tester);
  });

  testWidgets('cancelling New group keeps the previous group', (tester) async {
    useTallScreen(tester);
    await boot(tester);
    await tester.tap(find.byTooltip('Add account'));
    await settle(tester);
    await tester.tap(find.byType(DropdownButtonFormField<int>));
    await settle(tester);
    await tester.tap(find.text('New group…'));
    await settle(tester);
    await tester.tap(find.descendant(of: find.byType(AlertDialog), matching: find.text('Cancel')));
    await settle(tester);
    expect(find.byType(AlertDialog), findsNothing);
    expect(find.text('Cash'), findsOneWidget); // still the first group
    await finish(tester);
  });
}
