import '../db/repositories.dart';
import '../db/tables.dart';
import 'period.dart';

/// Income and expense for a set of transactions. A transfer moves money between your own
/// accounts, so the transferred amount is neither income nor expense, but its fee is money
/// spent and counts as an expense.
class Totals {
  const Totals({this.income = 0, this.expense = 0});
  final int income, expense;
  int get net => income - expense;
  bool get isEmpty => income == 0 && expense == 0;
  Totals operator +(Totals o) => Totals(income: income + o.income, expense: expense + o.expense);
  static const zero = Totals();
}

Totals totalsOf(Iterable<TxRecord> txs) {
  var income = 0, expense = 0;
  for (final t in txs) {
    switch (t.type) {
      case TxType.income:
        income += t.amount;
      case TxType.expense:
        expense += t.amount;
      case TxType.transfer:
        expense += t.feeMinor;
    }
  }
  return Totals(income: income, expense: expense);
}

class DayGroup {
  const DayGroup(this.date, this.txs, this.totals);
  final DateTime date;
  final List<TxRecord> txs;
  final Totals totals;
}

/// Groups transactions by calendar day, keeping the order they come in
/// (pass newest first to get the newest day first).
List<DayGroup> groupByDay(Iterable<TxRecord> txs) {
  final order = <DateTime>[];
  final byDay = <DateTime, List<TxRecord>>{};
  for (final t in txs) {
    final d = dateOnly(t.date);
    (byDay[d] ??= (() {
      order.add(d);
      return <TxRecord>[];
    })())
        .add(t);
  }
  return [for (final d in order) DayGroup(d, byDay[d]!, totalsOf(byDay[d]!))];
}

Map<DateTime, Totals> totalsByDay(Iterable<TxRecord> txs) {
  final byDay = <DateTime, List<TxRecord>>{};
  for (final t in txs) {
    (byDay[dateOnly(t.date)] ??= []).add(t);
  }
  return {for (final e in byDay.entries) e.key: totalsOf(e.value)};
}

class WeekRow {
  const WeekRow(this.start, this.end, this.totals, this.txs);

  /// Sunday and Saturday of the week (inclusive), shown in full even if it spills into
  /// the neighbouring month.
  final DateTime start, end;

  /// Only counts days that fall inside the month's range.
  final Totals totals;

  /// The transactions behind [totals], newest first (transfers included).
  final List<TxRecord> txs;
}

/// Weeks of [range], newest first, with totals and transactions limited to days inside [range].
List<WeekRow> weekRows(DateRange range, Iterable<TxRecord> txs, {int firstWeekday = DateTime.sunday}) {
  final inRange = txs.where((t) => range.contains(dateOnly(t.date))).toList();
  return [
    for (final w in weeksOf(range, firstWeekday: firstWeekday))
      () {
        final inWeek = inRange.where((t) {
          final d = dateOnly(t.date);
          return !d.isBefore(w.start) && !d.isAfter(w.end);
        }).toList()
          ..sort((a, b) {
            final byDate = b.date.compareTo(a.date);
            return byDate != 0 ? byDate : b.id.compareTo(a.id);
          });
        return WeekRow(w.start, w.end, totalsOf(inWeek), inWeek);
      }(),
  ];
}

class MonthRow {
  const MonthRow(this.month, this.range, this.totals, this.txs);
  final int month;
  final DateRange range;
  final Totals totals;

  /// Every transaction in the month, transfers included, in the order they were given.
  final List<TxRecord> txs;
  int get count => txs.length;
  bool get hasTransactions => txs.isNotEmpty;
}

/// The 12 months of [year] (January first), honouring a custom month start day.
List<MonthRow> yearMonths(int year, Iterable<TxRecord> txs, {int startDay = 1}) {
  final ranges = [for (var m = 1; m <= 12; m++) monthRange(year, m, startDay: startDay)];
  final buckets = [for (var m = 0; m < 12; m++) <TxRecord>[]];
  // One pass: each transaction goes to its month (it used to be twelve scans of the history).
  // The months run on from each other, so anything outside the first start and last end is skipped.
  final from = ranges.first.start, to = ranges.last.end;
  for (final t in txs) {
    if (t.date.isBefore(from) || !t.date.isBefore(to)) continue;
    for (var i = 0; i < 12; i++) {
      if (ranges[i].contains(t.date)) {
        buckets[i].add(t);
        break;
      }
    }
  }
  return [for (var i = 0; i < 12; i++) MonthRow(i + 1, ranges[i], totalsOf(buckets[i]), buckets[i])];
}

