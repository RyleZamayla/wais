import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:wais/core/db/drift_repositories.dart';
import 'package:wais/core/db/repositories.dart';
import 'package:wais/core/db/tables.dart';
import 'package:wais/core/utils/milestones.dart';

import 'helpers/app_harness.dart';

TxRecord tx(DateTime date, {int amount = 100, int? rule}) => TxRecord(
  id: 1,
  type: TxType.expense,
  date: date,
  amount: amount,
  accountId: 1,
  recurringRuleId: rule,
);

final today = DateTime(2026, 11, 10);

Map<MilestoneId, Milestone> run(
  List<TxRecord> txs, {
  Set<DateTime> rest = const {},
  List<BudgetInfo> budgets = const [],
  List<GoalInfo> goals = const [],
  List<GoalContributionInfo> contributions = const [],
}) => {
  for (final m in computeMilestones(
    transactions: txs,
    restDays: rest,
    budgets: budgets,
    goals: goals,
    contributions: contributions,
    today: today,
  ))
    m.id: m,
};

List<TxRecord> daily(DateTime from, int days) => [
  for (var i = 0; i < days; i++)
    tx(DateTime(from.year, from.month, from.day + i)),
];

void main() {
  group('milestones logic', () {
    test('a new user has earned nothing', () {
      final m = run(const []);
      expect(m.values.where((x) => x.earned), isEmpty);
      expect(m[MilestoneId.entries100]!.current, 0);
      expect(m[MilestoneId.entries100]!.target, 100);
    });

    test(
      'entries count by hand-made transactions only, and cap their progress at the target',
      () {
        final m = run([
          tx(DateTime(2026, 11, 1)),
          tx(DateTime(2026, 11, 2), rule: 4),
          tx(DateTime(2026, 11, 20)),
        ]);
        expect(
          m[MilestoneId.firstEntry]!.earned,
          isTrue,
        ); // the future one and the repeat do not count, one entry does
        expect(m[MilestoneId.entries100]!.current, 1);
        final many = run([
          for (var i = 0; i < 120; i++) tx(DateTime(2026, 10, 1)),
        ]);
        expect(many[MilestoneId.entries100]!.earned, isTrue);
        expect(many[MilestoneId.entries500]!.earned, isFalse);
        expect(many[MilestoneId.entries100]!.current, 100);
      },
    );

    test(
      'streak milestones use the longest run ever, not just the current one',
      () {
        final m = run(
          daily(DateTime(2026, 9, 1), 31),
        ); // a 31-day run that ended long ago
        expect(m[MilestoneId.streak7]!.earned, isTrue);
        expect(m[MilestoneId.streak30]!.earned, isTrue);
        expect(m[MilestoneId.streak100]!.earned, isFalse);
        expect(m[MilestoneId.streak100]!.current, 31);
      },
    );

    test(
      'a full month needs every day of a month that is over; quiet days count',
      () {
        final october = daily(DateTime(2026, 10, 1), 31);
        expect(run(october)[MilestoneId.fullMonth]!.earned, isTrue);
        expect(
          run(
            october.where((t) => t.date.day != 17).toList(),
          )[MilestoneId.fullMonth]!.earned,
          isFalse,
        );
        expect(
          run(
            october.where((t) => t.date.day != 17).toList(),
            rest: {DateTime(2026, 10, 17)},
          )[MilestoneId.fullMonth]!.earned,
          isTrue,
        );
        // The month in progress never counts, even when every day so far is covered.
        expect(
          run(daily(DateTime(2026, 11, 1), 10))[MilestoneId.fullMonth]!.earned,
          isFalse,
        );
      },
    );

    test('income, transfer, budget and goal milestones come from what exists', () {
      expect(run(const []).values.where((x) => x.earned), isEmpty);
      TxRecord of(TxType t, {int? rule}) => TxRecord(id: 1, type: t, date: DateTime(2026, 11, 1), amount: 100, accountId: 1, recurringRuleId: rule);
      var m = run([of(TxType.income), of(TxType.transfer)]);
      expect(m[MilestoneId.firstIncome]!.earned, isTrue);
      expect(m[MilestoneId.firstTransfer]!.earned, isTrue);
      m = run([of(TxType.income, rule: 3)]);
      expect(m[MilestoneId.firstIncome]!.earned, isFalse);
      m = run(const [], budgets: const [BudgetInfo(id: 1, amount: 50000)]);
      expect(m[MilestoneId.budgetSet]!.earned, isTrue);
      expect(m[MilestoneId.goalSet]!.earned, isFalse);
      expect(run(const []).length, 15);
    });

    test('the long counts reach 1,000 entries and a 365-day streak', () {
      final m = run(daily(DateTime(2026, 1, 1), 300));
      expect(m[MilestoneId.entries1000]!.earned, isFalse);
      expect(m[MilestoneId.entries1000]!.current, 300);
      expect(m[MilestoneId.streak365]!.target, 365);
    });

    test(
      'within budget needs a finished month with spending, all inside the budget',
      () {
        const budget = [BudgetInfo(id: 1, amount: 50000)];
        expect(
          run([
            tx(DateTime(2026, 10, 5), amount: 40000),
          ], budgets: budget)[MilestoneId.withinBudget]!.earned,
          isTrue,
        );
        expect(
          run([
            tx(DateTime(2026, 10, 5), amount: 60000),
          ], budgets: budget)[MilestoneId.withinBudget]!.earned,
          isFalse,
        );
        expect(
          run([
            tx(DateTime(2026, 10, 5), amount: 60000),
            tx(DateTime(2026, 9, 5), amount: 100),
          ], budgets: budget)[MilestoneId.withinBudget]!.earned,
          isTrue,
        ); // September was fine
        expect(
          run([
            tx(DateTime(2026, 10, 5), amount: 40000),
          ])[MilestoneId.withinBudget]!.earned,
          isFalse,
        ); // no budget set
        expect(
          run([
            tx(DateTime(2026, 11, 5), amount: 100),
          ], budgets: budget)[MilestoneId.withinBudget]!.earned,
          isFalse,
        ); // this month is not over
      },
    );

    test('a goal that has reached its target earns Goal reached', () {
      final goal = GoalInfo(
        id: 1,
        name: 'Bike',
        target: 1000,
        iconIndex: 0,
        colorValue: 0,
        createdAt: DateTime(2026, 1, 1),
      );
      GoalContributionInfo put(int amount) => GoalContributionInfo(
        id: 1,
        goalId: 1,
        amount: amount,
        date: DateTime(2026, 2, 1),
      );
      expect(
        run(
          const [],
          goals: [goal],
          contributions: [put(999)],
        )[MilestoneId.goalReached]!.earned,
        isFalse,
      );
      expect(
        run(
          const [],
          goals: [goal],
          contributions: [put(1000)],
        )[MilestoneId.goalReached]!.earned,
        isTrue,
      );
    });

    test('seen ids are read from settings, ignoring blanks', () {
      expect(parseSeenMilestones(' firstEntry, ,streak7,'), {
        'firstEntry',
        'streak7',
      });
      expect(parseSeenMilestones(null), isEmpty);
    });
  });

  testWidgets(
    'More shows what is new, the screen lists earned and locked milestones, and viewing clears the badge',
    (tester) async {
      final h = await bootApp(tester);
      final ids = await seedAccounts(tester, h.db);
      final txs = DriftTransactionRepository(h.db, h.files);
      await real(
        tester,
        () => txs.add(
          TxDraft(
            type: TxType.expense,
            date: DateTime(2026, 11, 9),
            amount: 5000,
            accountId: ids.wallet,
          ),
        ),
      );
      await tester.tap(find.text('More'));
      await settle(tester);
      await tester.scrollUntilVisible(
        find.text('Milestones'),
        200,
        scrollable: find.byType(Scrollable).first,
      );
      expect(find.text('1 new'), findsOneWidget);

      await tester.tap(find.text('Milestones'));
      await settle(tester);
      expect(find.text('1 of 15 earned'), findsOneWidget);
      expect(find.text('First entry'), findsOneWidget);
      expect(find.text('New'), findsOneWidget);
      // Towards 100 entries and towards a 100-day streak.
      expect(find.text('1 / 100'), findsNWidgets(2));
      expect(find.text('A week in a row'), findsOneWidget);

      await tester.tap(find.byTooltip('Back'));
      await settle(tester);
      expect(find.text('1 new'), findsNothing);
      expect(find.text('1 of 15 earned'), findsOneWidget);
      await finish(tester);
    },
  );
}
