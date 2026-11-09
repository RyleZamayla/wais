import 'package:drift/drift.dart';

import '../utils/balance.dart';
import 'database.dart';
import 'repositories.dart';
import 'tables.dart';

class DriftAccountRepository implements AccountRepository {
  DriftAccountRepository(this.db);
  final AppDatabase db;

  @override
  Stream<List<AccountGroupInfo>> watchGroups() =>
      (db.select(db.accountGroups)..orderBy([(g) => OrderingTerm(expression: g.sortOrder), (g) => OrderingTerm(expression: g.id)]))
          .watch()
          .map((rows) => [for (final g in rows) AccountGroupInfo(id: g.id, name: g.name, kind: g.kind, sortOrder: g.sortOrder)]);

  @override
  Stream<List<AccountInfo>> watchAccounts() {
    // Re-run whenever groups, accounts or transactions change; balances are derived.
    return db
        .customSelect('SELECT 1', readsFrom: {db.accountGroups, db.accounts, db.transactions})
        .watch()
        .asyncMap((_) async {
      final groups = await db.select(db.accountGroups).get();
      final groupOrder = {for (final g in groups) g.id: g.sortOrder};
      final accs = await db.select(db.accounts).get()
        ..sort((a, b) {
          final c = (groupOrder[a.groupId] ?? 0).compareTo(groupOrder[b.groupId] ?? 0);
          return c != 0 ? c : (a.sortOrder != b.sortOrder ? a.sortOrder.compareTo(b.sortOrder) : a.id.compareTo(b.id));
        });
      final all = await db.select(db.transactions).get();
      final recs = all.map((t) => (type: t.type, amount: t.amount, accountId: t.accountId, toAccountId: t.toAccountId, fee: t.feeMinor)).toList();
      return [
        for (final a in accs)
          AccountInfo(
            id: a.id, groupId: a.groupId, name: a.name, description: a.description,
            openingBalance: a.openingBalance, hidden: a.hidden, includeInTotals: a.includeInTotals,
            statementDay: a.statementDay, paymentDueDay: a.paymentDueDay, creditLimit: a.creditLimit,
            balance: computeBalance(accountId: a.id, openingBalance: a.openingBalance, txs: recs),
          ),
      ];
    });
  }

  @override
  Future<int> addAccount(AccountDraft d) async {
    final maxOrder = await (db.selectOnly(db.accounts)
          ..addColumns([db.accounts.sortOrder.max()])
          ..where(db.accounts.groupId.equals(d.groupId)))
        .map((r) => r.read(db.accounts.sortOrder.max()))
        .getSingle();
    return db.into(db.accounts).insert(AccountsCompanion.insert(
          groupId: d.groupId, name: d.name, openingBalance: Value(d.openingBalance),
          description: Value(d.description), includeInTotals: Value(d.includeInTotals),
          statementDay: Value(d.statementDay), paymentDueDay: Value(d.paymentDueDay),
          creditLimit: Value(d.creditLimit), sortOrder: Value((maxOrder ?? -1) + 1),
        ));
  }

  @override
  Future<void> updateAccount(int id, AccountDraft d) =>
      (db.update(db.accounts)..where((a) => a.id.equals(id))).write(AccountsCompanion(
        groupId: Value(d.groupId), name: Value(d.name), openingBalance: Value(d.openingBalance),
        description: Value(d.description), includeInTotals: Value(d.includeInTotals),
        statementDay: Value(d.statementDay), paymentDueDay: Value(d.paymentDueDay),
        creditLimit: Value(d.creditLimit),
      ));

  @override
  Future<void> setHidden(int id, bool hidden) =>
      (db.update(db.accounts)..where((a) => a.id.equals(id))).write(AccountsCompanion(hidden: Value(hidden)));

  @override
  Future<void> reorderAccounts(List<int> orderedIds) => db.transaction(() async {
        for (var i = 0; i < orderedIds.length; i++) {
          await (db.update(db.accounts)..where((a) => a.id.equals(orderedIds[i]))).write(AccountsCompanion(sortOrder: Value(i)));
        }
      });

  @override
  Future<int> countTransactions(int accountId) async {
    final c = db.transactions.id.count();
    final q = db.selectOnly(db.transactions)
      ..addColumns([c])
      ..where(db.transactions.accountId.equals(accountId) | db.transactions.toAccountId.equals(accountId));
    return (await q.map((r) => r.read(c)).getSingle()) ?? 0;
  }

  @override
  Future<void> deleteAccount(int id) => db.transaction(() async {
        await (db.delete(db.transactions)..where((t) => t.accountId.equals(id) | t.toAccountId.equals(id))).go();
        await (db.delete(db.recurringRules)..where((r) => r.accountId.equals(id) | r.toAccountId.equals(id))).go();
        await (db.delete(db.accounts)..where((a) => a.id.equals(id))).go();
      });

  @override
  Future<int> addGroup(String name, AccountKind kind) async {
    final maxOrder = await (db.selectOnly(db.accountGroups)..addColumns([db.accountGroups.sortOrder.max()]))
        .map((r) => r.read(db.accountGroups.sortOrder.max()))
        .getSingle();
    return db.into(db.accountGroups).insert(
        AccountGroupsCompanion.insert(name: name, kind: kind, sortOrder: Value((maxOrder ?? -1) + 1)));
  }

