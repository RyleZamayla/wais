import 'package:flutter/foundation.dart'
    show debugDefaultTargetPlatformOverride;
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:wais/core/db/drift_repositories.dart';
import 'package:wais/core/db/providers.dart';
import 'package:wais/core/db/repositories.dart';
import 'package:wais/core/db/tables.dart';
import 'package:wais/core/services/home_widgets.dart';
import 'package:wais/core/utils/money.dart';
import 'package:wais/core/utils/widget_snapshot.dart';
import 'package:wais/l10n/app_localizations_en.dart';

import 'helpers/app_harness.dart';
import 'helpers/fake_home_widgets.dart';

TxRecord tx(DateTime date, int amount, {TxType type = TxType.expense}) =>
    TxRecord(id: 1, type: type, date: date, amount: amount, accountId: 1);

GoalInfo goal(
  int id, {
  DateTime? due,
  int target = 100000,
  DateTime? created,
  int? accountId,
}) => GoalInfo(
  id: id,
  name: 'Goal $id',
  target: target,
  iconIndex: 0,
  colorValue: 0xFF2EC4B6,
  createdAt: created ?? DateTime(2026, 1, id),
  targetDate: due,
  accountId: accountId,
);

final today = DateTime(2026, 11, 10);

WidgetSnapshot snap(
  List<TxRecord> txs, {
  List<BudgetInfo> budgets = const [],
  List<GoalInfo> goals = const [],
  List<GoalContributionInfo> contributions = const [],
}) => buildWidgetSnapshot(
  transactions: txs,
  restDays: const {},
  budgets: budgets,
  goals: goals,
  contributions: contributions,
  accounts: const [],
  today: today,
);

