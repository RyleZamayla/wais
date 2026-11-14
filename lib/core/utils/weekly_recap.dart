import '../db/repositories.dart';
import '../db/tables.dart';
import 'budget.dart';
import 'period.dart';
import 'tx_aggregates.dart';

/// A short look back at the last full week of spending.
class WeeklyRecap {
  const WeeklyRecap({
    required this.weekStart, required this.weekEnd, required this.spent, required this.previousSpent,
    this.topCategoryId, this.topCategorySpent = 0, this.budget,
  });

  /// First and last day of the week looked at (inclusive).
  final DateTime weekStart, weekEnd;
  final int spent, previousSpent;

  /// The category (a subcategory counts towards its parent) with the most spending, if any entry has one.
  final int? topCategoryId;
  final int topCategorySpent;

  /// How this month is going against its budget, or null when no budget is set.
  final BudgetProgress? budget;

  /// Change on the week before, in whole percent, or null when that week had no spending.
  /// Changes under 3% are reported as 0.
  int? get changePercent {
    if (previousSpent <= 0) return null;
    final pct = ((spent - previousSpent) * 100 / previousSpent).round();
    return pct.abs() < 3 ? 0 : pct;
  }
}

/// The recap of the last full week (the one before the week [today] is in), or null when nothing
/// was spent that week. Transfers and income are left out; spending in every account counts.
WeeklyRecap? computeWeeklyRecap({
  required Iterable<TxRecord> transactions,
  required Iterable<CategoryInfo> categories,
  required Iterable<BudgetInfo> budgets,
  required DateTime today,
  int firstWeekday = DateTime.sunday,
  int monthStartDay = 1,
}) {
  final thisWeek = startOfWeek(today, firstWeekday: firstWeekday);
  final start = DateTime(thisWeek.year, thisWeek.month, thisWeek.day - 7);
  final end = DateTime(start.year, start.month, start.day + 6);
  final before = DateTime(start.year, start.month, start.day - 7);

  final week = <TxRecord>[];
  var previous = 0;
  for (final t in transactions) {
    if (t.type != TxType.expense) continue;
    final d = dateOnly(t.date);
    if (!d.isBefore(start) && !d.isAfter(end)) {
      week.add(t);
    } else if (!d.isBefore(before) && d.isBefore(start)) {
      previous += t.amount;
    }
  }
  final spent = week.fold<int>(0, (s, t) => s + t.amount);
  if (spent <= 0) return null;

  final parentOf = {for (final c in categories) c.id: c.parentId ?? c.id};
  final byCategory = <int, int>{};
  for (final t in week) {
    final c = t.categoryId;
    if (c == null) continue;
    final top = parentOf[c] ?? c;
    byCategory[top] = (byCategory[top] ?? 0) + t.amount;
  }
  int? topId;
  var topSpent = 0;
  for (final e in byCategory.entries) {
    if (e.value > topSpent || (e.value == topSpent && topId != null && e.key < topId)) {
      topId = e.key;
      topSpent = e.value;
    }
  }

  // The month budget is judged on the same figures as the Overview tab: every expense in the month.
  BudgetProgress? progress;
  final total = totalBudget(budgets);
  if (total > 0) {
    final m = monthOf(today, startDay: monthStartDay);
    final range = monthRange(m.year, m.month, startDay: monthStartDay);
    final monthSpent = totalsOf(transactions.where((t) => range.contains(dateOnly(t.date)))).expense;
    progress = computeBudget(budget: total, spent: monthSpent, range: range, today: today);
  }

  return WeeklyRecap(
    weekStart: start, weekEnd: end, spent: spent, previousSpent: previous,
    topCategoryId: topId, topCategorySpent: topSpent, budget: progress,
  );
}