  @override
  Future<void> updateGroup(int id, String name, AccountKind kind) =>
      (db.update(db.accountGroups)..where((g) => g.id.equals(id))).write(AccountGroupsCompanion(name: Value(name), kind: Value(kind)));

  @override
  Future<void> reorderGroups(List<int> orderedIds) => db.transaction(() async {
        for (var i = 0; i < orderedIds.length; i++) {
          await (db.update(db.accountGroups)..where((g) => g.id.equals(orderedIds[i]))).write(AccountGroupsCompanion(sortOrder: Value(i)));
        }
      });

  @override
  Future<bool> deleteGroup(int id) async {
    final c = db.accounts.id.count();
    final n = await (db.selectOnly(db.accounts)..addColumns([c])..where(db.accounts.groupId.equals(id)))
        .map((r) => r.read(c))
        .getSingle();
    if ((n ?? 0) > 0) return false;
    await (db.delete(db.accountGroups)..where((g) => g.id.equals(id))).go();
    return true;
  }
}

class DriftCategoryRepository implements CategoryRepository {
  DriftCategoryRepository(this.db);
  final AppDatabase db;

  @override
  Stream<List<CategoryInfo>> watchAll() =>
      (db.select(db.categories)..orderBy([(c) => OrderingTerm(expression: c.sortOrder), (c) => OrderingTerm(expression: c.id)]))
          .watch()
          .map((rows) => [
                for (final c in rows)
                  CategoryInfo(
                    id: c.id, parentId: c.parentId, name: c.name, type: c.type,
                    iconIndex: c.iconCode, colorValue: c.colorValue, sortOrder: c.sortOrder,
                  ),
              ]);

  @override
  Future<int> add(CategoryDraft d) async {
    final q = db.selectOnly(db.categories)
      ..addColumns([db.categories.sortOrder.max()])
      ..where(d.parentId == null
          ? db.categories.parentId.isNull() & db.categories.type.equalsValue(d.type)
          : db.categories.parentId.equals(d.parentId!));
    final maxOrder = await q.map((r) => r.read(db.categories.sortOrder.max())).getSingle();
    return db.into(db.categories).insert(CategoriesCompanion.insert(
          name: d.name, type: d.type, parentId: Value(d.parentId), iconCode: Value(d.iconIndex),
          colorValue: Value(d.colorValue), sortOrder: Value((maxOrder ?? -1) + 1),
        ));
  }

  @override
  Future<void> update(int id, CategoryDraft d) =>
      (db.update(db.categories)..where((c) => c.id.equals(id))).write(CategoriesCompanion(
        name: Value(d.name), iconCode: Value(d.iconIndex), colorValue: Value(d.colorValue),
      ));

  @override
  Future<void> reorder(List<int> orderedIds) => db.transaction(() async {
        for (var i = 0; i < orderedIds.length; i++) {
          await (db.update(db.categories)..where((c) => c.id.equals(orderedIds[i]))).write(CategoriesCompanion(sortOrder: Value(i)));
        }
      });

  Future<List<int>> _withChildren(int id) async {
    final kids = await (db.select(db.categories)..where((c) => c.parentId.equals(id))).get();
    return [id, ...kids.map((k) => k.id)];
  }

  @override
  Future<int> countUsage(int id) async {
    final ids = await _withChildren(id);
    final c = db.transactions.id.count();
    return (await (db.selectOnly(db.transactions)..addColumns([c])..where(db.transactions.categoryId.isIn(ids)))
            .map((r) => r.read(c))
            .getSingle()) ??
        0;
  }

  @override
  Future<void> delete(int id) => db.transaction(() async {
        final ids = await _withChildren(id);
        await (db.update(db.transactions)..where((t) => t.categoryId.isIn(ids))).write(const TransactionsCompanion(categoryId: Value(null)));
        await (db.update(db.recurringRules)..where((r) => r.categoryId.isIn(ids))).write(const RecurringRulesCompanion(categoryId: Value(null)));
        await (db.delete(db.budgets)..where((b) => b.categoryId.isIn(ids))).go();
        await (db.delete(db.categories)..where((c) => c.parentId.equals(id))).go();
        await (db.delete(db.categories)..where((c) => c.id.equals(id))).go();
      });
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
  Stream<List<TxRecord>> watchAll() =>
      (db.select(db.transactions)..orderBy([(t) => OrderingTerm(expression: t.date), (t) => OrderingTerm(expression: t.id)]))
          .watch()
          .map((rows) => rows.map(_map).toList());

  @override
  Stream<List<TxRecord>> watchRange(DateTime s, DateTime e) =>
      (db.select(db.transactions)
            ..where((t) => t.date.isBiggerOrEqualValue(s) & t.date.isSmallerThanValue(e))
            ..orderBy([(t) => OrderingTerm.desc(t.date), (t) => OrderingTerm.desc(t.id)]))
          .watch()
          .map((rows) => rows.map(_map).toList());

  @override
  Stream<List<TxRecord>> watchForAccount(int accountId) =>
      (db.select(db.transactions)
            ..where((t) => t.accountId.equals(accountId) | t.toAccountId.equals(accountId))
            ..orderBy([(t) => OrderingTerm(expression: t.date), (t) => OrderingTerm(expression: t.id)]))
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
