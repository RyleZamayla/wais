import 'package:cashcompass/core/db/repositories.dart';
import 'package:cashcompass/core/db/tables.dart';
import 'package:cashcompass/core/utils/account_summary.dart';
import 'package:cashcompass/core/utils/balance.dart';
import 'package:cashcompass/core/utils/card_billing.dart';
import 'package:cashcompass/core/utils/list_utils.dart';
import 'package:cashcompass/core/utils/period.dart';
import 'package:flutter_test/flutter_test.dart';

AccountInfo acct(int id, int balance, {bool hidden = false, bool inTotals = true, int opening = 0, int? stmt, int? due, int? limit}) =>
    AccountInfo(
      id: id, groupId: 1, name: 'A$id', openingBalance: opening, balance: balance,
      hidden: hidden, includeInTotals: inTotals, statementDay: stmt, paymentDueDay: due, creditLimit: limit,
    );

TxRecord tx(int id, TxType t, DateTime d, int amt, int acc, {int? to, int fee = 0}) =>
    TxRecord(id: id, type: t, date: d, amount: amt, accountId: acc, toAccountId: to, feeMinor: fee);

void main() {
  group('summarise', () {
    test('splits assets and liabilities, ignores hidden and excluded', () {
      final t = summarise([
        acct(1, 10000), acct(2, 5000), acct(3, -3000),
        acct(4, 99999, hidden: true), acct(5, 77777, inTotals: false),
      ]);
      expect(t.assets, 15000);
      expect(t.liabilities, -3000);
      expect(t.total, 12000);
    });
  });

  group('running balance', () {
    test('includes transfer fee on source and credit on destination', () {
      final txs = [
        tx(1, TxType.income, DateTime(2026, 11, 1), 1000, 1),
        tx(2, TxType.transfer, DateTime(2026, 11, 2), 300, 1, to: 2, fee: 10),
        tx(3, TxType.expense, DateTime(2026, 11, 3), 100, 1),
      ];
      expect(runningBalances(500, txs, 1), [1500, 1190, 1090]);
      expect(runningBalances(0, txs, 2), [0, 300, 300]);
    });
  });

  group('reordered', () {
    test('moves down and up like ReorderableListView', () {
      expect(reordered([1, 2, 3, 4], 0, 3), [2, 3, 1, 4]); // dragged below item at index 2
      expect(reordered([1, 2, 3, 4], 3, 0), [4, 1, 2, 3]);
      expect(reordered([1, 2, 3], 1, 1), [1, 2, 3]);
    });
  });

  group('previousDayOfMonth', () {
    test('on, before and after the day', () {
      expect(previousDayOfMonth(DateTime(2026, 11, 20), 20), DateTime(2026, 11, 20));
      expect(previousDayOfMonth(DateTime(2026, 11, 9), 20), DateTime(2026, 10, 20));
      expect(previousDayOfMonth(DateTime(2026, 3, 5), 31), DateTime(2026, 2, 28));
      expect(previousDayOfMonth(DateTime(2026, 1, 5), 20), DateTime(2025, 12, 20));
    });
  });

  group('card billing', () {
    final today = DateTime(2026, 11, 9); // statement day 20 => last statement 20 Oct; due day 10 => due 10 Nov
    test('payable is last statement balance; later purchases are not yet payable', () {
      final txs = [
        tx(1, TxType.expense, DateTime(2026, 10, 5), 200000, 9), // before statement
        tx(2, TxType.expense, DateTime(2026, 11, 2), 50000, 9), // after statement
      ];
      final a = acct(9, -250000, stmt: 20, due: 10, limit: 1000000);
      final b = computeCardBilling(account: a, txs: txs, today: today);
      expect(b.outstanding, 250000);
      expect(b.payable, 200000);
      expect(b.dueDate, DateTime(2026, 11, 10));
      expect(b.daysToDue, 1);
      expect(b.utilization, closeTo(0.25, 1e-9));
    });

    test('payment after the statement reduces payable; fully paid shows nothing due', () {
      final txs = [
        tx(1, TxType.expense, DateTime(2026, 10, 5), 200000, 9),
        tx(2, TxType.transfer, DateTime(2026, 11, 1), 200000, 1, to: 9),
      ];
      final a = acct(9, 0, stmt: 20, due: 10);
      final b = computeCardBilling(account: a, txs: txs, today: today);
      expect(b.payable, 0);
      expect(b.daysToDue, isNull);
    });

    test('overdue is negative days', () {
      final txs = [tx(1, TxType.expense, DateTime(2026, 10, 5), 100000, 9)];
      final a = acct(9, -100000, stmt: 20, due: 10);
      final b = computeCardBilling(account: a, txs: txs, today: DateTime(2026, 11, 12));
      expect(b.daysToDue, -2);
    });

    test('opening balance owed counts toward the statement', () {
      final a = acct(9, -300000, opening: -300000, stmt: 20, due: 10);
      final b = computeCardBilling(account: a, txs: const [], today: today);
      expect(b.payable, 300000);
    });

    test('no statement day: everything outstanding is payable', () {
      final a = acct(9, -5000, due: 15);
      final b = computeCardBilling(account: a, txs: const [], today: today);
      expect(b.payable, 5000);
      expect(b.dueDate, DateTime(2026, 11, 15));
    });

    test('credit balance (overpaid) is not a debt', () {
      final b = computeCardBilling(account: acct(9, 2000, stmt: 20, due: 10), txs: const [], today: today);
      expect(b.outstanding, 0);
      expect(b.payable, 0);
    });
  });
}
