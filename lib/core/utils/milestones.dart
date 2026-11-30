import '../db/repositories.dart';
import '../db/tables.dart';
import 'budget.dart';
import 'goals.dart';
import 'period.dart';
import 'streak.dart';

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
  final nowKey = dayKey(now);
  // One pass over the history for everything that needs it (it used to be one scan per question).
  var manual = 0;
  var hasIncome = false, hasTransfer = false;
  for (final t in transactions) {
    if (t.recurringRuleId != null || dayKey(t.date) > nowKey) continue;
    manual++;
    if (t.type == TxType.income) hasIncome = true;
    if (t.type == TxType.transfer) hasTransfer = true;
  }
  final counted = countedDays(transactions: transactions, restDays: restDays, today: now);
  final longest = streakOfDays(counted, now).longest;

  Milestone counting(MilestoneId id, int value, int target) => Milestone(id: id, earned: value >= target, current: value > target ? target : value, target: target);

  return [
    counting(MilestoneId.firstEntry, manual, 1),
    counting(MilestoneId.entries100, manual, 100),
    counting(MilestoneId.entries500, manual, 500),
    counting(MilestoneId.entries1000, manual, 1000),
    Milestone(id: MilestoneId.firstIncome, earned: hasIncome),
    Milestone(id: MilestoneId.firstTransfer, earned: hasTransfer),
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
  final ranges = <DateRange>[];
  for (var back = 1; back <= 24; back++) {
    final range = monthRange(current.year, current.month - back, startDay: startDay);
    if (!range.end.isAfter(today)) ranges.add(range);
  }
  if (ranges.isEmpty) return false;
  // Months run back from today and do not overlap, so ranges[0] is the latest and ranges.last the
  // earliest. One pass over the history adds each expense to its month (it used to scan 24 times).
  final spent = List<int>.filled(ranges.length, 0);
  final earliest = ranges.last.start, latest = ranges.first.end;
  for (final t in transactions) {
    final amount = switch (t.type) { TxType.expense => t.amount, TxType.transfer => t.feeMinor, TxType.income => 0 };
    if (amount == 0 || t.date.isBefore(earliest) || !t.date.isBefore(latest)) continue;
    for (var i = 0; i < ranges.length; i++) {
      if (ranges[i].contains(t.date)) {
        spent[i] += amount;
        break;
      }
    }
  }
  return spent.any((s) => s > 0 && s <= total);
}

/// The milestone ids saved in settings (see `SettingKeys.milestonesSeen`).
Set<String> parseSeenMilestones(String? raw) => {
      for (final p in (raw ?? '').split(','))
        if (p.trim().isNotEmpty) p.trim(),
    };
