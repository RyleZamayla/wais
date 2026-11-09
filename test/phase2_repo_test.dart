import 'package:cashcompass/core/db/database.dart';
import 'package:cashcompass/core/db/defaults.dart';
import 'package:cashcompass/core/db/drift_repositories.dart';
import 'package:cashcompass/core/db/repositories.dart';
import 'package:cashcompass/core/db/tables.dart';
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';

import 'helpers/fake_attachment_files.dart';

void main() {
  late AppDatabase db;
  late DriftAccountRepository accounts;
  late DriftCategoryRepository cats;
  late DriftTransactionRepository txs;

  setUp(() {
    db = AppDatabase(NativeDatabase.memory());
    accounts = DriftAccountRepository(db);
    cats = DriftCategoryRepository(db);
    txs = DriftTransactionRepository(db, FakeAttachmentFiles());
  });
  tearDown(() => db.close());

  test('first run creates Cash/Accounts/Card groups and starter categories, once', () async {
    final groups = await accounts.watchGroups().first;
    expect(groups.map((g) => g.name), [
      'Cash', 'Accounts', 'Card', 'Debit Card', 'Savings', 'Top-up/Prepaid',
      'Investments', 'Overdrafts', 'Loan and Insurance', 'Others',
    ]);
    expect(groups[2].kind, AccountKind.card);
    expect(groups.where((g) => g.kind == AccountKind.card).length, 1);
    final all = await cats.watchAll().first;
    expect(all.where((c) => c.type == TxType.income), isNotEmpty);
    expect(all.where((c) => c.type == TxType.expense), isNotEmpty);
  });

  test('add, update, hide and balance of an account', () async {
    final g = (await accounts.watchGroups().first).first;
    final id = await accounts.addAccount(AccountDraft(groupId: g.id, name: 'Wallet', openingBalance: 10000));
    await accounts.updateAccount(id, AccountDraft(groupId: g.id, name: 'Pocket', openingBalance: 20000, includeInTotals: false));
    await accounts.setHidden(id, true);
    final a = (await accounts.watchAccounts().first).singleWhere((x) => x.id == id);
    expect((a.name, a.balance, a.hidden, a.includeInTotals), ('Pocket', 20000, true, false));
  });

  test('reorder accounts and groups', () async {
    final g = (await accounts.watchGroups().first).first;
    final a1 = await accounts.addAccount(AccountDraft(groupId: g.id, name: 'One'));
    final a2 = await accounts.addAccount(AccountDraft(groupId: g.id, name: 'Two'));
    await accounts.reorderAccounts([a2, a1]);
    final names = (await accounts.watchAccounts().first).where((a) => a.groupId == g.id).map((a) => a.name);
    expect(names, ['Two', 'One']);

    final groups = await accounts.watchGroups().first;
    await accounts.reorderGroups(groups.reversed.map((x) => x.id).toList());
    expect((await accounts.watchGroups().first).first.name, 'Others');
  });

  test('deleting an account removes its transactions, including transfers touching it', () async {
    final g = (await accounts.watchGroups().first).first;
    final a = await accounts.addAccount(AccountDraft(groupId: g.id, name: 'A', openingBalance: 100000));
    final b = await accounts.addAccount(AccountDraft(groupId: g.id, name: 'B'));
    await txs.add(TxDraft(type: TxType.expense, date: DateTime(2026, 11, 1), amount: 500, accountId: a));
    await txs.add(TxDraft(type: TxType.transfer, date: DateTime(2026, 11, 2), amount: 1000, accountId: b, toAccountId: a));
    await txs.add(TxDraft(type: TxType.income, date: DateTime(2026, 11, 3), amount: 700, accountId: b));
    expect(await accounts.countTransactions(a), 2);
    await accounts.deleteAccount(a);
    final remaining = await txs.watchAll().first;
    expect(remaining.length, 1);
    expect(remaining.single.accountId, b);
    expect((await accounts.watchAccounts().first).any((x) => x.id == a), isFalse);
  });

  test('a group with accounts cannot be deleted; an empty one can', () async {
    final g = (await accounts.watchGroups().first).first;
    await accounts.addAccount(AccountDraft(groupId: g.id, name: 'A'));
    expect(await accounts.deleteGroup(g.id), isFalse);
    final newGroup = await accounts.addGroup('Savings', AccountKind.asset);
    expect(await accounts.deleteGroup(newGroup), isTrue);
    await accounts.updateGroup(g.id, 'Renamed', AccountKind.card);
    final updated = (await accounts.watchGroups().first).first;
    expect((updated.name, updated.kind), ('Renamed', AccountKind.card));
  });

  test('deleting a category removes subcategories and leaves transactions uncategorised', () async {
    final g = (await accounts.watchGroups().first).first;
    final acc = await accounts.addAccount(AccountDraft(groupId: g.id, name: 'A'));
    final parent = await cats.add(CategoryDraft(name: 'Pets', type: TxType.expense));
    final child = await cats.add(CategoryDraft(name: 'Vet', type: TxType.expense, parentId: parent));
    await txs.add(TxDraft(type: TxType.expense, date: DateTime(2026, 11, 1), amount: 500, accountId: acc, categoryId: child));
    expect(await cats.countUsage(parent), 1);
    await cats.delete(parent);
    final all = await cats.watchAll().first;
    expect(all.any((c) => c.id == parent || c.id == child), isFalse);
    final t = (await txs.watchAll().first).single;
    expect(t.categoryId, isNull);
  });

  test('new categories append in order and can be reordered', () async {
    final a = await cats.add(CategoryDraft(name: 'Zed', type: TxType.income));
    final b = await cats.add(CategoryDraft(name: 'Yak', type: TxType.income));
    await cats.reorder([b, a]);
    final order = (await cats.watchAll().first).where((c) => c.id == a || c.id == b).map((c) => c.name).toList();
    expect(order, ['Yak', 'Zed']);
  });

  test('upgrade adds only the missing default groups, keeps user edits, and is idempotent', () async {
    final groups = await accounts.watchGroups().first;
    // Simulate a pre-v2 database: only the original three groups, one renamed by the user.
    for (final g in groups.skip(3)) {
      await accounts.deleteGroup(g.id);
    }
    await accounts.updateGroup(groups.first.id, 'My Wallet', AccountKind.asset);
    await addMissingDefaultGroups(db);
    await addMissingDefaultGroups(db);
    final names = (await accounts.watchGroups().first).map((g) => g.name).toList();
    expect(names.take(3), ['My Wallet', 'Accounts', 'Card']);
    expect(names.skip(3), ['Debit Card', 'Savings', 'Top-up/Prepaid', 'Investments', 'Overdrafts', 'Loan and Insurance', 'Others']);
    expect(names.length, names.toSet().length);
  });
}
