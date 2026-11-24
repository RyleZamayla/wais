import 'dart:io';

import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:wais/core/backup/backup_service.dart';
import 'package:wais/core/db/database.dart';
import 'package:wais/core/db/drift_repositories.dart';
import 'package:wais/core/db/repositories.dart';
import 'package:wais/core/db/tables.dart';

import 'helpers/app_harness.dart';
import 'helpers/fake_attachment_files.dart';

Future<void> openGoals(WidgetTester tester) async {
  await tester.tap(find.text('More'));
  await settle(tester);
  await tester.scrollUntilVisible(find.text('Savings goals'), 200, scrollable: find.byType(Scrollable).first);
  await tester.tap(find.text('Savings goals'));
  await settle(tester);
}

void main() {
  testWidgets('the Trans tab starts a streak when a quiet day is marked, and Undo takes it back', (tester) async {
    await bootApp(tester);
    expect(find.text('Start a streak'), findsOneWidget);
    await tester.tap(find.byTooltip('Nothing to log today'));
    await settle(tester);
    expect(find.text('1-day streak'), findsOneWidget);
    expect(find.text('Today is logged. Best: 1'), findsOneWidget);
    expect(find.byTooltip('Nothing to log today'), findsNothing);
    await tester.tap(find.text('Undo'));
    await settle(tester);
    expect(find.text('Start a streak'), findsOneWidget);
    expect(find.byTooltip('Nothing to log today'), findsOneWidget);
    await finish(tester);
  });

  testWidgets('logging a transaction counts for today and yesterday keeps the streak alive', (tester) async {
    final h = await bootApp(tester);
    final ids = await seedAccounts(tester, h.db);
    final txs = DriftTransactionRepository(h.db, h.files);
    for (final day in [8, 9]) {
      await real(tester, () => txs.add(TxDraft(type: TxType.expense, date: DateTime(2026, 11, day), amount: 5000, accountId: ids.wallet)));
    }
    await settle(tester);
    expect(find.text('2-day streak'), findsOneWidget);
    expect(find.text('Log something today to keep it going.'), findsOneWidget);
    await real(tester, () => txs.add(TxDraft(type: TxType.expense, date: DateTime(2026, 11, 10), amount: 5000, accountId: ids.wallet)));
    await settle(tester);
    expect(find.text('3-day streak'), findsOneWidget);
    expect(find.text('Today is logged. Best: 3'), findsOneWidget);
    await finish(tester);
  });

  testWidgets('create a goal, add and take out money, and see the progress', (tester) async {
    await bootApp(tester);
    await openGoals(tester);
    expect(find.text('No goals yet. Tap + to start one.'), findsOneWidget);

    await tester.tap(find.byTooltip('New goal'));
    await settle(tester);
    await tester.tap(find.text('Save')); // nothing filled in yet
    await settle(tester);
    expect(find.text('Please name your goal'), findsOneWidget);
    expect(find.text('Enter an amount above zero'), findsOneWidget);
    await tester.enterText(find.widgetWithText(TextFormField, 'Goal name'), 'New phone');
    await tester.enterText(find.widgetWithText(TextFormField, 'Target amount'), '5000');
    await tester.tap(find.text('Save'));
    await settle(tester);

    // The new goal's screen opens.
    expect(find.text('New phone'), findsOneWidget);
    expect(find.text('₱0.00 of ₱5,000.00'), findsOneWidget);
    expect(find.text('Nothing added yet'), findsOneWidget);

    await tester.tap(find.text('Add money'));
    await settle(tester);
    await tester.enterText(find.widgetWithText(TextFormField, 'Amount'), '1250');
    await tester.enterText(find.widgetWithText(TextFormField, 'Note (optional)'), 'Bonus');
    await tester.tap(find.text('Save'));
    await settle(tester);
    expect(find.text('₱1,250.00 of ₱5,000.00'), findsOneWidget);
    expect(find.text('25%'), findsOneWidget);
    expect(find.text('+₱1,250.00'), findsOneWidget);
    expect(find.textContaining('Bonus'), findsOneWidget);
    expect(find.text('₱3,750.00 to go'), findsOneWidget);

    // Taking out more than is saved is refused.
    await tester.tap(find.text('Take out'));
    await settle(tester);
    await tester.enterText(find.widgetWithText(TextFormField, 'Amount'), '2000');
    await tester.tap(find.text('Save'));
    await settle(tester);
    expect(find.text("You can't take out more than is saved"), findsOneWidget);
    await tester.enterText(find.widgetWithText(TextFormField, 'Amount'), '250');
    await tester.tap(find.text('Save'));
    await settle(tester);
    expect(find.text('₱1,000.00 of ₱5,000.00'), findsOneWidget);
    expect(find.text('-₱250.00'), findsOneWidget);

    // Back on the list.
    await tester.tap(find.byTooltip('Back'));
    await settle(tester);
    expect(find.text('New phone'), findsOneWidget);
    expect(find.text('₱1,000.00 of ₱5,000.00'), findsOneWidget);
    await finish(tester);
  });

  testWidgets('a goal linked to an account follows its balance, with nothing to add by hand', (tester) async {
    final h = await bootApp(tester);
    final ids = await seedAccounts(tester, h.db); // Wallet starts with 1,000.00
    await openGoals(tester);
    await tester.tap(find.byTooltip('New goal'));
    await settle(tester);
    await tester.enterText(find.widgetWithText(TextFormField, 'Goal name'), 'Trip fund');
    await tester.enterText(find.widgetWithText(TextFormField, 'Target amount'), '5000');
    await tester.ensureVisible(find.byKey(const Key('goalAccountTile')));
    await tester.tap(find.byKey(const Key('goalAccountTile')));
    await settle(tester);
    await tester.tap(find.text('Wallet').last);
    await settle(tester);
    expect(find.text('Wallet'), findsOneWidget); // now shown on the form
    await tester.tap(find.text('Save'));
    await settle(tester);

    expect(find.text('Follows the balance of Wallet'), findsOneWidget);
    expect(find.text('₱1,000.00 of ₱5,000.00'), findsOneWidget);
    expect(find.text('Add money'), findsNothing);
    expect(find.text('Take out'), findsNothing);
    expect(find.text('History'), findsNothing);

    // Spending from the account moves the goal.
    final repo = DriftTransactionRepository(h.db, h.files);
    await real(tester, () => repo.add(TxDraft(type: TxType.expense, date: DateTime.now(), amount: 30000, accountId: ids.wallet)));
    await settle(tester);
    expect(find.text('₱700.00 of ₱5,000.00'), findsOneWidget);
    await finish(tester);
  });

  testWidgets('a goal that is reached says so, and deleting it asks first', (tester) async {
    final h = await bootApp(tester);
    final repo = DriftGoalRepository(h.db);
    final id = await real(tester, () => repo.add(GoalDraft(name: 'Bike', target: 100000)));
    await real(tester, () => repo.contribute(id, amount: 100000, date: DateTime(2026, 11, 9)));
    await openGoals(tester);
    expect(find.text('Goal reached'), findsOneWidget);
    await tester.tap(find.text('Bike'));
    await settle(tester);
    expect(find.text('Goal reached'), findsOneWidget);
    expect(find.text('100%'), findsOneWidget);
    await tester.tap(find.byTooltip('Delete goal'));
    await settle(tester);
    expect(find.text('“Bike” and its history will be deleted. This can\'t be undone.'), findsOneWidget);
    await tester.tap(find.text('Cancel'));
    await settle(tester);
    expect(find.text('Bike'), findsWidgets);
    await tester.tap(find.byTooltip('Delete goal'));
    await settle(tester);
    await tester.tap(find.descendant(of: find.byType(AlertDialog), matching: find.text('Delete')));
    await settle(tester);
    expect(find.text('No goals yet. Tap + to start one.'), findsOneWidget);
    await finish(tester);
  });

  test('goals and their history survive a backup and restore', () async {
    final db = AppDatabase(NativeDatabase.memory());
    final files = FakeAttachmentFiles();
    final service = BackupService(db: db, files: files);
    final repo = DriftGoalRepository(db);
    final id = await repo.add(GoalDraft(name: 'Trip', target: 800000, targetDate: DateTime(2027, 6, 1)));
    await repo.contribute(id, amount: 150000, date: DateTime(2026, 11, 5), note: 'Start');
    final bytes = await service.createBackup();

    await repo.delete(id);
    await repo.add(GoalDraft(name: 'Other', target: 1));
    await service.restore(bytes);

    final goals = await repo.watchAll().first;
    expect(goals.map((g) => g.name), ['Trip']);
    expect(goals.single.targetDate, DateTime(2027, 6, 1));
    final cs = await repo.watchContributions().first;
    expect(cs.single.amount, 150000);
    expect(cs.single.note, 'Start');
    await db.close();
    final dir = await files.attachmentsDirectory();
    if (await dir.exists()) await dir.delete(recursive: true);
    expect(File(dir.path).existsSync(), isFalse);
  });
}
