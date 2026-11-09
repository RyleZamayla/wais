import 'package:drift/drift.dart';

import 'database.dart';
import 'tables.dart';

/// Made-up sample data for debugging every screen. Never real figures.
Future<void> seedSampleData(AppDatabase db) async {
  await db.transaction(() async {
    await db.delete(db.transactions).go();
    await db.delete(db.budgets).go();
    await db.delete(db.accounts).go();
    await db.delete(db.categories).go();
    await db.delete(db.accountGroups).go();
    final cash = await db.into(db.accountGroups).insert(AccountGroupsCompanion.insert(name: 'Cash', kind: AccountKind.asset, sortOrder: const Value(0)));
    final accts = await db.into(db.accountGroups).insert(AccountGroupsCompanion.insert(name: 'Accounts', kind: AccountKind.asset, sortOrder: const Value(1)));
    final card = await db.into(db.accountGroups).insert(AccountGroupsCompanion.insert(name: 'Card', kind: AccountKind.card, sortOrder: const Value(2)));

    Future<int> acct(int g, String n, int openMinor, {int? stmt, int? due, int? limit}) =>
        db.into(db.accounts).insert(AccountsCompanion.insert(
            groupId: g, name: n, openingBalance: Value(openMinor),
            statementDay: Value(stmt), paymentDueDay: Value(due), creditLimit: Value(limit)));

    final wallet = await acct(cash, 'Wallet', 500000);
    final bank = await acct(accts, 'Sample Bank', 2500000);
    final ewallet = await acct(accts, 'E-Wallet', 150000);
    final visa = await acct(card, 'Sample Card', 0, stmt: 20, due: 10, limit: 5000000);

    Future<int> cat(String n, TxType t, int color) =>
        db.into(db.categories).insert(CategoriesCompanion.insert(name: n, type: t, colorValue: Value(color)));
    final salary = await cat('Salary', TxType.income, 0xFF4A9BFF);
    final side = await cat('Side Projects', TxType.income, 0xFFFF9A52);
    final food = await cat('Food', TxType.expense, 0xFFC3E84A);
    final transport = await cat('Transport', TxType.expense, 0xFFFFD04A);
    final social = await cat('Social Life', TxType.expense, 0xFFFF9A52);
    final bills = await cat('Bills', TxType.expense, 0xFFFF6B5E);

    final now = DateTime.now();
    Future<void> tx(TxType t, int daysAgo, int amt, int a, {int? to, int? c, String? note, int fee = 0}) =>
        db.into(db.transactions).insert(TransactionsCompanion.insert(
            type: t, date: DateTime(now.year, now.month, now.day).subtract(Duration(days: daysAgo)),
            amount: amt, accountId: a, toAccountId: Value(to), categoryId: Value(c),
            note: Value(note), feeMinor: Value(fee)));

    await tx(TxType.income, 8, 3500000, bank, c: salary, note: 'Monthly pay');
    await tx(TxType.income, 3, 450000, ewallet, c: side, note: 'Freelance payment');
    await tx(TxType.expense, 0, 35000, wallet, c: food, note: 'Lunch');
    await tx(TxType.expense, 1, 18000, wallet, c: transport, note: 'Ride');
    await tx(TxType.expense, 2, 60000, ewallet, c: social, note: 'Weekend outing');
    await tx(TxType.expense, 5, 120000, bank, c: bills, note: 'Internet');
    await tx(TxType.expense, 6, 250000, visa, c: food, note: 'Groceries');
    await tx(TxType.expense, 35, 90000, bank, c: bills, note: 'Electricity');
    await tx(TxType.transfer, 4, 200000, bank, to: ewallet, note: 'Top up', fee: 1500);
  });
}
