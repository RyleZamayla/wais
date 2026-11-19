import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:wais/core/db/drift_repositories.dart';
import 'package:wais/core/db/repositories.dart';
import 'package:wais/core/db/tables.dart';
import 'package:wais/core/utils/setup_steps.dart';

import 'helpers/app_harness.dart';

List<SetupStep> steps({
  bool tourDone = false,
  int accounts = 0,
  int manual = 0,
  bool budget = false,
  bool backup = false,
  bool reminder = false,
  bool passcode = false,
  int goals = 0,
}) => computeSetupSteps(
  tourDone: tourDone,
  accounts: accounts,
  manualTransactions: manual,
  hasBudget: budget,
  backedUp: backup,
  reminderOn: reminder,
  passcodeOn: passcode,
  goals: goals,
);

void main() {
  group('checklist logic', () {
    test('every step ticks from what the app can see', () {
      expect(steps().where((s) => s.done), isEmpty);
      final all = steps(
        tourDone: true,
        accounts: 1,
        manual: 1,
        budget: true,
        backup: true,
        reminder: true,
        passcode: true,
        goals: 1,
      );
      expect(all.every((s) => s.done), isTrue);
      expect(all.map((s) => s.id), SetupStepId.values);
      final some = steps(accounts: 2, budget: true);
      expect(
        {for (final s in some) s.id: s.done},
        {
          SetupStepId.tour: false,
          SetupStepId.account: true,
          SetupStepId.transaction: false,
          SetupStepId.budget: true,
          SetupStepId.backup: false,
          SetupStepId.reminder: false,
          SetupStepId.passcode: false,
          SetupStepId.goal: false,
        },
      );
    });

    test('the card is for people still getting started', () {
      final fresh = steps();
      expect(
        setupCardVisible(steps: fresh, hidden: false, totalTransactions: 0),
        isTrue,
      );
      expect(
        setupCardVisible(steps: fresh, hidden: true, totalTransactions: 0),
        isFalse,
      ); // closed by the user
      expect(
        setupCardVisible(
          steps: fresh,
          hidden: false,
          totalTransactions: kEstablishedTransactions - 1,
        ),
        isTrue,
      );
      expect(
        setupCardVisible(
          steps: fresh,
          hidden: false,
          totalTransactions: kEstablishedTransactions,
        ),
        isFalse,
      ); // already at home in the app
      final finished = steps(
        tourDone: true,
        accounts: 1,
        manual: 1,
        budget: true,
        backup: true,
        reminder: true,
        passcode: true,
        goals: 1,
      );
      expect(
        setupCardVisible(steps: finished, hidden: false, totalTransactions: 3),
        isFalse,
      );
    });
  });

  testWidgets(
    'a new user sees the checklist card, it follows progress, and Hide closes it',
    (tester) async {
      final h = await bootApp(tester);
      expect(find.text('Getting started · 0 of 8 done'), findsOneWidget);
      expect(find.text('Next: Take the app tour'), findsOneWidget);

      await seedAccounts(tester, h.db);
      await settle(tester);
      expect(find.text('Getting started · 1 of 8 done'), findsOneWidget);

      await tester.tap(find.byTooltip('Hide'));
      await settle(tester);
      expect(find.textContaining('Getting started'), findsNothing);

      // The full checklist is still under More, and can bring the card back.
      await tester.tap(find.text('More'));
      await settle(tester);
      expect(find.text('1 of 8 done'), findsOneWidget);
      await tester.tap(find.text('Getting started'));
      await settle(tester);
      expect(find.text('Add an account'), findsOneWidget);
      expect(find.byIcon(Icons.check_circle), findsOneWidget); // the account
      await tester.tap(find.text('Show this checklist on the Journal tab'));
      await settle(tester);
      await tester.tap(find.byTooltip('Back'));
      await settle(tester);
      await tester.tap(
        find.descendant(
          of: find.byType(NavigationBar),
          matching: find.byIcon(Icons.menu_book_outlined),
        ),
      );
      await settle(tester);
      expect(find.text('Getting started · 1 of 8 done'), findsOneWidget);
      await finish(tester);
    },
  );

  testWidgets('the card stays away for someone with plenty of entries', (
    tester,
  ) async {
    final h = await bootApp(tester);
    final ids = await seedAccounts(tester, h.db);
    final txs = DriftTransactionRepository(h.db, h.files);
    for (var i = 0; i < kEstablishedTransactions; i++) {
      await real(
        tester,
        () => txs.add(
          TxDraft(
            type: TxType.expense,
            date: DateTime(2026, 11, 1 + i % 9),
            amount: 100,
            accountId: ids.wallet,
          ),
        ),
      );
    }
    await settle(tester);
    expect(find.textContaining('Getting started'), findsNothing);
    await finish(tester);
  });

  testWidgets('exporting a backup ticks "Make a backup"', (tester) async {
    final h = await bootApp(tester);
    await seedAccounts(tester, h.db);
    await tester.tap(find.text('More'));
    await settle(tester);
    await tester.tap(find.text('Backup'));
    await settle(tester);
    await tester.tap(find.text('Export backup'));
    await settleUntil(tester, () => h.sharer.shared.isNotEmpty);
    await settle(tester);
    expect(
      await real(
        tester,
        () => DriftSettingsRepository(h.db).get('last_backup'),
      ),
      isNotNull,
    );
    await finish(tester);
  });

  testWidgets('the "Take the app tour" row starts the tour', (tester) async {
    await bootApp(tester);
    await tester.tap(find.text('More'));
    await settle(tester);
    await tester.tap(find.text('Getting started'));
    await settle(tester);
    await tester.tap(find.text('Take the app tour'));
    await settleUntil(
      tester,
      () => find.text('Welcome to WAIS').evaluate().isNotEmpty,
    );
    expect(find.text('1 of 29'), findsOneWidget);
    await tester.tap(find.text('Skip tour'));
    await settle(tester);
    await finish(tester);
  });
}
