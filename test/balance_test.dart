import 'package:wais/core/db/tables.dart';
import 'package:wais/core/utils/balance.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('income, expense and transfer with fee (fee is part of the transfer)', () {
    final txs = [
      (type: TxType.income, amount: 1000, accountId: 1, toAccountId: null, fee: 0),
      (type: TxType.expense, amount: 300, accountId: 1, toAccountId: null, fee: 0),
      (type: TxType.transfer, amount: 200, accountId: 1, toAccountId: 2, fee: 15),
    ];
    expect(computeBalance(accountId: 1, openingBalance: 500, txs: txs), 500 + 1000 - 300 - 215);
    expect(computeBalance(accountId: 2, openingBalance: 0, txs: txs), 200);
  });

  test('balanceChanges (one pass) agrees with computeBalance for every account', () {
    final txs = [
      (type: TxType.income, amount: 1000, accountId: 1, toAccountId: null, fee: 0),
      (type: TxType.expense, amount: 300, accountId: 1, toAccountId: null, fee: 0),
      (type: TxType.transfer, amount: 200, accountId: 1, toAccountId: 2, fee: 15),
      (type: TxType.transfer, amount: 50, accountId: 2, toAccountId: 3, fee: 0),
      (type: TxType.expense, amount: 7, accountId: 3, toAccountId: null, fee: 0),
    ];
    final changes = balanceChanges(txs);
    for (final id in [1, 2, 3, 4]) {
      expect((changes[id] ?? 0) + 100, computeBalance(accountId: id, openingBalance: 100, txs: txs), reason: 'account $id');
    }
  });
}
