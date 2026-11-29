import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:wais/core/db/database.dart';
import 'package:wais/core/db/drift_repositories.dart';
import 'package:wais/core/db/repositories.dart';
import 'package:wais/core/db/tables.dart';

import 'helpers/app_harness.dart';

Finder field(String label) => find.widgetWithText(TextFormField, label);

/// Save inside the open bottom sheet (the transaction form's own Save is on screen behind it).
Future<void> saveSheet(WidgetTester tester) async {
  await tester.tap(find.descendant(of: find.byType(BottomSheet), matching: find.text('Save')));
  await settle(tester);
}

Future<void> openNewTransaction(WidgetTester tester) async {
  await tester.tap(find.byTooltip('New transaction'));
  await settle(tester);
}

void main() {
  testWidgets('with nothing set up, a transaction can be recorded by creating the account on the spot', (tester) async {
    final h = await bootApp(tester);
    await openNewTransaction(tester);
    // The form is usable even though there are no accounts yet.
    expect(find.text('Select account'), findsOneWidget);

    await tester.tap(find.text('Select account'));
    await settle(tester);
    await tester.tap(find.byKey(const Key('new-account')));
    await settle(tester);
    await tester.enterText(field('Name'), 'Savings');
    await tester.tap(find.text('Save'));
    await settle(tester);

    // Back on the transaction form with the new account already chosen.
    expect(find.text('New transaction'), findsOneWidget);
    expect(find.text('Savings'), findsOneWidget);
    expect(find.text('Select account'), findsNothing);

    await tester.enterText(field('Amount'), '250');
    await tester.tap(find.text('Save'));
    await settle(tester);
    final txs = await real(tester, () => DriftTransactionRepository(h.db, h.files).watchAll().first);
    final accounts = await real(tester, () => h.db.select(h.db.accounts).get());
    expect((txs.single.amount, txs.single.accountId), (25000, accounts.single.id));
    await finish(tester);
  });

  testWidgets('backing out of the new-account form leaves the choice unchanged', (tester) async {
    final h = await bootApp(tester);
    await openNewTransaction(tester);
    await tester.tap(find.text('Select account'));
    await settle(tester);
    await tester.tap(find.byKey(const Key('new-account')));
    await settle(tester);
    await tester.tap(find.byTooltip('Back'));
    await settle(tester);
    expect(find.text('New transaction'), findsOneWidget);
    expect(find.text('Select account'), findsOneWidget);
    expect(await real(tester, () => h.db.select(h.db.accounts).get()), isEmpty);
    await finish(tester);
  });

  testWidgets('a new category is created from the picker and selected', (tester) async {
    final h = await bootApp(tester);
    await seedAccounts(tester, h.db);
    await openNewTransaction(tester);
    await tester.tap(find.text('No category'));
    await settle(tester);
    await tester.tap(find.byKey(const Key('new-category')));
    await settle(tester);
    await tester.enterText(find.widgetWithText(TextField, 'Name'), 'Pets');
    await saveSheet(tester);

    expect(find.text('Pets'), findsOneWidget); // shown on the category tile
    expect(find.text('No category'), findsNothing);
    final cats = await real(tester, () => h.db.select(h.db.categories).get());
    final pets = cats.singleWhere((c) => c.name == 'Pets');
    expect(pets.type, TxType.expense); // follows the type the transaction is set to
    await finish(tester);
  });

  testWidgets('a subcategory is added under a main category from the picker, and selected', (tester) async {
    final h = await bootApp(tester);
    await seedAccounts(tester, h.db);
    final parentId = await real(
      tester,
      () => h.db.into(h.db.categories).insert(CategoriesCompanion.insert(name: 'Pets', type: TxType.expense)),
    );
    await openNewTransaction(tester);
    await tester.tap(find.text('No category'));
    await settle(tester);
    await tester.tap(find.byKey(Key('new-sub-$parentId')));
    await settle(tester);
    await tester.enterText(find.widgetWithText(TextField, 'Name'), 'Vet');
    await saveSheet(tester);
    final cats = await real(tester, () => h.db.select(h.db.categories).get());
    expect(cats.singleWhere((c) => c.name == 'Vet').parentId, parentId);
    expect(find.textContaining('Vet'), findsOneWidget);
    await finish(tester);
  });

  testWidgets('a new income category follows the transaction type', (tester) async {
    final h = await bootApp(tester);
    await seedAccounts(tester, h.db);
    await openNewTransaction(tester);
    await tester.tap(find.text('Income').first);
    await settle(tester);
    await tester.tap(find.text('No category'));
    await settle(tester);
    await tester.tap(find.byKey(const Key('new-category')));
    await settle(tester);
    await tester.enterText(find.widgetWithText(TextField, 'Name'), 'Side gig');
    await saveSheet(tester);
    final cats = await real(tester, () => h.db.select(h.db.categories).get());
    expect(cats.singleWhere((c) => c.name == 'Side gig').type, TxType.income);
    expect(find.text('Side gig'), findsOneWidget);
    await finish(tester);
  });

  testWidgets('a finished event is left out of the event picker, and reopening brings it back', (tester) async {
    final h = await bootApp(tester);
    await seedAccounts(tester, h.db);
    final repo = DriftEventRepository(h.db, h.files);
    final day = DateTime(2026, 11, 1);
    await real(tester, () async {
      final a = await repo.add(EventDraft(name: 'Old wedding', startDate: day, endDate: day));
      await repo.add(EventDraft(name: 'Next trip', startDate: day, endDate: day));
      await repo.setFinished(a, true);
    });
    await openNewTransaction(tester);
    await tester.tap(find.text('Not part of an event'));
    await settle(tester);
    expect(find.text('Next trip'), findsOneWidget);
    expect(find.text('Old wedding'), findsNothing);
    await finish(tester);
  });

  testWidgets('a new event is planned from the picker with the full event form, and selected', (tester) async {
    final h = await bootApp(tester);
    await seedAccounts(tester, h.db);
    await openNewTransaction(tester);
    await tester.tap(find.text('Not part of an event'));
    await settle(tester);
    await tester.tap(find.byKey(const Key('new-event')));
    await settle(tester);

    // An empty name is refused.
    await tester.tap(find.text('Save'));
    await settle(tester);
    expect(find.text('Give the event a name'), findsOneWidget);

    await tester.enterText(find.widgetWithText(TextFormField, 'Event name'), 'Birthday party');
    await tester.tap(find.byType(Switch)); // keep it out of the monthly budget
    await tester.tap(find.byIcon(Icons.cake));
    await settle(tester);
    await tester.tap(find.text('Save'));
    await settle(tester);

    // Straight back on the transaction, not on the event's own screen.
    expect(find.text('New transaction'), findsOneWidget);
    expect(find.text('Birthday party'), findsOneWidget);
    expect(find.text('Not part of an event'), findsNothing);
    final e = (await real(tester, () => h.db.select(h.db.events).get())).single;
    expect((e.name, e.startDate, e.endDate, e.iconIndex, e.excludeFromMonthly), ('Birthday party', DateTime(2026, 11, 10), DateTime(2026, 11, 10), 1, true));
    await finish(tester);
  });

  testWidgets('an event name that is already taken is refused, whatever the capitals', (tester) async {
    final h = await bootApp(tester);
    await seedAccounts(tester, h.db);
    await real(tester, () => DriftEventRepository(h.db, h.files).add(EventDraft(name: 'Birthday party', startDate: DateTime(2026, 12, 1), endDate: DateTime(2026, 12, 1))));
    await openNewTransaction(tester);
    await tester.tap(find.text('Not part of an event'));
    await settle(tester);
    await tester.tap(find.byKey(const Key('new-event')));
    await settle(tester);
    await tester.enterText(find.widgetWithText(TextFormField, 'Event name'), '  birthday PARTY ');
    await tester.tap(find.text('Save'));
    await settle(tester);
    expect(find.text('You already have an event with this name'), findsOneWidget);
    expect(await real(tester, () => h.db.select(h.db.events).get()), hasLength(1));
    await finish(tester);
  });

  testWidgets('the saved transaction keeps the account, category and event that were just created', (tester) async {
    final h = await bootApp(tester);
    await openNewTransaction(tester);
    await tester.tap(find.text('Select account'));
    await settle(tester);
    await tester.tap(find.byKey(const Key('new-account')));
    await settle(tester);
    await tester.enterText(field('Name'), 'Cash');
    await tester.tap(find.text('Save'));
    await settle(tester);

    await tester.tap(find.text('No category'));
    await settle(tester);
    await tester.tap(find.byKey(const Key('new-category')));
    await settle(tester);
    await tester.enterText(find.widgetWithText(TextField, 'Name'), 'Gifts');
    await saveSheet(tester);

    await tester.tap(find.text('Not part of an event'));
    await settle(tester);
    await tester.tap(find.byKey(const Key('new-event')));
    await settle(tester);
    await tester.enterText(find.widgetWithText(TextFormField, 'Event name'), 'Wedding');
    await tester.tap(find.text('Save'));
    await settle(tester);

    await tester.enterText(field('Amount'), '1000');
    await tester.tap(find.text('Save'));
    await settle(tester);
    final tx = (await real(tester, () => h.db.select(h.db.transactions).get())).single;
    final account = (await real(tester, () => h.db.select(h.db.accounts).get())).single;
    final category = (await real(tester, () => h.db.select(h.db.categories).get())).singleWhere((c) => c.name == 'Gifts');
    final event = (await real(tester, () => h.db.select(h.db.events).get())).single;
    expect((tx.accountId, tx.categoryId, tx.eventId), (account.id, category.id, event.id));
    await finish(tester);
  });
}
