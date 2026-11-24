import 'package:wais/core/db/repositories.dart';
import 'package:wais/core/db/tables.dart';
import 'package:wais/core/utils/budget.dart';
import 'package:wais/core/utils/money.dart';
import 'package:wais/core/utils/period.dart';
import 'package:wais/core/utils/tx_aggregates.dart';
import 'package:wais/core/utils/tx_filter.dart';
import 'package:flutter_test/flutter_test.dart';

int _id = 0;
TxRecord tx(TxType type, DateTime d, int amount, {int account = 1, int? to, int? category, int fee = 0}) => TxRecord(
      id: ++_id, type: type, date: d, amount: amount, accountId: account, toAccountId: to, categoryId: category, feeMinor: fee,
    );

void main() {
  final fmt = MoneyFormatter(AppCurrency.php);

  group('compact money', () {
    test('whole units, k and M', () {
      expect(fmt.compact(0), '0');
      expect(fmt.compact(260000), '2,600');
      expect(fmt.compact(99950), '1,000'); // 999.50 rounds up
      expect(fmt.compact(1000000), '10k');
      expect(fmt.compact(1250000), '12.5k');
      expect(fmt.compact(5057456), '50.6k'); // 50,574.56
      expect(fmt.compact(250000000), '2.5M');
      expect(fmt.compact(-1500000), '-15k');
      expect(fmt.compact(-20), '0'); // rounds to zero: no minus sign
    });
  });

  group('totals', () {
    test('a transfer is not income or expense, but its fee is an expense', () {
      final t = totalsOf([
        tx(TxType.income, DateTime(2026, 11, 1), 1000),
        tx(TxType.expense, DateTime(2026, 11, 1), 300),
        tx(TxType.transfer, DateTime(2026, 11, 1), 5000, to: 2, fee: 50),
      ]);
      expect((t.income, t.expense, t.net), (1000, 350, 650));
      expect(totalsOf(const []).isEmpty, isTrue);
    });
    test('a transfer without a fee changes nothing', () {
      expect(totalsOf([tx(TxType.transfer, DateTime(2026, 11, 1), 5000, to: 2)]).isEmpty, isTrue);
    });
    test('fees count in day totals too', () {
      final g = groupByDay([
        tx(TxType.transfer, DateTime(2026, 11, 9), 2000, to: 2, fee: 15),
        tx(TxType.expense, DateTime(2026, 11, 9), 100),
      ]);
      expect(g.single.totals.expense, 115);
    });
  });

  group('groupByDay / totalsByDay', () {
    final txs = [
      tx(TxType.expense, DateTime(2026, 11, 9, 18), 765), // newest first
      tx(TxType.income, DateTime(2026, 11, 9, 9), 2600),
      tx(TxType.expense, DateTime(2026, 11, 8), 405),
    ];
    test('keeps order and totals each day', () {
      final g = groupByDay(txs);
      expect(g.map((d) => d.date), [DateTime(2026, 11, 9), DateTime(2026, 11, 8)]);
      expect(g.first.txs.length, 2);
      expect((g.first.totals.income, g.first.totals.expense), (2600, 765));
      expect(g.last.totals.expense, 405);
    });
    test('by day map', () {
      final m = totalsByDay(txs);
      expect(m[DateTime(2026, 11, 9)]!.net, 1835);
      expect(m.containsKey(DateTime(2026, 11, 10)), isFalse);
    });
  });

  group('weekRows', () {
    final nov = monthRange(2026, 11);
    test('five Sunday-first weeks, newest first, totals only for days inside the month', () {
      final txs = [
        tx(TxType.expense, DateTime(2026, 11, 3), 100),
        tx(TxType.expense, DateTime(2026, 11, 7), 50), // same week as the 3rd (Sunday 1st - Saturday 7th)
        tx(TxType.income, DateTime(2026, 11, 30), 900), // last (partial) week
        tx(TxType.expense, DateTime(2026, 12, 1), 777), // in that week's range but in December
        tx(TxType.expense, DateTime(2026, 10, 31), 888), // in November's first week? no: that week starts Nov 1
      ];
      final rows = weekRows(nov, txs);
      expect(rows.length, 5);
      expect(rows.first.start, DateTime(2026, 11, 29));
      expect(rows.first.end, DateTime(2026, 12, 5));
      expect((rows.first.totals.income, rows.first.totals.expense), (900, 0));
      expect(rows.last.start, DateTime(2026, 11, 1));
      expect(rows.last.totals.expense, 150);
    });
  });

  group('week and month transactions', () {
    test('a week lists its transactions newest first, only those inside the month', () {
      final a = tx(TxType.expense, DateTime(2026, 11, 3), 100);
      final b = tx(TxType.income, DateTime(2026, 11, 7), 50);
      final c = tx(TxType.transfer, DateTime(2026, 11, 3), 10, to: 2); // same day as a, created later
      final dec = tx(TxType.expense, DateTime(2026, 12, 1), 5); // in the last week's dates but December
      final rows = weekRows(monthRange(2026, 11), [a, b, c, dec]);
      expect(rows.last.txs.map((t) => t.id), [b.id, c.id, a.id]); // Sat 7th, then the 3rd (newer id first)
      expect(rows.first.txs, isEmpty); // 29 Nov - 5 Dec has nothing inside November
      expect(rows.where((w) => w.txs.isNotEmpty).length, 1);
    });
    test('a month keeps its transactions and counts them', () {
      final x = tx(TxType.expense, DateTime(2026, 3, 1), 5);
      final y = tx(TxType.transfer, DateTime(2026, 3, 31), 9, to: 2);
      final m = yearMonths(2026, [x, y])[2];
      expect(m.txs, [x, y]);
      expect(m.count, 2);
    });
  });

  group('yearMonths', () {
    test('calendar months', () {
      final rows = yearMonths(2026, [
        tx(TxType.income, DateTime(2026, 1, 15), 100),
        tx(TxType.expense, DateTime(2026, 11, 30), 40),
        tx(TxType.expense, DateTime(2025, 12, 31), 999), // other year
      ]);
      expect(rows.length, 12);
      expect(rows.first.totals.income, 100);
      expect(rows[10].totals.expense, 40);
      expect(rows.last.totals.isEmpty, isTrue);
    });
    test('counts every kind of transaction, so a transfer-only month still shows up', () {
      final rows = yearMonths(2026, [tx(TxType.transfer, DateTime(2026, 3, 10), 5000, to: 2)]);
      expect(rows[2].hasTransactions, isTrue);
      expect(rows[2].count, 1);
      expect(rows[2].totals.isEmpty, isTrue); // transfers are neither income nor expense
      expect(rows.where((r) => r.hasTransactions).length, 1);
      expect(rows.first.hasTransactions, isFalse);
    });
    test('custom start day moves transactions between months', () {
      final txs = [tx(TxType.expense, DateTime(2026, 10, 25), 70), tx(TxType.expense, DateTime(2026, 10, 24), 30)];
      final rows = yearMonths(2026, txs, startDay: 25);
      expect(rows[10].totals.expense, 70); // "Nov" runs 25 Oct - 24 Nov
      expect(rows[9].totals.expense, 30);
    });
  });

  group('expenseByGroup', () {
    AccountInfo acct(int id, int group) =>
        AccountInfo(id: id, groupId: group, name: 'A$id', openingBalance: 0, balance: 0, hidden: false, includeInTotals: true);
    AccountGroupInfo grp(int id, String n) => AccountGroupInfo(id: id, name: n, kind: AccountKind.asset, sortOrder: id);
    test('sums expenses by the account group, in group order, skipping empty groups', () {
      final r = expenseByGroup(
        [
          tx(TxType.expense, DateTime(2026, 11, 1), 100, account: 1),
          tx(TxType.expense, DateTime(2026, 11, 2), 50, account: 2),
          tx(TxType.expense, DateTime(2026, 11, 3), 25, account: 1),
          tx(TxType.income, DateTime(2026, 11, 3), 9999, account: 1),
          tx(TxType.transfer, DateTime(2026, 11, 3), 5000, account: 1, to: 2),
        ],
        [acct(1, 10), acct(2, 20), acct(3, 30)],
        [grp(10, 'Cash'), grp(20, 'Bank'), grp(30, 'Card')],
      );
      expect(r.map((e) => (e.group.name, e.expense)), [('Cash', 125), ('Bank', 50)]);
    });
    test('a transfer fee is charged to the group of the account it is sent from', () {
      final r = expenseByGroup(
        [tx(TxType.transfer, DateTime(2026, 11, 3), 5000, account: 1, to: 2, fee: 15)],
        [acct(1, 10), acct(2, 20)],
        [grp(10, 'Cash'), grp(20, 'Bank')],
      );
      expect(r.map((e) => (e.group.name, e.expense)), [('Cash', 15)]);
    });
  });

  group('expensesOfGroup', () {
    AccountInfo acct(int id, int group) =>
        AccountInfo(id: id, groupId: group, name: 'A$id', openingBalance: 0, balance: 0, hidden: false, includeInTotals: true);
    test('lists the expenses and transfer fees of one group, adding up to its expenseByGroup total', () {
      final txs = [
        tx(TxType.expense, DateTime(2026, 11, 1), 100, account: 1),
        tx(TxType.expense, DateTime(2026, 11, 2), 50, account: 2),
        tx(TxType.income, DateTime(2026, 11, 3), 9999, account: 1),
        tx(TxType.transfer, DateTime(2026, 11, 3), 5000, account: 1, to: 2, fee: 15),
        tx(TxType.transfer, DateTime(2026, 11, 4), 700, account: 1, to: 2),
        tx(TxType.transfer, DateTime(2026, 11, 5), 700, account: 2, to: 1, fee: 5),
      ];
      final accounts = [acct(1, 10), acct(2, 20)];
      final cash = expensesOfGroup(txs, accounts, 10);
      expect(cash.map((r) => r.spent), [100, 15]); // no income, no fee-free transfer, nothing from the other group
      expect(expensesOfGroup(txs, accounts, 20).map((r) => r.spent), [50, 5]);
      final total = expenseByGroup(txs, accounts, [AccountGroupInfo(id: 10, name: 'Cash', kind: AccountKind.asset, sortOrder: 1)]);
      expect(total.single.expense, cash.fold<int>(0, (a, r) => a + r.spent));
    });
  });

  group('category and account sums', () {
    final txs = [
      tx(TxType.expense, DateTime(2026, 11, 1), 100, category: 5),
      tx(TxType.expense, DateTime(2026, 11, 2), 40),
      tx(TxType.income, DateTime(2026, 11, 2), 900, category: 7),
      tx(TxType.transfer, DateTime(2026, 11, 3), 2000, account: 1, to: 2, fee: 15),
    ];
    test('by category: uncategorised and transfer fees each get their own key', () {
      expect(amountByCategory(txs, TxType.expense), {5: 100, kUncategorisedId: 40, kTransferFeeId: 15});
      expect(amountByCategory(txs, TxType.income), {7: 900});
    });
    test('per account flows: the fee is an expense of the sending account, not part of transfer out', () {
      final f = flowByAccount(txs);
      expect((f[1]!.expense, f[1]!.transferOut, f[1]!.transferIn), (155, 2000, 0));
      expect((f[2]!.transferIn, f[2]!.income), (2000, 0));
    });
  });

  group('TxFilter', () {
    final food = tx(TxType.expense, DateTime(2026, 11, 1), 1, account: 1, category: 5);
    final noCat = tx(TxType.expense, DateTime(2026, 11, 1), 1, account: 1);
    final salary = tx(TxType.income, DateTime(2026, 11, 1), 1, account: 2, category: 7);
    final move = tx(TxType.transfer, DateTime(2026, 11, 1), 1, account: 1, to: 2);

    test('no filter matches everything and is inactive', () {
      expect(TxFilter.none.isActive, isFalse);
      for (final t in [food, noCat, salary, move]) {
        expect(TxFilter.none.matches(t), isTrue);
      }
    });
    test('expense categories, including uncategorised', () {
      const f = TxFilter(expenseCategoryIds: {5});
      expect(f.isActive, isTrue);
      expect((f.matches(food), f.matches(noCat), f.matches(salary), f.matches(move)), (true, false, true, true));
      expect(const TxFilter(expenseCategoryIds: {kUncategorisedId}).matches(noCat), isTrue);
      expect(const TxFilter(expenseCategoryIds: <int>{}).matches(food), isFalse);
    });
    test('income categories only affect income', () {
      const f = TxFilter(incomeCategoryIds: {99});
      expect((f.matches(salary), f.matches(food)), (false, true));
    });
    test('the transfer fees entry hides transfers that have a fee, and only those', () {
      final withFee = tx(TxType.transfer, DateTime(2026, 11, 1), 1, account: 1, to: 2, fee: 15);
      const hideFees = TxFilter(expenseCategoryIds: {5, kUncategorisedId});
      expect((hideFees.matches(withFee), hideFees.matches(move), hideFees.matches(food)), (false, true, true));
      const keepFees = TxFilter(expenseCategoryIds: {kTransferFeeId});
      expect((keepFees.matches(withFee), keepFees.matches(food)), (true, false));
    });
    test('accounts match either side of a transfer', () {
      const onlyTwo = TxFilter(accountIds: {2});
      expect((onlyTwo.matches(salary), onlyTwo.matches(food), onlyTwo.matches(move)), (true, false, true));
    });
  });

  group('budget', () {
    final nov = monthRange(2026, 11); // 30 days
    test('remaining, share used and over-budget', () {
      final p = computeBudget(budget: 100000, spent: 25000, range: nov, today: DateTime(2026, 11, 15));
      expect((p.remaining, p.spentFraction, p.isOver), (75000, 0.25, false));
      final over = computeBudget(budget: 100000, spent: 130000, range: nov, today: DateTime(2026, 11, 15));
      expect((over.remaining, over.spentFraction, over.isOver), (-30000, 1.0, true));
    });
    test('today marker is the share of days elapsed, including today', () {
      expect(computeBudget(budget: 1, spent: 0, range: nov, today: DateTime(2026, 11, 15)).todayFraction, 0.5);
      expect(computeBudget(budget: 1, spent: 0, range: nov, today: DateTime(2026, 11, 1)).todayFraction, closeTo(1 / 30, 1e-9));
      expect(computeBudget(budget: 1, spent: 0, range: nov, today: DateTime(2026, 11, 30)).todayFraction, 1.0);
    });
    test('no marker when today is outside the period', () {
      expect(computeBudget(budget: 1, spent: 0, range: nov, today: DateTime(2026, 12, 1)).todayFraction, isNull);
      expect(computeBudget(budget: 1, spent: 0, range: nov, today: DateTime(2026, 10, 31)).todayFraction, isNull);
    });
    test('pace and a zero budget', () {
      expect(computeBudget(budget: 1000, spent: 800, range: nov, today: DateTime(2026, 11, 15)).aheadOfPace, isTrue);
      expect(computeBudget(budget: 1000, spent: 400, range: nov, today: DateTime(2026, 11, 15)).aheadOfPace, isFalse);
      final none = computeBudget(budget: 0, spent: 500, range: nov, today: DateTime(2026, 11, 15));
      expect((none.spentFraction, none.aheadOfPace), (0.0, false));
    });
    test('a custom month start day', () {
      final r = monthRange(2026, 11, startDay: 25); // 25 Oct - 24 Nov, 31 days
      expect(computeBudget(budget: 1, spent: 0, range: r, today: DateTime(2026, 10, 25)).todayFraction, closeTo(1 / 31, 1e-9));
    });
    test('total budget: the overall one wins, otherwise sum the categories', () {
      expect(totalBudget(const [BudgetInfo(id: 1, amount: 500), BudgetInfo(id: 2, amount: 9000, categoryId: null)]), 500);
      expect(totalBudget(const [BudgetInfo(id: 1, amount: 200, categoryId: 4), BudgetInfo(id: 2, amount: 300, categoryId: 5)]), 500);
      expect(totalBudget(const []), 0);
    });
  });
}
