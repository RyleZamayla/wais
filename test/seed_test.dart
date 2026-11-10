import 'package:wais/core/db/database.dart';
import 'package:wais/core/db/drift_repositories.dart';
import 'package:wais/core/db/repositories.dart';
import 'package:wais/core/db/seed.dart';
import 'package:wais/core/db/tables.dart';
import 'package:wais/core/utils/balance.dart';
import 'package:wais/core/utils/account_summary.dart';
import 'package:wais/core/utils/card_billing.dart';
import 'package:wais/core/utils/tx_aggregates.dart';
import 'package:drift/drift.dart' show OrderingTerm;
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';

import 'helpers/fake_attachment_files.dart';

final today = DateTime(2026, 11, 10);

Future<AppDatabase> seeded({DateTime? on, int seed = 2026}) async {
  final db = AppDatabase(NativeDatabase.memory());
  addTearDown(db.close);
  await seedSampleData(db, today: on ?? today, seed: seed);
  return db;
}

Future<List<Transaction>> allTx(AppDatabase db) => (db.select(db.transactions)..orderBy([(t) => OrderingTerm(expression: t.date), (t) => OrderingTerm(expression: t.id)])).get();

/// A comparable fingerprint of every transaction.
Future<List<String>> fingerprint(AppDatabase db) async => [
      for (final t in await allTx(db)) '${t.date}|${t.type.name}|${t.amount}|${t.accountId}|${t.toAccountId}|${t.categoryId}|${t.feeMinor}|${t.note}|${t.description}|${t.bookmarked}',
    ];

