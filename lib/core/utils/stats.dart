import '../db/repositories.dart';
import '../db/tables.dart';
import 'period.dart';
import 'tx_aggregates.dart';

/// Period lengths offered on the Stats tab. [custom] is any start and end date the user picks.
enum StatsPeriodType { week, month, quarter, year, custom }

/// A period type and any date inside it. Moving to the next period moves [anchor]. A [custom]
/// period instead carries its own first and last day ([customStart], [customEnd], both inclusive).
class StatsPeriod {
  const StatsPeriod(this.type, this.anchor, {this.customStart, this.customEnd});
  final StatsPeriodType type;
  final DateTime anchor;
  final DateTime? customStart, customEnd;

  StatsPeriod withType(StatsPeriodType t) => StatsPeriod(t, anchor, customStart: customStart, customEnd: customEnd);
}

/// The dates a fresh custom period starts with: the last 30 days up to [today].
({DateTime start, DateTime end}) defaultCustomDates(DateTime today) {
  final t = dateOnly(today);
  return (start: DateTime(t.year, t.month, t.day - 29), end: t);
}

/// The dates a period covers. Weeks start on [firstWeekday] (Sunday by default). Months, quarters and years follow
/// the "month starts on day N" setting, so a quarter is three such months.
DateRange statsRange(StatsPeriod p, {int startDay = 1, int firstWeekday = DateTime.sunday}) {
  final a = dateOnly(p.anchor);
  switch (p.type) {
    case StatsPeriodType.custom:
      final d = defaultCustomDates(a);
      var start = dateOnly(p.customStart ?? d.start);
      var end = dateOnly(p.customEnd ?? d.end);
      if (end.isBefore(start)) (start, end) = (end, start);
      return DateRange(start, DateTime(end.year, end.month, end.day + 1)); // the last day is included
    case StatsPeriodType.week:
      final start = startOfWeek(a, firstWeekday: firstWeekday);
      return DateRange(start, DateTime(start.year, start.month, start.day + 7));
    case StatsPeriodType.month:
      final m = monthOf(a, startDay: startDay);
      return monthRange(m.year, m.month, startDay: startDay);
    case StatsPeriodType.quarter:
      final m = monthOf(a, startDay: startDay);
      final first = ((m.month - 1) ~/ 3) * 3 + 1;
      return DateRange(monthRange(m.year, first, startDay: startDay).start, monthRange(m.year, first + 2, startDay: startDay).end);
    case StatsPeriodType.year:
      final m = monthOf(a, startDay: startDay);
      return DateRange(monthRange(m.year, 1, startDay: startDay).start, monthRange(m.year, 12, startDay: startDay).end);
  }
}

/// The anchor of the period [delta] periods away (negative = earlier).
DateTime shiftAnchor(StatsPeriod p, int delta, {int startDay = 1}) {
  final a = dateOnly(p.anchor);
  if (p.type == StatsPeriodType.custom) return a; // a custom range has no "next"
  if (p.type == StatsPeriodType.week) return DateTime(a.year, a.month, a.day + 7 * delta);
  final m = monthOf(a, startDay: startDay);
  final months = switch (p.type) { StatsPeriodType.month => delta, StatsPeriodType.quarter => 3 * delta, _ => 12 * delta };
  final target = DateTime(m.year, m.month + months, 1); // normalises month overflow
  // Use the first day of that labelled month, which is always inside it.
  return monthRange(target.year, target.month, startDay: startDay).start;
}

/// Year and quarter number (1-4) of the labelled month containing [d].
({int year, int quarter}) quarterOf(DateTime d, {int startDay = 1}) {
  final m = monthOf(d, startDay: startDay);
  return (year: m.year, quarter: (m.month - 1) ~/ 3 + 1);
}

/// One slice of the category breakdown.
class CategoryShare {
  const CategoryShare(this.id, this.amount, this.fraction);

  /// A top-level category id, [kUncategorisedId] or [kTransferFeeId].
  final int id;
  final int amount;
  final double fraction;
}

/// The id a transaction counts under in the breakdown: its top-level category (a subcategory
/// counts under its parent), [kUncategorisedId] when it has none.
int topLevelCategoryId(int? categoryId, Map<int, CategoryInfo> categories) {
  if (categoryId == null) return kUncategorisedId;
  final c = categories[categoryId];
  final parent = c?.parentId;
  return (parent != null && categories.containsKey(parent)) ? parent : categoryId;
}

/// Largest first. Subcategories roll up into their parent. For expenses, transfer fees are
/// their own slice ([kTransferFeeId]). Amounts of zero are left out.
List<CategoryShare> categoryShares(Iterable<TxRecord> txs, TxType type, Map<int, CategoryInfo> categories) {
  final sums = <int, int>{};
  void add(int id, int v) => sums[id] = (sums[id] ?? 0) + v;
  for (final t in txs) {
    if (t.type == type) {
      add(topLevelCategoryId(t.categoryId, categories), t.amount);
    } else if (type == TxType.expense && t.type == TxType.transfer && t.feeMinor > 0) {
      add(kTransferFeeId, t.feeMinor);
    }
  }
  final total = sums.values.fold<int>(0, (a, b) => a + b);
  final entries = sums.entries.where((e) => e.value > 0).toList()
    ..sort((a, b) => b.value != a.value ? b.value.compareTo(a.value) : a.key.compareTo(b.key));
  return [for (final e in entries) CategoryShare(e.key, e.value, total == 0 ? 0 : e.value / total)];
}