/// The transactions of [sortedOldestFirst] dated inside [range], found by binary search instead of
/// looking at every one. The list must be in date order (the repository gives it that way).
List<TxRecord> txsInRange(List<TxRecord> sortedOldestFirst, DateRange range) {
  int firstNotBefore(DateTime when) {
    var lo = 0, hi = sortedOldestFirst.length;
    while (lo < hi) {
      final mid = (lo + hi) >> 1;
      if (sortedOldestFirst[mid].date.isBefore(when)) {
        lo = mid + 1;
      } else {
        hi = mid;
      }
    }
    return lo;
  }

  final start = firstNotBefore(range.start);
  final end = firstNotBefore(range.end);
  return end <= start ? const [] : sortedOldestFirst.sublist(start, end);
}

/// Sum of expenses per account group, in group order, leaving out groups with none.
/// A transfer's fee is charged to the account it is sent from.
List<({AccountGroupInfo group, int expense})> expenseByGroup(
  Iterable<TxRecord> txs,
  Iterable<AccountInfo> accounts,
  Iterable<AccountGroupInfo> groups,
) {
  final groupOfAccount = {for (final a in accounts) a.id: a.groupId};
  final sums = <int, int>{};
  for (final t in txs) {
    final spent = switch (t.type) {
      TxType.expense => t.amount,
      TxType.transfer => t.feeMinor,
      TxType.income => 0,
    };
    if (spent == 0) continue;
    final g = groupOfAccount[t.accountId];
    if (g != null) sums[g] = (sums[g] ?? 0) + spent;
  }
  return [
    for (final g in groups)
      if ((sums[g.id] ?? 0) > 0) (group: g, expense: sums[g.id]!),
  ];
}

/// The transactions behind one group's expense in [expenseByGroup], newest first as given, each with
/// what it cost: an expense's amount, or a transfer's fee (charged to the account it is sent from).
List<({TxRecord tx, int spent})> expensesOfGroup(
  Iterable<TxRecord> txs,
  Iterable<AccountInfo> accounts,
  int groupId,
) {
  final inGroup = {for (final a in accounts) if (a.groupId == groupId) a.id};
  return [
    for (final t in txs)
      if (inGroup.contains(t.accountId))
        if (switch (t.type) {
          TxType.expense => t.amount,
          TxType.transfer => t.feeMinor,
          TxType.income => 0,
        } case final spent when spent > 0)
          (tx: t, spent: spent),
  ];
}

/// Id used for "no category" in category sums and filters.
const int kUncategorisedId = -1;

/// Id for transfer fees, which are expenses without a category of their own.
const int kTransferFeeId = -2;

/// Sum per category id for one type (income or expense). No category is [kUncategorisedId];
/// for expenses, transfer fees are gathered under [kTransferFeeId].
Map<int, int> amountByCategory(Iterable<TxRecord> txs, TxType type) {
  final out = <int, int>{};
  void add(int key, int v) => out[key] = (out[key] ?? 0) + v;
  for (final t in txs) {
    if (t.type == type) {
      add(t.categoryId ?? kUncategorisedId, t.amount);
    } else if (type == TxType.expense && t.type == TxType.transfer && t.feeMinor > 0) {
      add(kTransferFeeId, t.feeMinor);
    }
  }
  return out;
}

class AccountFlow {
  const AccountFlow({this.income = 0, this.expense = 0, this.transferIn = 0, this.transferOut = 0});
  final int income, expense, transferIn, transferOut;
}

/// Per-account income, expense and transfer in/out. Transfer out is the amount sent and
/// transfer in the amount received; the fee is an expense of the account it is sent from.
Map<int, AccountFlow> flowByAccount(Iterable<TxRecord> txs) {
  final income = <int, int>{}, expense = <int, int>{}, tin = <int, int>{}, tout = <int, int>{};
  void add(Map<int, int> m, int id, int v) => m[id] = (m[id] ?? 0) + v;
  for (final t in txs) {
    switch (t.type) {
      case TxType.income:
        add(income, t.accountId, t.amount);
      case TxType.expense:
        add(expense, t.accountId, t.amount);
      case TxType.transfer:
        add(tout, t.accountId, t.amount);
        if (t.feeMinor > 0) add(expense, t.accountId, t.feeMinor);
        if (t.toAccountId != null) add(tin, t.toAccountId!, t.amount);
    }
  }
  final ids = {...income.keys, ...expense.keys, ...tin.keys, ...tout.keys};
  return {
    for (final id in ids)
      id: AccountFlow(income: income[id] ?? 0, expense: expense[id] ?? 0, transferIn: tin[id] ?? 0, transferOut: tout[id] ?? 0),
  };
}
