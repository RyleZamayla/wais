import '../db/repositories.dart';
import '../db/tables.dart';
import 'budget.dart';
import 'goals.dart';
import 'period.dart';
import 'streak.dart';
import 'tx_aggregates.dart';

/// Every milestone, in the order they are shown. Ids are stored in settings, so never rename one.
enum MilestoneId {
  firstEntry,
  entries100,
  entries500,
  entries1000,
  firstIncome,
  firstTransfer,
  streak7,
  streak30,
  streak100,
  streak365,
  fullMonth,
  budgetSet,
  withinBudget,
  goalSet,
  goalReached,
}

class Milestone {
  const Milestone({required this.id, required this.earned, this.current, this.target});
  final MilestoneId id;
  final bool earned;

  /// Progress towards a counted milestone (entries, streak days); null for the others.
  final int? current, target;
}

/// Works out which milestones have been earned. Everything comes from data the app already has,
/// so nothing extra is stored and a restored backup brings its milestones back.
///
/// [monthStartDay] decides which dates make up a budget month.
List<Milestone> computeMilestones({
  required Iterable<TxRecord> transactions,
  required Set<DateTime> restDays,
  required Iterable<BudgetInfo> budgets,
  required Iterable<GoalInfo> goals,
  required Iterable<GoalContributionInfo> contributions,
  Iterable<AccountInfo> accounts = const [],
  required DateTime today,
  int monthStartDay = 1,
}) {
  final now = dateOnly(today);
  final manual = transactions.where((t) => t.recurringRuleId == null && !dateOnly(t.date).isAfter(now)).length;
  final counted = countedDays(transactions: transactions, restDays: restDays, today: now);
  final longest = computeStreak(transactions: transactions, restDays: restDays, today: now).longest;

  Milestone counting(MilestoneId id, int value, int target) => Milestone(id: id, earned: value >= target, current: value > target ? target : value, target: target);

  return [
    counting(MilestoneId.firstEntry, manual, 1),
    counting(MilestoneId.entries100, manual, 100),
    counting(MilestoneId.entries500, manual, 500),
    counting(MilestoneId.entries1000, manual, 1000),
    Milestone(id: MilestoneId.firstIncome, earned: _has(transactions, TxType.income, now)),
    Milestone(id: MilestoneId.firstTransfer, earned: _has(transactions, TxType.transfer, now)),
    counting(MilestoneId.streak7, longest, 7),
    counting(MilestoneId.streak30, longest, 30),
    counting(MilestoneId.streak100, longest, 100),
    counting(MilestoneId.streak365, longest, 365),
    Milestone(id: MilestoneId.fullMonth, earned: _hasFullMonth(counted, now)),
    Milestone(id: MilestoneId.budgetSet, earned: totalBudget(budgets) > 0),
    Milestone(id: MilestoneId.withinBudget, earned: _hasMonthWithinBudget(transactions, budgets, now, monthStartDay)),
    Milestone(id: MilestoneId.goalSet, earned: goals.isNotEmpty),
    Milestone(
      id: MilestoneId.goalReached,
      earned: goals.any((g) => computeGoalProgress(goal: g, contributions: contributions, accounts: accounts, today: now).reached),
    ),
  ];
}

/// Any hand-made transaction of [type] dated today or earlier.
bool _has(Iterable<TxRecord> transactions, TxType type, DateTime today) =>
    transactions.any((t) => t.type == type && t.recurringRuleId == null && !dateOnly(t.date).isAfter(today));

/// A calendar month that is over and in which every single day counted.
bool _hasFullMonth(Set<DateTime> counted, DateTime today) {
  if (counted.isEmpty) return false;
  final first = counted.reduce((a, b) => a.isBefore(b) ? a : b);
  var month = DateTime(first.year, first.month);
  final thisMonth = DateTime(today.year, today.month);
  while (month.isBefore(thisMonth)) {
    final days = DateTime(month.year, month.month + 1, 0).day;
    var all = true;
    for (var d = 1; d <= days && all; d++) {
      all = counted.contains(DateTime(month.year, month.month, d));
    }
    if (all) return true;
    month = DateTime(month.year, month.month + 1);
  }
  return false;
}

/// A finished month (looking back two years) with some spending, all of it within the budget.
/// Judged on the same figures as the Overview tab: every expense in the month, against the budget as it is now.
bool _hasMonthWithinBudget(Iterable<TxRecord> transactions, Iterable<BudgetInfo> budgets, DateTime today, int startDay) {
  final total = totalBudget(budgets);
  if (total <= 0) return false;
  final current = monthOf(today, startDay: startDay);
  for (var back = 1; back <= 24; back++) {
    final range = monthRange(current.year, current.month - back, startDay: startDay);
    if (range.end.isAfter(today)) continue;
    final spent = totalsOf(transactions.where((t) => range.contains(dateOnly(t.date)))).expense;
    if (spent > 0 && spent <= total) return true;
  }
  return false;
}

/// The milestone ids saved in settings (see `SettingKeys.milestonesSeen`).
Set<String> parseSeenMilestones(String? raw) => {
      for (final p in (raw ?? '').split(','))
        if (p.trim().isNotEmpty) p.trim(),
    };