/// The transactions behind one slice, newest first. For [kTransferFeeId] these are the
/// transfers that charged a fee.
List<TxRecord> transactionsOfShare(Iterable<TxRecord> txs, TxType type, int shareId, Map<int, CategoryInfo> categories) {
  final out = txs.where((t) {
    if (shareId == kTransferFeeId) return type == TxType.expense && t.type == TxType.transfer && t.feeMinor > 0;
    return t.type == type && topLevelCategoryId(t.categoryId, categories) == shareId;
  }).toList()
    ..sort(_newestFirst);
  return out;
}

/// What a slice amounts to for one transaction (a fee slice counts only the fee).
int shareAmountOf(TxRecord t, int shareId) => shareId == kTransferFeeId ? t.feeMinor : t.amount;

int _newestFirst(TxRecord a, TxRecord b) {
  final byDate = b.date.compareTo(a.date);
  return byDate != 0 ? byDate : b.id.compareTo(a.id);
}

/// Transactions that share the same note.
class NoteGroup {
  const NoteGroup(this.key, this.display, this.count, this.total, this.txs);

  /// Lower-case, trimmed note; empty for transactions without a note.
  final String key;

  /// The note as first written (empty when there is none).
  final String display;
  final int count, total;
  final List<TxRecord> txs;
}

/// Groups income or expense transactions by note, ignoring case and surrounding spaces.
List<NoteGroup> noteGroups(Iterable<TxRecord> txs, TxType type) {
  final byKey = <String, List<TxRecord>>{};
  final shown = <String, String>{};
  for (final t in txs) {
    if (t.type != type) continue;
    final note = (t.note ?? '').trim();
    final key = note.toLowerCase();
    (byKey[key] ??= []).add(t);
    shown.putIfAbsent(key, () => note);
  }
  return [
    for (final e in byKey.entries)
      NoteGroup(e.key, shown[e.key]!, e.value.length, e.value.fold<int>(0, (s, t) => s + t.amount), e.value.toList()..sort(_newestFirst)),
  ];
}

enum NoteSort { amount, count, name }

/// Sorts by [sort]. Descending puts the biggest (or Z) first. Ties fall back to the name.
List<NoteGroup> sortNoteGroups(List<NoteGroup> groups, NoteSort sort, {required bool descending}) {
  int byName(NoteGroup a, NoteGroup b) => a.display.toLowerCase().compareTo(b.display.toLowerCase());
  final sorted = [...groups]..sort((a, b) {
      final c = switch (sort) {
        NoteSort.amount => a.total.compareTo(b.total),
        NoteSort.count => a.count.compareTo(b.count),
        NoteSort.name => byName(a, b),
      };
      return c != 0 ? (descending ? -c : c) : byName(a, b);
    });
  return sorted;
}

/// A category budget against what was actually spent.
class CategoryBudgetRow {
  const CategoryBudgetRow(this.category, this.budget, this.spent);
  final CategoryInfo category;
  final int budget, spent;
  int get remaining => budget - spent;
  bool get isOver => spent > budget;
  double get fraction => budget <= 0 ? 0 : (spent / budget).clamp(0.0, 1.0);
}

class BudgetBreakdown {
  const BudgetBreakdown(this.rows, this.notBudgeted);

  /// Categories that have a budget, largest budget first.
  final List<CategoryBudgetRow> rows;

  /// Spending that no category budget covers (other categories, uncategorised, transfer fees).
  final int notBudgeted;
}

/// Spending per budgeted category, and what falls outside every category budget. A budget on a
/// category also covers its subcategories. Only expenses (and transfer fees) count.
BudgetBreakdown categoryBudgetBreakdown({
  required Iterable<BudgetInfo> budgets,
  required Map<int, CategoryInfo> categories,
  required Iterable<TxRecord> monthTxs,
}) {
  final perCategory = [for (final b in budgets) if (b.categoryId != null && categories.containsKey(b.categoryId)) b];
  final budgeted = {for (final b in perCategory) b.categoryId!};
  bool covers(int budgetCategory, int? txCategory) {
    if (txCategory == null) return false;
    return txCategory == budgetCategory || categories[txCategory]?.parentId == budgetCategory;
  }

  final spentBy = <int, int>{for (final id in budgeted) id: 0};
  var notBudgeted = 0;
  for (final t in monthTxs) {
    final spent = switch (t.type) { TxType.expense => t.amount, TxType.transfer => t.feeMinor, TxType.income => 0 };
    if (spent == 0) continue;
    var covered = false;
    if (t.type == TxType.expense) {
      for (final id in budgeted) {
        if (covers(id, t.categoryId)) {
          spentBy[id] = spentBy[id]! + spent;
          covered = true;
        }
      }
    }
    if (!covered) notBudgeted += spent;
  }
  final rows = [for (final b in perCategory) CategoryBudgetRow(categories[b.categoryId!]!, b.amount, spentBy[b.categoryId!]!)]
    ..sort((a, b) => b.budget.compareTo(a.budget));
  return BudgetBreakdown(rows, notBudgeted);
}
