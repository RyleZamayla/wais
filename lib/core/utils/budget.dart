import '../db/repositories.dart';
import 'period.dart';

class BudgetProgress {
  const BudgetProgress({required this.budget, required this.spent, this.todayFraction});
  final int budget, spent;

  /// How far through the period today is (0..1). Null when today is outside the period.
  final double? todayFraction;

  /// Can be negative when over budget.
  int get remaining => budget - spent;
  bool get isOver => spent > budget;

  /// Share of the budget used, limited to 0..1 for drawing a bar.
  double get spentFraction => budget <= 0 ? 0 : (spent / budget).clamp(0.0, 1.0);

  /// True when spending is ahead of the calendar (spent a bigger share than time has passed).
  bool get aheadOfPace => todayFraction != null && budget > 0 && spent / budget > todayFraction!;
}

BudgetProgress computeBudget({required int budget, required int spent, required DateRange range, required DateTime today}) {
  final t = dateOnly(today);
  double? fraction;
  if (range.contains(t)) {
    final total = daysBetween(range.start, range.end);
    fraction = (daysBetween(range.start, t) + 1) / total;
  }
  return BudgetProgress(budget: budget, spent: spent, todayFraction: fraction);
}

/// The overall budget if one is set, otherwise the sum of the category budgets.
int totalBudget(Iterable<BudgetInfo> budgets) {
  final overall = budgets.where((b) => b.categoryId == null);
  if (overall.isNotEmpty) return overall.first.amount;
  return budgets.fold<int>(0, (sum, b) => sum + b.amount);
}
