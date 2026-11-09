import 'package:drift/drift.dart';

import 'database.dart';
import 'defaults.dart';
import 'tables.dart';

/// Made-up sample data for debugging every screen. Never real figures.
Future<void> seedSampleData(AppDatabase db) async {
  await db.transaction(() async {
    await db.delete(db.transactions).go();
    await db.delete(db.budgets).go();
    await db.delete(db.accounts).go();
    await db.delete(db.categories).go();
    await db.delete(db.accountGroups).go();
    await insertDefaultGroups(db);
    await insertDefaultCategories(db);
    final groups = await db.select(db.accountGroups).get();
    int g(String n) => groups.firstWhere((x) => x.name == n).id;
    final cash = g('Cash'), accts = g('Accounts'), card = g('Card');

    Future<int> acct(int g, String n, int openMinor, {int? stmt, int? due, int? limit}) =>
        db.into(db.accounts).insert(AccountsCompanion.insert(
            groupId: g, name: n, openingBalance: Value(openMinor),
            statementDay: Value(stmt), paymentDueDay: Value(due), creditLimit: Value(limit)));

    final wallet = await acct(cash, 'Wallet', 500000);
    final bank = await acct(accts, 'Sample Bank', 2500000);
    final ewallet = await acct(accts, 'E-Wallet', 150000);
    final visa = await acct(card, 'Sample Card', 0, stmt: 20, due: 10, limit: 5000000);

    final cats = await db.select(db.categories).get();
    int cat(String n, TxType t) => cats.firstWhere((c) => c.name == n && c.type == t).id;
    final salary = cat('Salary', TxType.income);
    final side = cat('Bonus', TxType.income);
    final food = cat('Food', TxType.expense);
    final transport = cat('Transport', TxType.expense);
    final social = cat('Entertainment', TxType.expense);
    final bills = cat('Bills', TxType.expense);

    // A sample overall monthly budget so the Summary tab has something to show.
    await db.into(db.budgets).insert(BudgetsCompanion.insert(amount: 1500000));

    final now = DateTime.now();
    Future<void> tx(TxType t, int daysAgo, int amt, int a,
            {int? to, int? c, String? note, int fee = 0, String? desc, bool starred = false}) =>
        db.into(db.transactions).insert(TransactionsCompanion.insert(
            type: t, date: DateTime(now.year, now.month, now.day).subtract(Duration(days: daysAgo)),
            amount: amt, accountId: a, toAccountId: Value(to), categoryId: Value(c),
            note: Value(note), feeMinor: Value(fee), description: Value(desc), bookmarked: Value(starred)));

    await tx(TxType.income, 8, 3500000, bank, c: salary, note: 'Monthly pay');
    await tx(TxType.income, 3, 450000, ewallet, c: side, note: 'Freelance payment');
    await tx(TxType.expense, 0, 35000, wallet, c: food, note: 'Lunch');
    await tx(TxType.expense, 1, 18000, wallet, c: transport, note: 'Ride');
    await tx(TxType.expense, 2, 60000, ewallet, c: social, note: 'Weekend outing');
    await tx(TxType.expense, 5, 120000, bank, c: bills, note: 'Internet', desc: 'Fibre plan, paid early to avoid the late fee');
    await tx(TxType.expense, 6, 250000, visa, c: food, note: 'Groceries', desc: 'Weekly shop, includes birthday cake for the office', starred: true);
    await tx(TxType.expense, 35, 90000, bank, c: bills, note: 'Electricity');
    await tx(TxType.transfer, 4, 200000, bank, to: ewallet, note: 'Top up', fee: 1500);
  });
}