void main() {
  final l = AppLocalizationsEn();
  final money = MoneyFormatter(AppCurrency.php);

  group('widget figures', () {
    test(
      'today, the month and the last seven days come from the same rules as the app',
      () {
        final s = snap(
          [
            tx(DateTime(2026, 11, 10), 50000), // today
            tx(
              DateTime(2026, 11, 10),
              100000,
              type: TxType.income,
            ), // income is not spending
            tx(DateTime(2026, 11, 9), 30000),
            tx(DateTime(2026, 11, 1), 20000),
            tx(DateTime(2026, 10, 31), 99900), // last month
          ],
          budgets: const [BudgetInfo(id: 1, amount: 500000)],
        );
        expect(s.todaySpent, 50000);
        expect(s.todayLogged, isTrue);
        expect(s.monthSpent, 100000);
        expect(s.budgetLeft, 400000);
        expect(s.budgetFraction, closeTo(0.2, 1e-9));
        expect(s.overBudget, isFalse);
        expect(s.daysLeftInMonth, 21); // 10 Nov to 30 Nov, counting today
        expect(s.last7, [
          0,
          0,
          0,
          0,
          0,
          30000,
          50000,
        ]); // 4 Nov ... 10 Nov, oldest first
      },
    );

    test(
      'over budget fills the ring and is flagged; no budget means no ring',
      () {
        final over = snap(
          [tx(today, 700000)],
          budgets: const [BudgetInfo(id: 1, amount: 500000)],
        );
        expect(over.overBudget, isTrue);
        expect(over.budgetLeft, -200000);
        expect(over.budgetFraction, 1);
        final none = snap([tx(today, 700000)]);
        expect(none.hasBudget, isFalse);
        expect(none.budgetFraction, 0);
      },
    );

    test('a budget month that starts on the 25th is followed', () {
      final s = buildWidgetSnapshot(
        transactions: [
          tx(DateTime(2026, 10, 26), 10000),
          tx(DateTime(2026, 10, 20), 90000),
        ],
        restDays: const {},
        budgets: const [],
        goals: const [],
        contributions: const [],
        accounts: const [],
        today: DateTime(2026, 11, 10),
        monthStartDay: 25,
      );
      expect(s.monthSpent, 10000); // 25 Oct to 24 Nov
      expect(s.monthStart, DateTime(2026, 10, 25));
      expect(s.daysLeftInMonth, 15); // to 25 Nov
    });

    test(
      'the featured goal is the unfinished one due soonest, else the newest',
      () {
        final soon = goal(1, due: DateTime(2026, 12, 1));
        final later = goal(2, due: DateTime(2027, 6, 1));
        final undated = goal(3);
        expect(
          featuredGoal([later, undated, soon], const [], const [], today)?.id,
          1,
        );
        expect(
          featuredGoal([undated, later], const [], const [], today)?.id,
          2,
        ); // dated before undated
        final done = GoalContributionInfo(
          id: 1,
          goalId: 1,
          amount: 100000,
          date: today,
        );
        expect(
          featuredGoal([soon, later], [done], const [], today)?.id,
          2,
        ); // 1 is reached
        final doneBoth = [
          done,
          GoalContributionInfo(id: 2, goalId: 2, amount: 100000, date: today),
        ];
        expect(
          featuredGoal([soon, later], doneBoth, const [], today)?.id,
          2,
        ); // all reached: newest
        expect(featuredGoal(const [], const [], const [], today), isNull);
      },
    );
  });

  group('widget payload', () {
    test(
      'amounts are formatted for the main currency and labels come from the app\'s language',
      () {
        final s = snap(
          [tx(today, 48500)],
          budgets: const [BudgetInfo(id: 1, amount: 7500000)],
          goals: [goal(1)],
        );
        final p = widgetPayload(s, l, money, hidden: false);
        expect(p['todaySpent'], '₱485');
        expect(p['todayNote'], 'Logged today');
        expect(p['budgetBig'], '₱74,515');
        expect(p['budgetSub'], 'left of ₱75,000');
        expect(p['budgetDays'], '21 days left');
        expect(p['streakText'], '1-day streak');
        expect(p['day'], '2026-11-10');
        expect(p['monthStart'], '2026-11-01');
        expect(p['monthEnd'], '2026-12-01');
        expect(p['goalName'], 'Goal 1');
        expect(p['goalBig'], '0%');
        expect(p['goalSub'], '₱0 of ₱1,000');
        expect((p['week'] as List).length, 7);
      },
    );

    test('hidden swaps every amount for dots but keeps counts and shapes', () {
      final s = snap(
        [tx(today, 48500)],
        budgets: const [BudgetInfo(id: 1, amount: 7500000)],
        goals: [goal(1)],
      );
      final p = widgetPayload(s, l, money, hidden: true);
      expect(p['hidden'], isTrue);
      expect(p['todaySpent'], '••••');
      expect(p['budgetBig'], '••••');
      expect(p['budgetSub'], 'left of ••••');
      expect(p['goalSub'], '•••• of ••••');
      expect(p['streakText'], '1-day streak');
      expect(p['budgetFraction'], isNot(0));
      // Nothing in the payload may show a figure.
      expect(
        p.entries.where(
          (e) =>
              e.value is String &&
              RegExp(r'[0-9]{3}').hasMatch(e.value as String) &&
              !{'day', 'monthStart', 'monthEnd'}.contains(e.key),
        ),
        isEmpty,
      );
    });

    test('with no budget and no goal the widgets say what to do', () {
      final p = widgetPayload(snap(const []), l, money, hidden: false);
      expect(p['hasBudget'], isFalse);
      expect(p['budgetBig'], 'Set a monthly budget');
      expect(p['hasGoal'], isFalse);
      expect(p['goalName'], 'Add a savings goal');
      expect(p['todayNote'], 'Nothing logged yet');
      expect(p['streakText'], 'Start a streak');
    });

    test('over budget is stated, not shown as a negative', () {
      final p = widgetPayload(
        snap(
          [tx(today, 700000)],
          budgets: const [BudgetInfo(id: 1, amount: 500000)],
        ),
        l,
        money,
        hidden: false,
      );
      expect(p['budgetOver'], isTrue);
      expect(p['budgetBig'], '₱2,000');
      expect(p['budgetSub'], 'over budget');
    });

    test('a reached goal says so', () {
      final g = goal(1, target: 100000);
      final p = widgetPayload(
        snap(
          const [],
          goals: [g],
          contributions: [
            GoalContributionInfo(id: 1, goalId: 1, amount: 100000, date: today),
          ],
        ),
        l,
        money,
        hidden: false,
      );
      expect(p['goalBig'], 'Goal reached');
      expect(p['goalReached'], isTrue);
    });
  });

  group('in the app', () {
    testWidgets(
      'the app hands the widgets fresh figures when something changes, and hides amounts on request',
      (tester) async {
        final bridge = FakeHomeWidgetBridge();
        final h = await bootApp(
          tester,
          overrides: [homeWidgetBridgeProvider.overrideWithValue(bridge)],
        );
        final ids = await seedAccounts(tester, h.db);
        await settle(tester);
        expect(bridge.updates, isNotEmpty);
        expect(bridge.latest['todaySpent'], '₱0');

        await real(
          tester,
          () => DriftTransactionRepository(h.db, h.files).add(
            TxDraft(
              type: TxType.expense,
              date: DateTime(2026, 11, 10),
              amount: 12345,
              accountId: ids.wallet,
            ),
          ),
        );
        await settle(tester);
        expect(bridge.latest['todaySpent'], '₱123');
        expect(bridge.latest['hidden'], isFalse);

        await real(
          tester,
          () => DriftSettingsRepository(
            h.db,
          ).set(SettingKeys.widgetHideAmounts, '1'),
        );
        await settle(tester);
        expect(bridge.latest['todaySpent'], '••••');
        expect(bridge.latest['hidden'], isTrue);
        await finish(tester);
      },
    );

    testWidgets(
      'the passcode hides amounts on widgets whatever the switch says',
      (tester) async {
        final bridge = FakeHomeWidgetBridge();
        final h = await bootApp(
          tester,
          overrides: [homeWidgetBridgeProvider.overrideWithValue(bridge)],
        );
        await settle(tester);
        expect(bridge.latest['hidden'], isFalse);
        await real(
          tester,
          () => DriftSettingsRepository(h.db).set(SettingKeys.lockEnabled, '1'),
        );
        await settle(tester);
        expect(bridge.latest['hidden'], isTrue);
        await finish(tester);
      },
    );

    testWidgets(
      'More > Home screen widgets lists the four widgets, offers to add them, and has the hide switch',
      (tester) async {
        final bridge = FakeHomeWidgetBridge();
        final h = await bootApp(
          tester,
          overrides: [homeWidgetBridgeProvider.overrideWithValue(bridge)],
        );
        await tester.tap(find.text('More'));
        await settle(tester);
        await tester.scrollUntilVisible(
          find.text('Home screen widgets'),
          200,
          scrollable: find.byType(Scrollable).first,
        );
        await tester.tap(find.text('Home screen widgets'));
        await settle(tester);
        for (final name in [
          'Today and streak',
          'Month budget',
          'Savings goal',
          'Quick add',
        ]) {
          expect(find.text(name), findsOneWidget, reason: name);
        }
        expect(find.text('Add to home screen'), findsNWidgets(4));

        await tester.tap(
          find.descendant(
            of: find.byKey(const ValueKey('widget-budget')),
            matching: find.text('Add to home screen'),
          ),
        );
        await settle(tester);
        expect(bridge.pinned, [WidgetKind.budget]);

        await tester.tap(find.byType(Switch));
        await settle(tester);
        expect(
          (await tester.runAsync(
            () => DriftSettingsRepository(
              h.db,
            ).get(SettingKeys.widgetHideAmounts),
          )),
          '1',
        );
        await finish(tester);
      },
    );

    testWidgets(
      'where widgets cannot be added from the app the add buttons are not shown',
      (tester) async {
        final bridge = FakeHomeWidgetBridge()..canPinValue = false;
        await bootApp(
          tester,
          overrides: [homeWidgetBridgeProvider.overrideWithValue(bridge)],
        );
        await tester.tap(find.text('More'));
        await settle(tester);
        await tester.scrollUntilVisible(
          find.text('Home screen widgets'),
          200,
          scrollable: find.byType(Scrollable).first,
        );
        await tester.tap(find.text('Home screen widgets'));
        await settle(tester);
        expect(find.text('Add to home screen'), findsNothing);
        await finish(tester);
      },
    );

    testWidgets(
      'on iPhone the help explains the widget gallery and there are no add buttons',
      (tester) async {
        debugDefaultTargetPlatformOverride = TargetPlatform.iOS;
        final bridge = FakeHomeWidgetBridge()..canPinValue = false;
        await bootApp(
          tester,
          overrides: [homeWidgetBridgeProvider.overrideWithValue(bridge)],
        );
        await tester.tap(find.text('More'));
        await settle(tester);
        await tester.scrollUntilVisible(
          find.text('Home screen widgets'),
          200,
          scrollable: find.byType(Scrollable).first,
        );
        await tester.tap(find.text('Home screen widgets'));
        await settle(tester);
        expect(
          find.textContaining('Touch and hold your home screen'),
          findsOneWidget,
        );
        expect(find.text('Add to home screen'), findsNothing);
        await finish(tester);
        debugDefaultTargetPlatformOverride =
            null; // the test framework insists this is unset before a test ends
      },
    );

    testWidgets(
      'with the passcode on, the hide switch is on and cannot be turned off',
      (tester) async {
        final bridge = FakeHomeWidgetBridge();
        final h = await bootApp(
          tester,
          overrides: [homeWidgetBridgeProvider.overrideWithValue(bridge)],
        );
        await tester.tap(find.text('More'));
        await settle(tester);
        await tester.scrollUntilVisible(
          find.text('Home screen widgets'),
          200,
          scrollable: find.byType(Scrollable).first,
        );
        await tester.tap(find.text('Home screen widgets'));
        await settle(tester);
        await real(
          tester,
          () => DriftSettingsRepository(h.db).set(SettingKeys.lockEnabled, '1'),
        );
        await settle(tester);
        final sw = tester.widget<Switch>(find.byType(Switch));
        expect(sw.value, isTrue);
        expect(sw.onChanged, isNull);
        expect(
          find.text('Amounts stay hidden because the passcode is on.'),
          findsOneWidget,
        );
        await finish(tester);
      },
    );
  });
}
