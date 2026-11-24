import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:wais/core/db/database.dart';
import 'package:wais/core/db/drift_repositories.dart';
import 'package:wais/core/db/repositories.dart';
import 'package:wais/core/db/tables.dart';
import 'package:wais/core/utils/goals.dart';
import 'package:wais/core/utils/streak.dart';

TxRecord tx(DateTime date, {int? rule}) =>
    TxRecord(id: 1, type: TxType.expense, date: date, amount: 100, accountId: 1, recurringRuleId: rule);

DateTime d(int month, int day) => DateTime(2026, month, day);

void main() {
  group('streak', () {
    final today = d(11, 14);

    test('no records means no streak', () {
      final s = computeStreak(transactions: const [], restDays: {}, today: today);
      expect(s.current, 0);
      expect(s.todayDone, isFalse);
    });

    test('counts consecutive days ending today', () {
      final s = computeStreak(transactions: [tx(d(11, 14)), tx(d(11, 13)), tx(d(11, 12)), tx(d(11, 10))], restDays: {}, today: today);
      expect(s.current, 3);
      expect(s.todayDone, isTrue);
      expect(s.longest, 3);
    });

    test('stays alive from yesterday while today is still open', () {
      final s = computeStreak(transactions: [tx(d(11, 13)), tx(d(11, 12))], restDays: {}, today: today);
      expect(s.current, 2);
      expect(s.todayDone, isFalse);
    });

    test('is broken when yesterday is missed, but the longest run is remembered', () {
      final s = computeStreak(transactions: [tx(d(11, 12)), tx(d(11, 5)), tx(d(11, 4)), tx(d(11, 3)), tx(d(11, 2))], restDays: {}, today: today);
      expect(s.current, 0);
      expect(s.longest, 4);
    });

    test('a rest day keeps the streak going', () {
      final s = computeStreak(transactions: [tx(d(11, 13)), tx(d(11, 11))], restDays: {d(11, 12), d(11, 14)}, today: today);
      expect(s.current, 4);
      expect(s.todayDone, isTrue);
    });

    test('repeat rules that ran by themselves, and future dates, do not count', () {
      final s = computeStreak(transactions: [tx(d(11, 14), rule: 3), tx(d(11, 13), rule: 3), tx(d(11, 20))], restDays: {d(11, 25)}, today: today);
      expect(s.current, 0);
      expect(s.longest, 0);
    });

    test('several entries on one day count once', () {
      final s = computeStreak(transactions: [tx(d(11, 14)), tx(DateTime(2026, 11, 14, 18)), tx(d(11, 13))], restDays: {}, today: today);
      expect(s.current, 2);
    });

    test('rest days round-trip through settings, ignore junk and keep only the latest 400', () {
      expect(parseRestDays(' 2026-11-12,junk,2026-11-14,'), {d(11, 12), d(11, 14)});
      expect(parseRestDays(null), isEmpty);
      final many = {for (var i = 0; i < 450; i++) DateTime(2025, 1, 1 + i)};
      final back = parseRestDays(encodeRestDays(many));
      expect(back.length, 400);
      expect(back.contains(DateTime(2025, 1, 1)), isFalse);
      expect(back.contains(DateTime(2025, 1, 1 + 449)), isTrue);
    });
  });

  group('goal progress', () {
    GoalInfo goal({int target = 100000, DateTime? due}) =>
        GoalInfo(id: 1, name: 'Trip', target: target, iconIndex: 0, colorValue: 0, createdAt: d(1, 1), targetDate: due);
    GoalContributionInfo put(int amount, DateTime date, {int goalId = 1}) => GoalContributionInfo(id: 0, goalId: goalId, amount: amount, date: date);

    AccountInfo account(int balance) =>
        AccountInfo(id: 7, groupId: 1, name: 'Savings', openingBalance: 0, balance: balance, hidden: false, includeInTotals: true);
    GoalInfo linkedGoal({int target = 100000}) =>
        GoalInfo(id: 1, name: 'Trip', target: target, iconIndex: 0, colorValue: 0, createdAt: d(1, 1), accountId: 7);

    test('a goal linked to an account follows its balance and ignores money added by hand', () {
      final p = computeGoalProgress(goal: linkedGoal(), contributions: [put(99999, d(1, 5))], accounts: [account(40000)], today: d(1, 8));
      expect(p.saved, 40000);
      expect(p.remaining, 60000);
      expect(p.fraction, closeTo(0.4, 1e-9));
      expect(computeGoalProgress(goal: linkedGoal(), contributions: const [], accounts: [account(100000)], today: d(1, 8)).reached, isTrue);
    });
    test('an overdrawn account counts as nothing saved, and a goal whose account is gone goes back to hand-added money', () {
      expect(computeGoalProgress(goal: linkedGoal(), contributions: const [], accounts: [account(-500)], today: d(1, 8)).saved, 0);
      final p = computeGoalProgress(goal: linkedGoal(), contributions: [put(25000, d(1, 5))], accounts: const [], today: d(1, 8));
      expect(p.saved, 25000);
    });

    test('sums contributions and takes-outs, ignoring other goals', () {
      final p = computeGoalProgress(goal: goal(), contributions: [put(30000, d(1, 5)), put(-5000, d(1, 6)), put(99999, d(1, 7), goalId: 2)], today: d(1, 8));
      expect(p.saved, 25000);
      expect(p.remaining, 75000);
      expect(p.fraction, closeTo(0.25, 1e-9));
      expect(p.reached, isFalse);
    });

    test('reached goals cap at 100% and have nothing left', () {
      final p = computeGoalProgress(goal: goal(), contributions: [put(120000, d(1, 5))], today: d(2, 1));
      expect(p.reached, isTrue);
      expect(p.fraction, 1);
      expect(p.remaining, 0);
      expect(p.estimatedFinish, isNull);
    });

    test('forecasts the finish from the pace so far, only after a week of history', () {
      final early = computeGoalProgress(goal: goal(), contributions: [put(10000, d(1, 1))], today: d(1, 5));
      expect(early.estimatedFinish, isNull);
      // 10,000 over 10 days (1 Jan to 10 Jan inclusive) = 1,000 a day; 90,000 left = 90 days.
      final p = computeGoalProgress(goal: goal(), contributions: [put(10000, d(1, 1))], today: d(1, 10));
      expect(p.estimatedFinish, DateTime(2026, 1, 10 + 90));
      expect(computeGoalProgress(goal: goal(), contributions: const [], today: d(1, 10)).estimatedFinish, isNull);
    });

    test('works out what to put aside each month for the target date', () {
      final p = computeGoalProgress(goal: goal(due: DateTime(2026, 7, 1)), contributions: [put(10000, d(1, 1))], today: d(1, 1));
      expect(p.daysLeft, 181);
      expect(p.neededPerMonth, 15135); // 90,000 over 181 days (~5.95 months), rounded up
    });

    test('a date that has passed has no monthly figure and a negative day count', () {
      final p = computeGoalProgress(goal: goal(due: d(1, 1)), contributions: const [], today: d(1, 5));
      expect(p.daysLeft, -4);
      expect(p.neededPerMonth, isNull);
    });

    test('the last weeks ask for the whole remainder rather than dividing by less than a month', () {
      final p = computeGoalProgress(goal: goal(due: d(1, 11)), contributions: const [], today: d(1, 1));
      expect(p.neededPerMonth, 100000);
    });
  });

  group('goal repository', () {
    late AppDatabase db;
    late DriftGoalRepository repo;
    setUp(() {
      db = AppDatabase(NativeDatabase.memory());
      repo = DriftGoalRepository(db);
    });
    tearDown(() => db.close());

    test('adds, updates and lists goals with their contributions', () async {
      final id = await repo.add(GoalDraft(name: 'Laptop', target: 5000000, targetDate: DateTime(2026, 12, 31, 15)));
      await repo.contribute(id, amount: 100000, date: DateTime(2026, 3, 5, 22), note: '  first  ');
      await repo.contribute(id, amount: -2500, date: DateTime(2026, 3, 6), note: '  ');
      await repo.update(id, GoalDraft(name: 'Laptop 2', target: 6000000, iconIndex: 5));
      final goals = await repo.watchAll().first;
      expect(goals.single.name, 'Laptop 2');
      expect(goals.single.target, 6000000);
      expect(goals.single.targetDate, isNull);
      expect(goals.single.iconIndex, 5);
      final cs = await repo.watchContributions().first; // newest first
      expect(cs.map((c) => c.amount), [-2500, 100000]);
      expect(cs.last.date, DateTime(2026, 3, 5)); // date only
      expect(cs.last.note, 'first');
      expect(cs.first.note, isNull);
    });

    test('deleting a goal removes its contributions and nobody else\'s', () async {
      final a = await repo.add(GoalDraft(name: 'A', target: 100));
      final b = await repo.add(GoalDraft(name: 'B', target: 100));
      await repo.contribute(a, amount: 10, date: DateTime(2026, 1, 1));
      await repo.contribute(b, amount: 20, date: DateTime(2026, 1, 1));
      await repo.delete(a);
      expect((await repo.watchAll().first).map((g) => g.name), ['B']);
      expect((await repo.watchContributions().first).map((c) => c.amount), [20]);
    });

    test('a single contribution can be removed', () async {
      final a = await repo.add(GoalDraft(name: 'A', target: 100));
      final c = await repo.contribute(a, amount: 10, date: DateTime(2026, 1, 1));
      await repo.deleteContribution(c);
      expect(await repo.watchContributions().first, isEmpty);
    });
  });
}
