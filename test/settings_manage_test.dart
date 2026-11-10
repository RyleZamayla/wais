import 'package:cashcompass/core/db/database.dart';
import 'package:cashcompass/core/db/drift_repositories.dart';
import 'package:cashcompass/core/db/providers.dart';
import 'package:cashcompass/core/db/repositories.dart';
import 'package:cashcompass/core/db/tables.dart';
import 'package:cashcompass/core/utils/recurrence.dart';
import 'package:cashcompass/core/widgets/app_lifecycle_hooks.dart';
import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import 'helpers/app_harness.dart';

Future<void> openMore(WidgetTester tester, String entry) async {
  await tester.tap(find.text('More'));
  await settle(tester);
  await tester.tap(find.text(entry));
  await settle(tester);
}

class CountingRecurringRepo implements RecurringRepository {
  final List<DateTime> calls = [];
  bool fail = false;
  @override
  Future<int> generateDue(DateTime today) async {
    calls.add(today);
    if (fail) throw StateError('boom');
    return 0;
  }

  @override
  Stream<List<RecurringInfo>> watchAll() => const Stream.empty();
  @override
  Future<void> setPaused(int id, bool paused) async {}
  @override
  Future<void> delete(int id) async {}
}

void main() {
  group('Repeat Setting', () {
    testWidgets('lists repeats and installment plans, and says so when there are none', (tester) async {
      final h = await bootApp(tester);
      final ids = await seedAccounts(tester, h.db);
      await openMore(tester, 'Repeat Setting');
      expect(find.textContaining('No repeating transactions yet'), findsOneWidget);
      await tester.tap(find.byTooltip('Back'));
      await settle(tester);

      final repo = DriftTransactionRepository(h.db, h.files);
      await real(tester, () => repo.add(TxDraft(
          type: TxType.expense, date: DateTime(2026, 1, 15), amount: 120000, accountId: ids.bank, note: 'Rent',
          recurrence: const RecurrenceDraft(frequency: Frequency.monthly))));
      await real(tester, () => repo.add(TxDraft(
          type: TxType.expense, date: DateTime(2026, 1, 20), amount: 50000, accountId: ids.wallet, note: 'Phone plan',
          recurrence: const RecurrenceDraft(frequency: Frequency.monthly, installments: 12))));
      await settle(tester);
      await tester.tap(find.text('Repeat Setting'));
      await settle(tester);
      expect(find.text('Rent'), findsOneWidget);
      expect(find.textContaining('₱1,200.00 · Monthly'), findsOneWidget);
      expect(find.textContaining('Next: Feb 15, 2026'), findsOneWidget);
      expect(find.text('Phone plan'), findsOneWidget);
      expect(find.textContaining('1 of 12 payments'), findsOneWidget);
      await finish(tester);
    });

    testWidgets('pausing, resuming and deleting', (tester) async {
      final h = await bootApp(tester);
      final ids = await seedAccounts(tester, h.db);
      final repo = DriftTransactionRepository(h.db, h.files);
      await real(tester, () => repo.add(TxDraft(
          type: TxType.expense, date: DateTime(2026, 1, 15), amount: 100, accountId: ids.bank, note: 'Rent',
          recurrence: const RecurrenceDraft(frequency: Frequency.monthly))));
      await settle(tester);
      await openMore(tester, 'Repeat Setting');
      final rules = DriftRecurringRepository(h.db);

      await tester.tap(find.byType(Switch));
      await settle(tester);
      expect((await real(tester, () => rules.watchAll().first)).single.paused, isTrue);
      expect(find.textContaining('Paused'), findsOneWidget);
      await tester.tap(find.byType(Switch));
      await settle(tester);
      expect((await real(tester, () => rules.watchAll().first)).single.paused, isFalse);

      await tester.tap(find.byTooltip('Delete'));
      await settle(tester);
      expect(find.text('Delete this repeat?'), findsOneWidget);
      await tester.tap(find.descendant(of: find.byType(AlertDialog), matching: find.text('Cancel')));
      await settle(tester);
      expect((await real(tester, () => rules.watchAll().first)).length, 1);

      await tester.tap(find.byTooltip('Delete'));
      await settle(tester);
      await tester.tap(find.descendant(of: find.byType(AlertDialog), matching: find.text('Delete')));
      await settle(tester);
      expect(await real(tester, () => rules.watchAll().first), isEmpty);
      expect((await real(tester, () => repo.watchAll().first)).length, 1); // the transaction stays
      await finish(tester);
    });

    testWidgets('a completed installment plan cannot be switched on again', (tester) async {
      final h = await bootApp(tester);
      final ids = await seedAccounts(tester, h.db);
      final repo = DriftTransactionRepository(h.db, h.files);
      await real(tester, () => repo.add(TxDraft(
          type: TxType.expense, date: DateTime(2026, 1, 1), amount: 100, accountId: ids.bank,
          recurrence: const RecurrenceDraft(frequency: Frequency.weekly, installments: 2))));
      await real(tester, () => DriftRecurringRepository(h.db).generateDue(DateTime(2026, 2, 1)));
      await settle(tester);
      await openMore(tester, 'Repeat Setting');
      expect(find.textContaining('Completed'), findsOneWidget);
      expect(tester.widget<Switch>(find.byType(Switch)).onChanged, isNull);
      await finish(tester);
    });
  });

  group('Copy-Paste Settings', () {
    testWidgets('everything is copied by default; switching items off leaves them empty in a copy', (tester) async {
      final h = await bootApp(tester);
      final ids = await seedAccounts(tester, h.db);
      final food = await categoryId(tester, h.db, 'Food');
      final tagId = await real(tester, () => DriftTagRepository(h.db).add('Work'));
      final repo = DriftTransactionRepository(h.db, h.files);
      final id = await real(tester, () => repo.add(TxDraft(
          type: TxType.expense, date: DateTime(DateTime.now().year, DateTime.now().month, 1), amount: 5000, accountId: ids.wallet,
          categoryId: food, note: 'Lunch', description: 'With the team', tagIds: [tagId])));
      await settle(tester);

      await openMore(tester, 'Copy-Paste Settings');
      for (final s in tester.widgetList<SwitchListTile>(find.byType(SwitchListTile))) {
        expect(s.value, isTrue);
      }
      await tester.tap(find.widgetWithText(SwitchListTile, 'Note'));
      await tester.tap(find.widgetWithText(SwitchListTile, 'Tags'));
      await tester.tap(find.widgetWithText(SwitchListTile, 'Description'));
      await settle(tester);
      await tester.tap(find.byTooltip('Back'));
      await settle(tester);

      await tester.tap(find.text(dateLabelMd()));
      await settle(tester);
      await tester.tap(find.text('Lunch'));
      await settle(tester);
      await tester.tap(find.byTooltip('Copy'));
      await settle(tester);

      expect(find.text('New transaction'), findsOneWidget);
      expect(tester.widget<TextFormField>(find.widgetWithText(TextFormField, 'Amount')).controller!.text, '50.00'); // still copied
      expect(find.text('Food'), findsOneWidget); // category copied
      expect(tester.widget<TextField>(find.widgetWithText(TextField, 'Note')).controller!.text, '');
      expect(tester.widget<TextField>(find.widgetWithText(TextField, 'Description')).controller!.text, '');
      expect(find.widgetWithText(InputChip, 'Work'), findsNothing);
      expect(id, isNonZero);

      // Editing the original still shows everything.
      await tester.tap(find.byTooltip('Back'));
      await settle(tester);
      await finish(tester);
    });
  });

  group('Tag Settings', () {
    testWidgets('add, rename and delete a tag', (tester) async {
      final h = await bootApp(tester);
      final ids = await seedAccounts(tester, h.db);
      await openMore(tester, 'Tag Settings');
      expect(find.textContaining('No tags yet'), findsOneWidget);

      await tester.tap(find.byTooltip('Add tag'));
      await settle(tester);
      await tester.tap(find.text('Save')); // blank
      await settle(tester);
      expect(find.text('Please enter a name'), findsOneWidget);
      await tester.enterText(find.byType(TextField), 'Travel');
      await tester.tap(find.text('Save'));
      await settle(tester);
      expect(find.text('Travel'), findsOneWidget);

      await tester.tap(find.text('Travel'));
      await settle(tester);
      await tester.enterText(find.byType(TextField), 'Holiday');
      await tester.tap(find.text('Save'));
      await settle(tester);
      expect(find.text('Holiday'), findsOneWidget);
      expect(find.text('Travel'), findsNothing);

      final tagId = (await real(tester, () => DriftTagRepository(h.db).watchAll().first)).single.id;
      await real(tester, () => DriftTransactionRepository(h.db, h.files).add(TxDraft(
          type: TxType.expense, date: DateTime(2026, 1, 1), amount: 1, accountId: ids.wallet, tagIds: [tagId])));
      await tester.tap(find.byTooltip('Delete'));
      await settle(tester);
      expect(find.textContaining('taken off 1 transaction'), findsOneWidget);
      await tester.tap(find.descendant(of: find.byType(AlertDialog), matching: find.text('Delete')));
      await settle(tester);
      expect(find.textContaining('No tags yet'), findsOneWidget);
      await finish(tester);
    });
  });

  group('AppLifecycleHooks', () {
    Future<CountingRecurringRepo> pump(WidgetTester tester, {bool enabled = true, bool fail = false}) async {
      final repo = CountingRecurringRepo()..fail = fail;
      final db = AppDatabase(NativeDatabase.memory());
      addTearDown(db.close);
      await tester.pumpWidget(ProviderScope(
        overrides: [databaseProvider.overrideWithValue(db), recurringRepoProvider.overrideWithValue(repo), backgroundTasksEnabledProvider.overrideWithValue(enabled)],
        child: const MaterialApp(home: AppLifecycleHooks(child: SizedBox())),
      ));
      await tester.pump();
      await tester.pump();
      return repo;
    }

    testWidgets('makes due repeats when the app opens and each time it returns to the foreground', (tester) async {
      final repo = await pump(tester);
      expect(repo.calls.length, 1);
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.paused);
      await tester.pump();
      expect(repo.calls.length, 1); // going to the background does nothing
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
      await tester.pump();
      expect(repo.calls.length, 2);
      final today = DateTime.now();
      expect(repo.calls.first.difference(today).inMinutes.abs(), lessThan(2));
    });

    testWidgets('does nothing when switched off', (tester) async {
      expect((await pump(tester, enabled: false)).calls, isEmpty);
    });

    testWidgets('a failure never breaks the app', (tester) async {
      final failing = await pump(tester, fail: true);
      expect(failing.calls.length, 1);
      expect(tester.takeException(), isNull);
    });
  });
}

String dateLabelMd() => '${DateTime.now().month}/${DateTime.now().day}';
