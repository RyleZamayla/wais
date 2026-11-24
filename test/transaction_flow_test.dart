import 'package:wais/core/db/drift_repositories.dart';
import 'package:wais/core/db/repositories.dart';
import 'package:wais/core/db/tables.dart';
import 'package:wais/core/utils/recurrence.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'helpers/app_harness.dart';

Finder field(String label) => find.widgetWithText(TextFormField, label);

Future<void> openNewTransaction(WidgetTester tester) async {
  await tester.tap(find.byTooltip('New transaction'));
  await settle(tester);
}

/// A new transaction starts with no account; picks [name] on the (first) account tile.
Future<void> pickAccount(WidgetTester tester, String name) async {
  await tester.tap(find.text('Select account').first);
  await settle(tester);
  await tester.tap(find.text(name).last);
  await settle(tester);
}

Future<void> save(WidgetTester tester) async {
  await tester.tap(find.text('Save'));
  await settle(tester);
}

void main() {
  testWidgets('add an expense with a category and note', (tester) async {
    final h = await bootApp(tester);
    final ids = await seedAccounts(tester, h.db);
    final food = await categoryId(tester, h.db, 'Food');

    await openNewTransaction(tester);
    await pickAccount(tester, 'Wallet');
    expect(find.text('New transaction'), findsOneWidget);

    await tester.enterText(field('Amount'), '1,234.50');
    await tester.tap(find.text('No category'));
    await settle(tester);
    await tester.tap(find.text('Food'));
    await settle(tester);
    await tester.enterText(find.widgetWithText(TextField, 'Note'), 'Team lunch');
    await save(tester);

    final txs = await real(tester, () => DriftTransactionRepository(h.db, h.files).watchAll().first);
    expect(txs.length, 1);
    final t = txs.single;
    expect((t.type, t.amount, t.accountId, t.categoryId, t.note), (TxType.expense, 123450, ids.wallet, food, 'Team lunch'));
    // Back on the list, showing the new entry (the note is the row title, the amount on the right).
    expect(find.text('Team lunch'), findsOneWidget);
    expect(find.text('₱1,234.50'), findsNWidgets(2)); // the day's total and the row itself
    await finish(tester);
  });

  testWidgets('an amount of zero or nothing is rejected', (tester) async {
    final h = await bootApp(tester);
    await seedAccounts(tester, h.db);
    await openNewTransaction(tester);
    await save(tester);
    expect(find.text('Enter an amount greater than zero'), findsOneWidget);
    await tester.enterText(field('Amount'), '0');
    await save(tester);
    expect(find.text('Enter an amount greater than zero'), findsOneWidget);
    expect(await real(tester, () => h.db.select(h.db.transactions).get()), isEmpty);
    await finish(tester);
  });

  testWidgets('with no accounts the form asks the user to add one first', (tester) async {
    await bootApp(tester);
    await openNewTransaction(tester);
    expect(find.textContaining('Add an account first'), findsOneWidget);
    await finish(tester);
  });

  testWidgets('transfer with a fee debits the fee from the source account only', (tester) async {
    final h = await bootApp(tester);
    final ids = await seedAccounts(tester, h.db);
    await openNewTransaction(tester);
    await pickAccount(tester, 'Wallet');

    await tester.tap(find.text('Transfer').first);
    await settle(tester);
    expect(find.text('No category'), findsNothing); // transfers have no category

    await save(tester); // missing amount and destination
    expect(find.text('Choose an account'), findsOneWidget);

    await tester.tap(find.text('Select account')); // the "To" tile
    await settle(tester);
    await tester.tap(find.text('Bank'));
    await settle(tester);
    await tester.enterText(field('Amount'), '200');
    await tester.enterText(field('Fee (optional)'), '5');
    await save(tester);

    final accts = await real(tester, () => DriftAccountRepository(h.db).watchAccounts().first);
    expect(accts.firstWhere((a) => a.id == ids.wallet).balance, 100000 - 20000 - 500);
    expect(accts.firstWhere((a) => a.id == ids.bank).balance, 20000);
    final t = (await real(tester, () => DriftTransactionRepository(h.db, h.files).watchAll().first)).single;
    expect((t.type, t.feeMinor, t.categoryId), (TxType.transfer, 500, null));
    await finish(tester);
  });

  testWidgets('swapping the accounts of a transfer', (tester) async {
    final h = await bootApp(tester);
    final ids = await seedAccounts(tester, h.db);
    await openNewTransaction(tester);
    await pickAccount(tester, 'Wallet');
    await tester.tap(find.text('Transfer').first);
    await settle(tester);
    await tester.tap(find.text('Select account'));
    await settle(tester);
    await tester.tap(find.text('Bank'));
    await settle(tester);
    await tester.tap(find.byTooltip('Swap accounts'));
    await settle(tester);
    await tester.enterText(field('Amount'), '50');
    await save(tester);
    final t = (await real(tester, () => DriftTransactionRepository(h.db, h.files).watchAll().first)).single;
    expect((t.accountId, t.toAccountId), (ids.bank, ids.wallet));
    await finish(tester);
  });

  testWidgets('edit an existing transaction', (tester) async {
    final h = await bootApp(tester);
    final ids = await seedAccounts(tester, h.db);
    final food = await categoryId(tester, h.db, 'Food');
    final repo = DriftTransactionRepository(h.db, h.files);
    final id = await real(tester, () => repo.add(TxDraft(
          type: TxType.expense, date: DateTime.now(), amount: 5000, accountId: ids.wallet, categoryId: food, note: 'Lunch')));
    await settle(tester);

    await tester.tap(find.text('Lunch'));
    await settle(tester);
    expect(find.text('Edit transaction'), findsOneWidget);
    expect(tester.widget<TextFormField>(field('Amount')).controller!.text, '50.00');

    await tester.enterText(field('Amount'), '75');
    await save(tester);
    final d = (await real(tester, () => repo.getDetail(id)))!;
    expect(d.record.amount, 7500);
    expect(d.record.note, 'Lunch');
    await finish(tester);
  });

  testWidgets('the form has no description field, and one saved earlier survives an edit and is not copied', (tester) async {
    final h = await bootApp(tester);
    final ids = await seedAccounts(tester, h.db);
    final food = await categoryId(tester, h.db, 'Food');
    final repo = DriftTransactionRepository(h.db, h.files);
    final id = await real(tester, () => repo.add(TxDraft(
          type: TxType.expense, date: DateTime(DateTime.now().year, DateTime.now().month, 1), amount: 5000,
          accountId: ids.wallet, categoryId: food, note: 'Lunch', description: 'With the team')));
    await settle(tester);

    await tester.tap(find.text('Lunch'));
    await settle(tester);
    expect(find.text('Edit transaction'), findsOneWidget);
    expect(find.widgetWithText(TextField, 'Description'), findsNothing);
    await tester.enterText(field('Amount'), '75');
    await save(tester);
    final d = (await real(tester, () => repo.getDetail(id)))!;
    expect(d.record.amount, 7500);
    expect(d.record.description, 'With the team'); // kept, though the form cannot show it

    await tester.tap(find.text('Lunch'));
    await settle(tester);
    await tester.tap(find.byTooltip('Copy'));
    await settle(tester);
    expect(find.text('New transaction'), findsOneWidget);
    expect(find.widgetWithText(TextField, 'Description'), findsNothing);
    await finish(tester);
  });

  testWidgets('bookmark, copy and delete from the edit screen', (tester) async {
    final h = await bootApp(tester);
    final ids = await seedAccounts(tester, h.db);
    final food = await categoryId(tester, h.db, 'Food');
    final repo = DriftTransactionRepository(h.db, h.files);
    final id = await real(tester, () => repo.add(TxDraft(
          type: TxType.expense, date: DateTime(DateTime.now().year, DateTime.now().month, 1), amount: 5000,
          accountId: ids.wallet, categoryId: food, note: 'Lunch')));
    await settle(tester);

    // Bookmark
    await tester.tap(find.text('Lunch'));
    await settle(tester);
    await tester.tap(find.byTooltip('Bookmark'));
    await settle(tester);
    expect((await real(tester, () => repo.getDetail(id)))!.record.bookmarked, isTrue);
    expect(find.byTooltip('Remove bookmark'), findsOneWidget);

    // Copy: opens a new transaction pre-filled, dated today
    await tester.tap(find.byTooltip('Copy'));
    await settle(tester);
    expect(find.text('New transaction'), findsOneWidget);
    expect(tester.widget<TextFormField>(field('Amount')).controller!.text, '50.00');
    expect(find.text('Food'), findsOneWidget);
    await save(tester);
    final all = await real(tester, () => repo.watchAll().first);
    expect(all.length, 2);
    final copy = all.firstWhere((t) => t.id != id);
    expect((copy.amount, copy.note, copy.bookmarked), (5000, 'Lunch', false)); // bookmark is not copied
    expect(copy.date.isBefore(all.firstWhere((t) => t.id == id).date), isFalse); // a copy is dated today

    // Delete one of the two
    await tester.tap(find.text('Lunch').first);
    await settle(tester);
    await tester.tap(find.byTooltip('Delete'));
    await settle(tester);
    expect(find.text('Delete transaction?'), findsOneWidget);
    await tester.tap(find.descendant(of: find.byType(AlertDialog), matching: find.text('Delete')));
    await settle(tester);
    expect((await real(tester, () => repo.watchAll().first)).length, 1);
    await finish(tester);
  });

  testWidgets('choosing a remembered note fills in the amount and category', (tester) async {
    final h = await bootApp(tester);
    final ids = await seedAccounts(tester, h.db);
    final food = await categoryId(tester, h.db, 'Food');
    final repo = DriftTransactionRepository(h.db, h.files);
    await real(tester, () => repo.add(TxDraft(
          type: TxType.expense, date: DateTime.now(), amount: 4500, accountId: ids.wallet, categoryId: food, note: 'Coffee beans')));
    await settle(tester);

    await openNewTransaction(tester);
    await tester.enterText(find.widgetWithText(TextField, 'Note'), 'coff');
    await settle(tester);
    await tester.tap(find.widgetWithText(ListTile, 'Coffee beans'));
    await settle(tester);
    expect(tester.widget<TextFormField>(field('Amount')).controller!.text, '45.00');
    expect(find.text('Food'), findsOneWidget);
    await finish(tester);
  });

  testWidgets('a remembered note does not overwrite an amount already typed', (tester) async {
    final h = await bootApp(tester);
    final ids = await seedAccounts(tester, h.db);
    final repo = DriftTransactionRepository(h.db, h.files);
    await real(tester, () => repo.add(TxDraft(type: TxType.expense, date: DateTime.now(), amount: 4500, accountId: ids.wallet, note: 'Coffee beans')));
    await settle(tester);
    await openNewTransaction(tester);
    await tester.enterText(field('Amount'), '99');
    await tester.enterText(find.widgetWithText(TextField, 'Note'), 'coff');
    await settle(tester);
    await tester.tap(find.widgetWithText(ListTile, 'Coffee beans'));
    await settle(tester);
    expect(tester.widget<TextFormField>(field('Amount')).controller!.text, '99.00'); // tidied when focus left the field
    await finish(tester);
  });

  testWidgets('tags, a photo and a repeat are saved with the transaction', (tester) async {
    final h = await bootApp(tester);
    await seedAccounts(tester, h.db);
    h.files.toPick.add('attachments/receipt.jpg');
    await openNewTransaction(tester);
    await pickAccount(tester, 'Wallet');
    await tester.enterText(field('Amount'), '30');

    // Tag: create "Work" in the sheet
    await tester.tap(find.text('Tag'));
    await settle(tester);
    await tester.enterText(find.widgetWithText(TextField, 'New tag'), 'Work');
    await tester.tap(find.byTooltip('Add'));
    await settle(tester);
    await tester.tap(find.text('Done'));
    await settle(tester);
    expect(find.widgetWithText(InputChip, 'Work'), findsOneWidget);

    // Photo
    await tester.tap(find.byTooltip('Attach photo'));
    await settle(tester);
    await tester.tap(find.text('Choose from library'));
    await settle(tester);
    expect(find.byTooltip('Remove photo'), findsOneWidget);

    // Repeat monthly
    await tester.tap(find.text('Does not repeat'));
    await settle(tester);
    await tester.tap(find.text('Repeat'));
    await settle(tester);
    await tester.tap(find.text('Done'));
    await settle(tester);
    expect(find.text('Repeats monthly'), findsOneWidget);

    await save(tester);
    final repo = DriftTransactionRepository(h.db, h.files);
    final t = (await real(tester, () => repo.watchAll().first)).single;
    final d = (await real(tester, () => repo.getDetail(t.id)))!;
    expect(d.photoPaths, ['attachments/receipt.jpg']);
    expect(d.tagIds.length, 1);
    expect(d.frequency, Frequency.monthly);
    await finish(tester);
  });

  testWidgets('an installment needs at least two payments', (tester) async {
    final h = await bootApp(tester);
    await seedAccounts(tester, h.db);
    await openNewTransaction(tester);
    await tester.tap(find.text('Does not repeat'));
    await settle(tester);
    await tester.tap(find.text('Installment'));
    await settle(tester);
    await tester.enterText(find.widgetWithText(TextField, 'Number of payments (including this one)'), '1');
    await tester.tap(find.text('Done'));
    await settle(tester);
    expect(find.text('Enter a valid amount'), findsOneWidget);
    await tester.enterText(find.widgetWithText(TextField, 'Number of payments (including this one)'), '6');
    await tester.tap(find.text('Done'));
    await settle(tester);
    expect(find.text('6 payments, monthly'), findsOneWidget);
    await finish(tester);
  });

  testWidgets('a transaction that already repeats cannot have its repeat changed', (tester) async {
    final h = await bootApp(tester);
    final ids = await seedAccounts(tester, h.db);
    final food = await categoryId(tester, h.db, 'Food');
    final repo = DriftTransactionRepository(h.db, h.files);
    await real(tester, () => repo.add(TxDraft(
          type: TxType.expense, date: DateTime.now(), amount: 1000, accountId: ids.wallet, categoryId: food,
          recurrence: const RecurrenceDraft(frequency: Frequency.monthly))));
    await settle(tester);
    await tester.tap(find.text('Food'));
    await settle(tester);
    expect(find.text('Repeats monthly'), findsOneWidget);
    expect(find.textContaining('already repeats'), findsOneWidget);
    await finish(tester);
  });

  testWidgets('switching type clears a category that does not fit', (tester) async {
    final h = await bootApp(tester);
    await seedAccounts(tester, h.db);
    await openNewTransaction(tester);
    await tester.tap(find.text('No category'));
    await settle(tester);
    await tester.tap(find.text('Food'));
    await settle(tester);
    expect(find.text('Food'), findsOneWidget);
    await tester.tap(find.text('Income').first);
    await settle(tester);
    expect(find.text('Food'), findsNothing);
    expect(find.text('No category'), findsOneWidget);
    await finish(tester);
  });

  testWidgets('a new transaction starts with no account and will not save until one is picked', (tester) async {
    final h = await bootApp(tester);
    await seedAccounts(tester, h.db);
    await openNewTransaction(tester);
    expect(find.text('Select account'), findsOneWidget);

    await tester.enterText(field('Amount'), '10');
    await save(tester);
    expect(find.text('Choose an account'), findsOneWidget); // still on the form, nothing saved

    await tester.tap(find.text('Select account'));
    await settle(tester);
    await tester.tap(find.text('Bank'));
    await settle(tester);
    await save(tester);
    expect(find.text('Choose an account'), findsNothing);

    // The account is not carried over to the next new transaction.
    await openNewTransaction(tester);
    expect(find.text('Select account'), findsOneWidget);
    await finish(tester);
  });
}
