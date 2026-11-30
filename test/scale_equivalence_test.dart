// The fast, single-pass versions of the app's history calculations must give exactly the answers
// the plain, obviously-correct versions give, on messy data (times of day, month ends, custom month
// start days, transfers with fees, future dates).
import 'dart:math';

import 'package:flutter_test/flutter_test.dart';
import 'package:wais/core/db/repositories.dart';
import 'package:wais/core/db/tables.dart';
import 'package:wais/core/utils/milestones.dart';
import 'package:wais/core/utils/period.dart';
import 'package:wais/core/utils/streak.dart';
import 'package:wais/core/utils/tx_aggregates.dart';
import 'package:wais/core/utils/widget_snapshot.dart';


List<TxRecord> randomHistory(Random r, int n, DateTime today) {
  final list = <TxRecord>[];
  for (var i = 0; i < n; i++) {
    final d = today.subtract(Duration(days: r.nextInt(900) - 20, hours: r.nextInt(24), minutes: r.nextInt(60)));
    final k = r.nextInt(10);
    final type = k == 0 ? TxType.income : (k == 1 ? TxType.transfer : TxType.expense);
    list.add(TxRecord(
      id: i + 1,
      type: type,
      date: d,
      amount: 100 + r.nextInt(90000),
      accountId: 1 + r.nextInt(3),
      toAccountId: type == TxType.transfer ? 1 + r.nextInt(3) : null,
      feeMinor: type == TxType.transfer ? r.nextInt(500) : 0,
      recurringRuleId: r.nextInt(8) == 0 ? 1 : null,
      categoryId: 1 + r.nextInt(5),
    ));
  }
  list.sort((a, b) {
    final c = a.date.compareTo(b.date);
    return c != 0 ? c : a.id.compareTo(b.id);
  });
  return list;
}

void main() {
  final today = DateTime(2026, 11, 29, 14, 30);
  final history = randomHistory(Random(3), 4000, today);

  test('txsInRange is the same as filtering every transaction', () {
    for (final startDay in [1, 15, 25, 31]) {
      for (var back = -2; back < 30; back++) {
        final m = DateTime(today.year, today.month - back, 1);
        final range = monthRange(m.year, m.month, startDay: startDay);
        final plain = history.where((t) => range.contains(dateOnly(t.date))).toList();
        expect(txsInRange(history, range).map((t) => t.id), plain.map((t) => t.id), reason: 'startDay $startDay, $back months back');
      }
    }
    expect(txsInRange(const [], DateRange(today, today)), isEmpty);
  });

  test('yearMonths puts every transaction in the same month the slow way does', () {
    for (final startDay in [1, 2, 25, 28, 29, 30, 31]) {
      for (final year in [2024, 2025, 2026]) {
        final rows = yearMonths(year, history, startDay: startDay);
        for (final row in rows) {
          final plain = history.where((t) => row.range.contains(dateOnly(t.date))).toList();
          expect(row.txs.map((t) => t.id), plain.map((t) => t.id), reason: '$year/${row.month} startDay $startDay');
          expect((row.totals.income, row.totals.expense), (totalsOf(plain).income, totalsOf(plain).expense));
        }
      }
    }
  });

  test('counted days, streaks and milestones match the plain calculation', () {
    final rest = {dateOnly(today), DateTime(2026, 11, 20), DateTime(2027, 1, 5)};
    final counted = countedDays(transactions: history, restDays: rest, today: today);
    final end = dateOnly(today);
    final plain = {
      for (final t in history)
        if (t.recurringRuleId == null && !dateOnly(t.date).isAfter(end)) dateOnly(t.date),
      for (final d in rest)
        if (!d.isAfter(end)) dateOnly(d),
    };
    expect(counted, plain);
    final s = computeStreak(transactions: history, restDays: rest, today: today);
    expect(s.longest, greaterThan(0));
    expect(streakOfDays(counted, today).current, s.current);

    // Milestone facts, worked out the long way.
    final manual = history.where((t) => t.recurringRuleId == null && !dateOnly(t.date).isAfter(end)).length;
    final budgets = [const BudgetInfo(id: 1, amount: 1500000)];
    for (final startDay in [1, 25]) {
      final m = computeMilestones(
        transactions: history, restDays: rest, budgets: budgets, goals: const [], contributions: const [], today: today, monthStartDay: startDay);
      expect(m.firstWhere((x) => x.id == MilestoneId.entries1000).current, manual > 1000 ? 1000 : manual);
      expect(m.firstWhere((x) => x.id == MilestoneId.firstIncome).earned, history.any((t) => t.type == TxType.income && t.recurringRuleId == null && !dateOnly(t.date).isAfter(end)));
      // "Within budget": a finished month in the last 24 with some spending, all inside the budget.
      final current = monthOf(end, startDay: startDay);
      var expected = false;
      for (var back = 1; back <= 24; back++) {
        final range = monthRange(current.year, current.month - back, startDay: startDay);
        if (range.end.isAfter(end)) continue;
        final spent = totalsOf(history.where((t) => range.contains(dateOnly(t.date)))).expense;
        if (spent > 0 && spent <= 1500000) expected = true;
      }
      expect(m.firstWhere((x) => x.id == MilestoneId.withinBudget).earned, expected, reason: 'startDay $startDay');
    }
  });

  test('the widget figures match the plain calculation', () {
    final end = dateOnly(today);
    for (final startDay in [1, 25]) {
      final snap = buildWidgetSnapshot(
        transactions: history, restDays: const {}, budgets: const [BudgetInfo(id: 1, amount: 1500000)], goals: const [],
        contributions: const [], accounts: const [], today: today, monthStartDay: startDay);
      final month = monthOf(end, startDay: startDay);
      final range = monthRange(month.year, month.month, startDay: startDay);
      expect(snap.todaySpent, totalsOf(history.where((t) => dateOnly(t.date) == end)).expense);
      expect(snap.todayLogged, history.any((t) => dateOnly(t.date) == end));
      expect(snap.monthSpent, totalsOf(history.where((t) => range.contains(dateOnly(t.date)))).expense);
      expect(snap.last7, [
        for (var back = 6; back >= 0; back--)
          totalsOf(history.where((t) => dateOnly(t.date) == DateTime(end.year, end.month, end.day - back))).expense,
      ]);
    }
  });
}
