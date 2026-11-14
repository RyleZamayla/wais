import '../db/repositories.dart';
import 'period.dart';

/// Where a savings goal stands.
class GoalProgress {
  const GoalProgress({
    required this.saved, required this.target, required this.fraction, required this.remaining,
    required this.reached, this.estimatedFinish, this.neededPerMonth, this.daysLeft,
  });

  final int saved, target;

  /// 0 to 1; never above 1 even when over-saved, never below 0.
  final double fraction;

  /// What is still missing; 0 once the goal is reached.
  final int remaining;
  final bool reached;

  /// When the goal would be reached at the pace so far. Null until there is enough history
  /// (some money saved over at least a week), or once reached.
  final DateTime? estimatedFinish;

  /// What to put aside each month to reach the target date. Null without a target date, once
  /// reached, or after the date has passed.
  final int? neededPerMonth;

  /// Days until the target date (0 on the day); null without a date, or negative once passed.
  final int? daysLeft;
}

GoalProgress computeGoalProgress({required GoalInfo goal, required Iterable<GoalContributionInfo> contributions, required DateTime today}) {
  final now = dateOnly(today);
  final mine = contributions.where((c) => c.goalId == goal.id).toList();
  final saved = mine.fold<int>(0, (s, c) => s + c.amount);
  final target = goal.target;
  final remaining = (target - saved).clamp(0, target);
  final reached = saved >= target;
  final fraction = target <= 0 ? 1.0 : (saved / target).clamp(0.0, 1.0);

  DateTime? finish;
  if (!reached && saved > 0 && mine.isNotEmpty) {
    final first = mine.map((c) => dateOnly(c.date)).reduce((a, b) => a.isBefore(b) ? a : b);
    final elapsed = daysBetween(first, now) + 1;
    if (elapsed >= 7) {
      final perDay = saved / elapsed;
      finish = DateTime(now.year, now.month, now.day + (remaining / perDay).ceil());
    }
  }

  int? perMonth, daysLeft;
  final due = goal.targetDate;
  if (due != null) {
    daysLeft = daysBetween(now, dateOnly(due));
    if (!reached && daysLeft > 0) {
      final months = daysLeft / 30.4375;
      perMonth = (remaining / (months < 1 ? 1 : months)).ceil();
    }
  }
  return GoalProgress(
    saved: saved, target: target, fraction: fraction, remaining: remaining, reached: reached,
    estimatedFinish: finish, neededPerMonth: perMonth, daysLeft: daysLeft,
  );
}
