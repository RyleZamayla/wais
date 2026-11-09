import 'package:cashcompass/core/db/database.dart';
import 'package:cashcompass/core/db/seed.dart';
import 'package:cashcompass/core/db/drift_repositories.dart';
import 'package:cashcompass/core/db/tables.dart';
import 'package:cashcompass/core/utils/balance.dart';
import 'package:drift/native.dart';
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

  test('seed data loads and balances derive from the DB', () async {
    final db = AppDatabase(NativeDatabase.memory());
    addTearDown(db.close);
    await seedSampleData(db);
    final accounts = await DriftAccountRepository(db).watchAccounts().first;
    expect(accounts.length, 4);
    // Sample Bank: 25,000.00 + 35,000.00 salary - 1,200.00 internet - 900.00 electricity - (2,000.00 + 15.00) transfer
    final bank = accounts.firstWhere((a) => a.name == 'Sample Bank');
    expect(bank.balance, 2500000 + 3500000 - 120000 - 90000 - 201500);
  });
}
