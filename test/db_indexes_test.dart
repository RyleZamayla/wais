// Account balances are added up by the database, and the lookups the app relies on are indexed.
import 'dart:io';
import 'dart:math';

import 'package:drift/drift.dart' show Value;
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:wais/core/db/database.dart';
import 'package:wais/core/db/drift_repositories.dart';
import 'package:wais/core/db/repositories.dart';
import 'package:wais/core/db/tables.dart';
import 'package:wais/core/utils/balance.dart';

import 'helpers/fake_attachment_files.dart';

void main() {
  final today = DateTime(2026, 11, 29, 14, 30);

  group('database', () {
    late AppDatabase db;
    setUp(() => db = AppDatabase(NativeDatabase.memory()));
    tearDown(() => db.close());

    test('account balances worked out by the database match the in-app rules', () async {
      final groupId = (await db.select(db.accountGroups).get()).first.id;
      final ids = [
        for (var i = 0; i < 3; i++) await db.into(db.accounts).insert(AccountsCompanion.insert(groupId: groupId, name: 'A$i', openingBalance: Value(10000 * i))),
      ];
      final r = Random(11);
      final records = <TxRecord>[];
      await db.batch((b) {
        for (var i = 0; i < 600; i++) {
          final k = r.nextInt(10);
          final type = k < 2 ? TxType.income : (k < 4 ? TxType.transfer : TxType.expense);
          final from = ids[r.nextInt(3)];
          final to = type == TxType.transfer ? ids[(ids.indexOf(from) + 1 + r.nextInt(2)) % 3] : null;
          final amount = 100 + r.nextInt(50000), fee = type == TxType.transfer ? r.nextInt(300) : 0;
          records.add(TxRecord(id: i, type: type, date: today, amount: amount, accountId: from, toAccountId: to, feeMinor: fee));
          b.insert(db.transactions, TransactionsCompanion.insert(type: type, date: today, amount: amount, accountId: from, toAccountId: Value(to), feeMinor: Value(fee)));
        }
      });
      final expected = balanceChanges(records.map((t) => (type: t.type, amount: t.amount, accountId: t.accountId, toAccountId: t.toAccountId, fee: t.feeMinor)));
      final accounts = await DriftAccountRepository(db).watchAccounts().first;
      for (final a in accounts.where((a) => ids.contains(a.id))) {
        expect(a.balance, a.openingBalance + (expected[a.id] ?? 0), reason: a.name);
      }
    });

    test('the lookups the app relies on are indexed', () async {
      final names = {for (final r in await db.customSelect("SELECT name FROM sqlite_master WHERE type = 'index'").get()) r.read<String>('name')};
      expect(names, containsAll(['idx_transactions_date', 'idx_transactions_account', 'idx_transactions_to_account', 'idx_transactions_category', 'idx_transactions_event', 'idx_attachments_transaction', 'idx_transaction_tags_tag']));
      final plan = await db.customSelect('EXPLAIN QUERY PLAN SELECT * FROM transactions WHERE account_id = 1').get();
      expect(plan.map((r) => r.data.values.last).join(' '), contains('idx_transactions_account'));
    });

    test('a database from before the indexes gets them when it is opened', () async {
      final dir = await Directory.systemTemp.createTemp('wais-migrate');
      addTearDown(() => dir.delete(recursive: true));
      final file = File('${dir.path}/old.sqlite');
      final old = AppDatabase(NativeDatabase(file));
      final groupId = (await old.select(old.accountGroups).get()).first.id;
      final acc = await old.into(old.accounts).insert(AccountsCompanion.insert(groupId: groupId, name: 'Wallet'));
      await DriftTransactionRepository(old, FakeAttachmentFiles()).add(TxDraft(type: TxType.expense, date: today, amount: 500, accountId: acc));
      // Make it look like a version 11 file: no indexes, older version number.
      for (final name in ['idx_transactions_date', 'idx_transactions_account', 'idx_transactions_to_account', 'idx_transactions_category', 'idx_transactions_event', 'idx_attachments_transaction', 'idx_transaction_tags_tag']) {
        await old.customStatement('DROP INDEX $name');
      }
      for (final t in ['plan_members', 'plan_entries', 'plans']) {
        await old.customStatement('DROP TABLE $t');
      }
      await old.customStatement('PRAGMA user_version = 11');
      await old.close();

      final upgraded = AppDatabase(NativeDatabase(file));
      addTearDown(upgraded.close);
      final names = {for (final r in await upgraded.customSelect("SELECT name FROM sqlite_master WHERE type = 'index'").get()) r.read<String>('name')};
      expect(names, contains('idx_transactions_date'));
      expect(names, contains('idx_attachments_transaction'));
      expect((await upgraded.select(upgraded.transactions).get()).single.amount, 500); // nothing lost
    });

    test('a version 14 database gets the coop columns and keeps its circles', () async {
      final dir = await Directory.systemTemp.createTemp('wais-migrate14');
      addTearDown(() => dir.delete(recursive: true));
      final file = File('${dir.path}/v14.sqlite');
      final old = AppDatabase(NativeDatabase(file));
      final groupId = (await old.select(old.accountGroups).get()).first.id;
      final acc = await old.into(old.accounts).insert(AccountsCompanion.insert(groupId: groupId, name: 'Circle'));
      final plan = await old.into(old.plans).insert(PlansCompanion.insert(kind: PlanKind.circle, name: 'Paluwagan', startDate: today, accountId: Value(acc)));
      await old.into(old.planEntries).insert(PlanEntriesCompanion.insert(planId: plan, seq: 1, dueDate: today, amount: 100));
      await old.customStatement('ALTER TABLE plans DROP COLUMN contribution_bucket');
      await old.customStatement('ALTER TABLE plan_entries DROP COLUMN bucket');
      await old.customStatement('PRAGMA user_version = 14');
      await old.close();

      final upgraded = AppDatabase(NativeDatabase(file));
      addTearDown(upgraded.close);
      expect((await upgraded.select(upgraded.plans).get()).single.contributionBucket, 0);
      expect((await upgraded.select(upgraded.planEntries).get()).single.bucket, 0);
    });

    test('a version 13 database gets the circle columns and keeps its plans', () async {
      final dir = await Directory.systemTemp.createTemp('wais-migrate13');
      addTearDown(() => dir.delete(recursive: true));
      final file = File('${dir.path}/v13.sqlite');
      final old = AppDatabase(NativeDatabase(file));
      final groupId = (await old.select(old.accountGroups).get()).first.id;
      final acc = await old.into(old.accounts).insert(AccountsCompanion.insert(groupId: groupId, name: 'Loan'));
      await old.into(old.plans).insert(PlansCompanion.insert(kind: PlanKind.loanBorrowed, name: 'Phone', startDate: today, accountId: Value(acc)));
      // Back to the v13 shape: no members table, none of the circle columns.
      await old.customStatement('DROP TABLE plan_members');
      for (final c in ['contribution', 'my_turn', 'is_organiser', 'receiver_pays', 'contribution_bucket']) {
        await old.customStatement('ALTER TABLE plans DROP COLUMN $c');
      }
      for (final c in ['member_id', 'covered', 'bucket']) {
        await old.customStatement('ALTER TABLE plan_entries DROP COLUMN $c');
      }
      await old.customStatement('PRAGMA user_version = 13');
      await old.close();

      final upgraded = AppDatabase(NativeDatabase(file));
      addTearDown(upgraded.close);
      final plan = (await upgraded.select(upgraded.plans).get()).single;
      expect((plan.name, plan.contribution, plan.isOrganiser, plan.receiverPays), ('Phone', 0, false, true));
      expect(await upgraded.select(upgraded.planMembers).get(), isEmpty);
    });

    test('a version 12 database gets the plan tables and keeps its data', () async {
      final dir = await Directory.systemTemp.createTemp('wais-migrate12');
      addTearDown(() => dir.delete(recursive: true));
      final file = File('${dir.path}/v12.sqlite');
      final old = AppDatabase(NativeDatabase(file));
      final groupId = (await old.select(old.accountGroups).get()).first.id;
      final acc = await old.into(old.accounts).insert(AccountsCompanion.insert(groupId: groupId, name: 'Wallet'));
      await DriftTransactionRepository(old, FakeAttachmentFiles()).add(TxDraft(type: TxType.expense, date: today, amount: 500, accountId: acc));
      for (final t in ['plan_members', 'plan_entries', 'plans']) {
        await old.customStatement('DROP TABLE $t');
      }
      await old.customStatement('PRAGMA user_version = 12');
      await old.close();

      final upgraded = AppDatabase(NativeDatabase(file));
      addTearDown(upgraded.close);
      final names = {for (final r in await upgraded.customSelect("SELECT name FROM sqlite_master").get()) r.read<String>('name')};
      expect(names, containsAll(['plans', 'plan_entries', 'plan_members', 'idx_plan_entries_plan', 'idx_plan_members_plan']));
      expect((await upgraded.select(upgraded.transactions).get()).single.amount, 500);
      expect(await upgraded.select(upgraded.plans).get(), isEmpty);
    });
  });
}