void main() {
  test('it covers September to today, month by month, and nothing is in the future', () async {
    final db = await seeded();
    final txs = await allTx(db);
    expect(txs.first.date, DateTime(2026, 9, 1)); // the rent
    expect(txs.last.date.isAfter(today), isFalse);
    expect(txs.every((t) => !t.date.isAfter(today)), isTrue);
    expect(txs.every((t) => t.amount > 0), isTrue);
    int inMonth(int m) => txs.where((t) => t.date.month == m).length;
    expect(inMonth(9), greaterThan(40)); // a full month of everyday life
    expect(inMonth(10), greaterThan(40));
    expect(inMonth(11), greaterThan(5)); // the first ten days of this month
    expect(txs.length, greaterThan(100));
    // Income and expenses in every month.
    for (final m in [9, 10, 11]) {
      final t = totalsOf(txs.where((x) => x.date.month == m).map((x) => TxRecord(
            id: x.id, type: x.type, date: x.date, amount: x.amount, accountId: x.accountId, toAccountId: x.toAccountId, feeMinor: x.feeMinor)));
      expect(t.income, greaterThan(0), reason: 'income in month $m');
      expect(t.expense, greaterThan(0), reason: 'expense in month $m');
    }
  });

  test('the same seed gives the same data, a different seed gives different amounts', () async {
    expect(await fingerprint(await seeded()), await fingerprint(await seeded()));
    expect(await fingerprint(await seeded()), isNot(await fingerprint(await seeded(seed: 7))));
  });

  test('running it again replaces the data instead of adding to it', () async {
    final db = await seeded();
    final first = (await allTx(db)).length;
    await seedSampleData(db, today: today);
    expect((await allTx(db)).length, first);
    expect((await db.select(db.accounts).get()).length, 6);
    expect((await db.select(db.budgets).get()).length, 6);
    expect((await db.select(db.recurringRules).get()).length, 2);
    expect((await db.select(db.tags).get()).length, 3);
  });

  test('six accounts across the groups; the card and the loan are the liabilities, nothing else is overdrawn', () async {
    final db = await seeded();
    final accounts = await DriftAccountRepository(db).watchAccounts().first;
    final groups = {for (final g in await DriftAccountRepository(db).watchGroups().first) g.id: g};
    // Listed in group order: Cash, Accounts, Card, Savings, then Loan and Insurance.
    expect(accounts.map((a) => a.name), ['Wallet', 'Sample Bank', 'E-Wallet', 'Sample Card', 'Sample Savings', 'Personal loan']);
    for (final a in accounts) {
      if (groups[a.groupId]!.kind == AccountKind.card) {
        expect(a.balance, lessThanOrEqualTo(0), reason: 'the card is a debt');
        expect(-a.balance, lessThan(a.creditLimit!), reason: 'within its limit');
      } else if (groups[a.groupId]!.name == 'Loan and Insurance') {
        expect(a.balance, lessThan(0), reason: 'the loan is still owed');
        expect(a.balance, greaterThan(a.openingBalance), reason: 'but repayments have brought it down');
      } else {
        expect(a.balance, greaterThan(0), reason: '${a.name} is not overdrawn');
      }
    }
    final totals = summarise(accounts);
    expect(totals.liabilities, lessThan(0), reason: 'the Accounts tab has liabilities to show');
    expect(totals.liabilities, accounts.where((a) => a.balance < 0).fold<int>(0, (sum, a) => sum + a.balance), reason: 'the card and the loan');
    final card = accounts.firstWhere((a) => a.name == 'Sample Card');
    expect((card.statementDay, card.paymentDueDay, card.creditLimit), (20, 10, 6000000));
    final billing = computeCardBilling(account: card, txs: await DriftTransactionRepository(db, FakeAttachmentFiles()).watchAll().first, today: today);
    expect(billing.outstanding, greaterThanOrEqualTo(0));
    expect(billing.utilization, isNotNull);
  });

  test('no ordinary account is ever overdrawn along the way, and the card never passes its limit', () async {
    final db = await seeded();
    final accounts = await DriftAccountRepository(db).watchAccounts().first;
    final groups = {for (final g in await DriftAccountRepository(db).watchGroups().first) g.id: g};
    final txs = [
      for (final t in await allTx(db))
        TxRecord(id: t.id, type: t.type, date: t.date, amount: t.amount, accountId: t.accountId, toAccountId: t.toAccountId, feeMinor: t.feeMinor),
    ];
    for (final a in accounts) {
      final isCard = groups[a.groupId]!.kind == AccountKind.card;
      final isLoan = groups[a.groupId]!.name == 'Loan and Insurance';
      var lowest = a.openingBalance;
      var highest = a.openingBalance;
      for (final b in runningBalances(a.openingBalance, txs.where((t) => t.accountId == a.id || t.toAccountId == a.id).toList(), a.id)) {
        if (b < lowest) lowest = b;
        if (b > highest) highest = b;
      }
      if (isLoan) {
        expect(highest, lessThanOrEqualTo(0), reason: 'repayments never overpay the loan');
      } else if (isCard) {
        expect(-lowest, lessThan(a.creditLimit!), reason: '${a.name} stays within its limit');
      } else {
        expect(lowest, greaterThanOrEqualTo(0), reason: '${a.name} is never overdrawn (lowest ${lowest / 100})');
      }
    }
  });

  test('income covers spending overall; September is healthy and the October trip makes that month tight', () async {
    final db = await seeded();
    final all = [
      for (final t in await allTx(db))
        TxRecord(id: t.id, type: t.type, date: t.date, amount: t.amount, accountId: t.accountId, toAccountId: t.toAccountId, feeMinor: t.feeMinor),
    ];
    final sep = totalsOf(all.where((x) => x.date.month == 9));
    expect(sep.expense / sep.income, lessThan(0.9), reason: 'September saves money');
    final oct = totalsOf(all.where((x) => x.date.month == 10));
    expect(oct.expense / oct.income, greaterThan(0.9), reason: 'the weekend trip makes October tight');
    expect(totalsOf(all).net, greaterThan(0), reason: 'and the three months together are in the black');
  });

  test('salary, rent and the card payment come round every month', () async {
    final db = await seeded();
    final txs = await allTx(db);
    List<DateTime> datesOf(String note) => txs.where((t) => t.note == note).map((t) => t.date).toList();
    expect(datesOf('Monthly pay'), [DateTime(2026, 9, 5), DateTime(2026, 10, 5), DateTime(2026, 11, 5)]);
    expect(datesOf('Rent'), [DateTime(2026, 9, 1), DateTime(2026, 10, 1), DateTime(2026, 11, 1)]);
    expect(datesOf('Card payment'), [DateTime(2026, 10, 10), DateTime(2026, 11, 10)]);
    expect(datesOf('Phone plan'), [DateTime(2026, 9, 12), DateTime(2026, 10, 12)]); // the 12th of November is still ahead
  });

  test('transfers: top ups and cash withdrawals carry a fee, savings and card payments do not', () async {
    final db = await seeded();
    final transfers = (await allTx(db)).where((t) => t.type == TxType.transfer).toList();
    for (final t in transfers) {
      expect(t.toAccountId, isNotNull);
      expect(t.toAccountId, isNot(t.accountId));
    }
    expect(transfers.where((t) => t.note == 'Top up').every((t) => t.feeMinor == 1500), isTrue);
    expect(transfers.where((t) => t.note == 'ATM cash').every((t) => t.feeMinor == 1800), isTrue);
    expect(transfers.where((t) => t.note == 'Savings' || t.note == 'Card payment').every((t) => t.feeMinor == 0), isTrue);
    expect(transfers.where((t) => t.feeMinor > 0).length, greaterThan(8));
  });

  test('the repeat rent and the installment plan are set up so the engine carries on after today', () async {
    final db = await seeded();
    final rules = await DriftRecurringRepository(db).watchAll().first;
    final rent = rules.firstWhere((r) => r.note == 'Rent');
    expect((rent.occurrences, rent.nextDate, rent.installmentsTotal, rent.paused), (3, DateTime(2026, 12, 1), null, false));
    final phone = rules.firstWhere((r) => r.note == 'Phone plan');
    expect((phone.occurrences, phone.nextDate, phone.installmentsTotal), (2, DateTime(2026, 11, 12), 12));
    expect(phone.isFinished, isFalse);
    // Their transactions are linked, so they open as repeats.
    final linked = (await allTx(db)).where((t) => t.recurringRuleId != null).length;
    expect(linked, 5); // 3 rent + 2 phone

    final repo = DriftRecurringRepository(db);
    expect(await repo.generateDue(today), 0); // nothing is due yet: no duplicates
    expect(await repo.generateDue(DateTime(2026, 11, 12)), 1); // the phone plan comes due
    expect(await repo.generateDue(DateTime(2026, 12, 12)), 2); // rent on 1 Dec and the plan on 12 Dec
  });

  test('every feature has something to show: subcategories, tags, descriptions, bookmarks, uncategorised, budgets', () async {
    final db = await seeded();
    final cats = await db.select(db.categories).get();
    for (final (child, parent) in [('Groceries', 'Food'), ('Dining out', 'Food'), ('Fuel', 'Transport'), ('Streaming', 'Entertainment')]) {
      final c = cats.firstWhere((x) => x.name == child);
      expect(cats.firstWhere((x) => x.id == c.parentId).name, parent);
    }
    final txs = await allTx(db);
    expect(txs.where((t) => t.bookmarked).length, greaterThanOrEqualTo(2));
    expect(txs.where((t) => (t.description ?? '').isNotEmpty).length, greaterThanOrEqualTo(3));
    expect(txs.where((t) => t.type == TxType.expense && t.categoryId == null).length, greaterThan(0));
    expect(txs.where((t) => t.note == 'Groceries').length, greaterThan(8)); // weekly
    final tagged = await db.select(db.transactionTags).get();
    final tagNames = {for (final t in await db.select(db.tags).get()) t.id: t.name};
    expect(tagged.map((x) => tagNames[x.tagId]).toSet(), {'Work', 'Family', 'Trip'});

    final budgets = await db.select(db.budgets).get();
    expect(budgets.where((b) => b.categoryId == null).single.amount, 3000000); // overall
    expect(budgets.where((b) => b.categoryId != null).length, 5);
  });

  test('the repeated notes give the note suggestions and the Note view something to group', () async {
    final db = await seeded();
    final notes = <String, int>{};
    for (final t in await allTx(db)) {
      if ((t.note ?? '').isNotEmpty) notes[t.note!] = (notes[t.note!] ?? 0) + 1;
    }
    expect(notes['Lunch'], greaterThan(20));
    expect(notes['Commute'], greaterThan(20));
    expect(notes['Coffee'], greaterThan(5));
  });

  test('the dates adapt to when it is run', () async {
    // Early in the year: the September it starts from is last year's.
    final jan = await seeded(on: DateTime(2027, 1, 15));
    final janTx = await allTx(jan);
    expect(janTx.first.date, DateTime(2026, 9, 1));
    expect(janTx.last.date.isAfter(DateTime(2027, 1, 15)), isFalse);
    expect(janTx.length, greaterThan((await allTx(await seeded())).length)); // a longer stretch has more

    // On the very first day it still works.
    final sep1 = await seeded(on: DateTime(2026, 9, 1));
    final sepTx = await allTx(sep1);
    expect(sepTx.every((t) => t.date == DateTime(2026, 9, 1)), isTrue);
    expect(sepTx.any((t) => t.note == 'Rent'), isTrue);
  });
}
