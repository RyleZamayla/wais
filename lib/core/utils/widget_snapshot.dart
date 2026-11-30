import '../db/repositories.dart';
import '../db/tables.dart';
import 'budget.dart';
import 'goals.dart';
import 'period.dart';
import 'streak.dart';

/// What the home screen widgets show, worked out from the same data and rules as the app's own
/// screens. Plain numbers only: [widgetPayload] turns them into text.
class WidgetSnapshot {
  const WidgetSnapshot({
    required this.day,
    required this.monthStart,
    required this.todaySpent,
    required this.todayLogged,
    required this.streak,
    required this.streakDone,
    required this.budgetTotal,
    required this.monthSpent,
    required this.daysLeftInMonth,
    required this.last7,
    this.goal,
    this.goalProgress,
  });

  /// The day this was made for (local midnight). Widgets show a dash for "today" once the date moves on.
  final DateTime day;

  /// First day of the budget month this was made for.
  final DateTime monthStart;
  final int todaySpent;
  final bool todayLogged;
  final int streak;
  final bool streakDone;

  /// The overall monthly budget, or 0 when there is none.
  final int budgetTotal;
  final int monthSpent;

  /// Days left in the budget month, counting today.
  final int daysLeftInMonth;

  /// Spending on each of the last seven days, oldest first, ending with today.
  final List<int> last7;
  final GoalInfo? goal;
  final GoalProgress? goalProgress;

  bool get hasBudget => budgetTotal > 0;
  int get budgetLeft => budgetTotal - monthSpent;
  bool get overBudget => hasBudget && monthSpent > budgetTotal;

  /// Spent / budget, 0 to 1 (never above 1: the ring is full when over).
  double get budgetFraction =>
      hasBudget ? (monthSpent / budgetTotal).clamp(0.0, 1.0) : 0;
}

/// The goal worth putting on the home screen: of the goals not yet reached, the one due soonest
/// (goals with no date come last, oldest first); if all are reached, the newest one. Null with no goals.
GoalInfo? featuredGoal(
  Iterable<GoalInfo> goals,
  Iterable<GoalContributionInfo> contributions,
  Iterable<AccountInfo> accounts,
  DateTime today,
) {
  if (goals.isEmpty) return null;
  final open = goals
      .where(
        (g) => !computeGoalProgress(
          goal: g,
          contributions: contributions,
          accounts: accounts,
          today: today,
        ).reached,
      )
      .toList();
  if (open.isEmpty) {
    return goals.reduce((a, b) => a.createdAt.isAfter(b.createdAt) ? a : b);
  }
  open.sort((a, b) {
    final ad = a.targetDate, bd = b.targetDate;
    if (ad != null && bd != null) return ad.compareTo(bd);
    if (ad != null) return -1;
    if (bd != null) return 1;
    return a.createdAt.compareTo(b.createdAt);
  });
  return open.first;
}

WidgetSnapshot buildWidgetSnapshot({
  required Iterable<TxRecord> transactions,
  required Set<DateTime> restDays,
  required Iterable<BudgetInfo> budgets,
  required Iterable<GoalInfo> goals,
  required Iterable<GoalContributionInfo> contributions,
  required Iterable<AccountInfo> accounts,
  required DateTime today,
  int monthStartDay = 1,
}) {
  final now = dateOnly(today);
  final streak = computeStreak(
    transactions: transactions,
    restDays: restDays,
    today: now,
  );
  final month = monthOf(now, startDay: monthStartDay);
  final range = monthRange(month.year, month.month, startDay: monthStartDay);
  // One pass for today, this month and the last seven days (it used to be ten scans of the history).
  final todayKey = dayKey(now);
  final weekKeys = [
    for (var back = 6; back >= 0; back--) dayKey(DateTime(now.year, now.month, now.day - back)),
  ];
  final weekSpent = List<int>.filled(7, 0);
  var spentToday = 0, spentMonth = 0;
  var todayLogged = false;
  for (final t in transactions) {
    final k = dayKey(t.date);
    final spent = switch (t.type) { TxType.expense => t.amount, TxType.transfer => t.feeMinor, TxType.income => 0 };
    if (k == todayKey) {
      todayLogged = true;
      spentToday += spent;
    }
    if (spent != 0 && range.contains(t.date)) spentMonth += spent;
    if (spent != 0) {
      final i = weekKeys.indexOf(k);
      if (i >= 0) weekSpent[i] += spent;
    }
  }
  final goal = featuredGoal(goals, contributions, accounts, now);
  return WidgetSnapshot(
    day: now,
    monthStart: range.start,
    todaySpent: spentToday,
    todayLogged: todayLogged,
    streak: streak.current,
    streakDone: streak.todayDone,
    budgetTotal: totalBudget(budgets),
    monthSpent: spentMonth,
    daysLeftInMonth: daysBetween(now, range.end),
    last7: weekSpent,
    goal: goal,
    goalProgress: goal == null
        ? null
        : computeGoalProgress(
            goal: goal,
            contributions: contributions,
            accounts: accounts,
            today: now,
          ),
  );
}
