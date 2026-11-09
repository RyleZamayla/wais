import 'package:drift/drift.dart';

import '../utils/balance.dart';
import 'database.dart';
import 'repositories.dart';

class DriftAccountRepository implements AccountRepository {
  DriftAccountRepository(this.db);
  final AppDatabase db;

  @override
  Stream<List<AccountWithBalance>> watchAccounts() {
    // Re-run whenever accounts or transactions change; balances are derived.
    return db
        .customSelect('SELECT 1', readsFrom: {db.accounts, db.transactions})
        .watch()
        .asyncMap((_) async {
      final accs = await (db.select(db.accounts)..orderBy([(a) => OrderingTerm(expression: a.sortOrder)])).get();
      final all = await db.select(db.transactions).get();
      final recs = all.map((t) => (type: t.type, amount: t.amount, accountId: t.accountId, toAccountId: t.toAccountId, fee: t.feeMinor)).toList();
      return [
        for (final a in accs)
          AccountWithBalance(
            id: a.id, groupId: a.groupId, name: a.name, hidden: a.hidden,
            includeInTotals: a.includeInTotals,
            balance: computeBalance(accountId: a.id, openingBalance: a.openingBalance, txs: recs),
          ),
      ];
    });
  }

  @override
  Future<int> addAccount(AccountDraft d) => db.into(db.accounts).insert(AccountsCompanion.insert(
        groupId: d.groupId, name: d.name, openingBalance: Value(d.openingBalance),
        description: Value(d.description), statementDay: Value(d.statementDay),
        paymentDueDay: Value(d.paymentDueDay), creditLimit: Value(d.creditLimit),
      ));

  @override
  Future<void> deleteAccount(int id) => (db.delete(db.accounts)..where((a) => a.id.equals(id))).go();
}

class DriftTransactionRepository implements TransactionRepository {
  DriftTransactionRepository(this.db);
  final AppDatabase db;

  TxRecord _map(Transaction t) => TxRecord(
        id: t.id, type: t.type, date: t.date, amount: t.amount, accountId: t.accountId,
        toAccountId: t.toAccountId, categoryId: t.categoryId, feeMinor: t.feeMinor,
        note: t.note, description: t.description,
      );

  @override
  Stream<List<TxRecord>> watchRange(DateTime s, DateTime e) =>
      (db.select(db.transactions)
            ..where((t) => t.date.isBiggerOrEqualValue(s) & t.date.isSmallerThanValue(e))
            ..orderBy([(t) => OrderingTerm.desc(t.date), (t) => OrderingTerm.desc(t.id)]))
          .watch()
          .map((rows) => rows.map(_map).toList());

  @override
  Future<int> add(TxDraft d) => db.into(db.transactions).insert(TransactionsCompanion.insert(
        type: d.type, date: d.date, amount: d.amount, accountId: d.accountId,
        toAccountId: Value(d.toAccountId), categoryId: Value(d.categoryId),
        feeMinor: Value(d.feeMinor), note: Value(d.note), description: Value(d.description),
      ));

  @override
  Future<void> delete(int id) => (db.delete(db.transactions)..where((t) => t.id.equals(id))).go();
}

class DriftSettingsRepository implements SettingsRepository {
  DriftSettingsRepository(this.db);
  final AppDatabase db;

  @override
  Future<String?> get(String key) async =>
      (await (db.select(db.appSettings)..where((s) => s.key.equals(key))).getSingleOrNull())?.value;

  @override
  Future<void> set(String key, String value) =>
      db.into(db.appSettings).insertOnConflictUpdate(AppSettingsCompanion.insert(key: key, value: value));

  @override
  Stream<Map<String, String>> watchAll() =>
      db.select(db.appSettings).watch().map((rows) => {for (final r in rows) r.key: r.value});
}
