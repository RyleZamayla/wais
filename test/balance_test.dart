import 'package:cashcompass/core/db/tables.dart';
import 'package:cashcompass/core/utils/balance.dart';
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
}
