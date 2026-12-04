import 'package:wais/core/db/database.dart';
import 'package:wais/core/db/drift_repositories.dart';
import 'package:wais/core/db/repositories.dart';
import 'package:wais/core/db/seed.dart';
import 'package:wais/core/db/tables.dart';
import 'package:wais/core/utils/balance.dart';
import 'package:wais/core/utils/account_summary.dart';
import 'package:wais/core/utils/card_billing.dart';
import 'package:wais/core/utils/goals.dart';
import 'package:wais/core/utils/tx_aggregates.dart';
import 'package:drift/drift.dart' show OrderingTerm;
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';

import 'helpers/fake_attachment_files.dart';

final today = DateTime(2026, 11, 12);

Future<AppDatabase> seeded({DateTime? on, int seed = 2026}) async {
  final db = AppDatabase(NativeDatabase.memory());
  addTearDown(db.close);
  await seedSampleData(db, today: on ?? today, seed: seed);
  return db;
}

Future<List<Transaction>> allTx(AppDatabase db) => (db.select(db.transactions)..orderBy([(t) => OrderingTerm(expression: t.date), (t) => OrderingTerm(expression: t.id)])).get();

TxRecord record(Transaction t) =>
    TxRecord(id: t.id, type: t.type, date: t.date, amount: t.amount, accountId: t.accountId, toAccountId: t.toAccountId, feeMinor: t.feeMinor);

/// A comparable fingerprint of every transaction.
Future<List<String>> fingerprint(AppDatabase db) async => [
      for (final t in await allTx(db)) '${t.date}|${t.type.name}|${t.amount}|${t.accountId}|${t.toAccountId}|${t.categoryId}|${t.feeMinor}|${t.note}|${t.description}|${t.bookmarked}|${t.eventId}|${t.foreignCurrency}|${t.fxRate}',
    ];

void main() {
  test('it covers 1 January to today, month by month, and nothing is in the future', () async {
    final db = await seeded();
    final txs = await allTx(db);
    expect(txs.first.date, DateTime(2026, 1, 1)); // the rent
    expect(txs.every((t) => !t.date.isAfter(today)), isTrue);
    expect(txs.every((t) => t.amount > 0), isTrue);
    expect(txs.length, greaterThan(1300)); // a year of tracking everything
    int inMonth(int m) => txs.where((t) => t.date.month == m).length;
    for (var m = 1; m <= 10; m++) {
      expect(inMonth(m), greaterThan(100), reason: 'a full month of everyday life in month $m');
    }
    expect(inMonth(11), greaterThan(40)); // the first twelve days of this month
    // Income and expenses in every month, except income in November: pay days are the 5th and 20th.
    for (var m = 1; m <= 11; m++) {
      final t = totalsOf(txs.where((x) => x.date.month == m).map(record));
      expect(t.income, greaterThan(0), reason: 'income in month $m');
      expect(t.expense, greaterThan(0), reason: 'expense in month $m');
    }
  });

  test('it is granular: almost every day has entries, and most days have several', () async {
    final db = await seeded();
    final perDay = <DateTime, int>{};
    for (final t in await allTx(db)) {
      perDay[t.date] = (perDay[t.date] ?? 0) + 1;
    }
    final days = today.difference(DateTime(2026, 1, 1)).inDays + 1;
    expect(perDay.length / days, greaterThanOrEqualTo(0.95), reason: 'tracked on nearly every day');
    expect(perDay.values.where((n) => n >= 3).length / days, greaterThan(0.6), reason: 'several entries on most days');
    expect(perDay.values.reduce((a, b) => a > b ? a : b), lessThan(25), reason: 'no absurd days');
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
    expect((await db.select(db.accounts).get()).length, 6 + 4); // plus one account for each plan
    expect((await db.select(db.budgets).get()).length, 8);
    expect((await db.select(db.recurringRules).get()).length, 4);
    expect((await db.select(db.tags).get()).length, 6);
    expect((await db.select(db.events).get()).length, 4);
    expect((await db.select(db.eventItems).get()).length, 7 + 5 + 5 + 4);
    expect((await db.select(db.goals).get()).length, 2);
    expect((await db.select(db.plans).get()).map((p) => p.kind).toSet(), {PlanKind.loanBorrowed, PlanKind.loanLent, PlanKind.circle, PlanKind.coop});
  });

  test('the sample plans include a rebate on a loan paid ahead, and a loan you gave', () async {
    final db = await seeded();
    final entries = await db.select(db.planEntries).get();
    final rebates = entries.where((e) => e.kind == PlanEntryKind.rebate);
    expect(rebates.fold<int>(0, (s, e) => s + e.amount), 30000);
    expect(rebates, hasLength(2));
    final lent = (await db.select(db.plans).get()).firstWhere((p) => p.kind == PlanKind.loanLent);
    expect(entries.where((e) => e.planId == lent.id && e.paid), hasLength(2));
    // The old-style loan is left for the user to move onto a plan.
    final groups = await db.select(db.accountGroups).get();
    expect(groups.map((g) => g.name), contains('Loan and Insurance'));
  });

  test('one goal follows the Savings account and one is filled in by hand', () async {
    final db = await seeded();
    final goals = await DriftGoalRepository(db).watchAll().first;
    final accounts = await DriftAccountRepository(db).watchAccounts().first;
    final savings = accounts.firstWhere((a) => a.name == 'Sample Savings');
    final emergency = goals.firstWhere((g) => g.name == 'Emergency fund');
    final laptop = goals.firstWhere((g) => g.name == 'New laptop');
    expect(emergency.accountId, savings.id);
    expect(laptop.accountId, isNull);

    final contributions = await DriftGoalRepository(db).watchContributions().first;
    expect(contributions.where((c) => c.goalId == emergency.id), isEmpty); // nothing to add by hand
    expect(contributions.where((c) => c.goalId == laptop.id), isNotEmpty);

    final today = DateTime(2026, 11, 20);
    final linked = computeGoalProgress(goal: emergency, contributions: contributions, accounts: accounts, today: today);
    expect(linked.saved, savings.balance); // follows the account
    expect(linked.saved, greaterThan(0));
    expect(linked.reached, isFalse); // under way, not done
    final byHand = computeGoalProgress(goal: laptop, contributions: contributions, accounts: accounts, today: today);
    expect(byHand.saved, contributions.where((c) => c.goalId == laptop.id).fold<int>(0, (a, c) => a + c.amount));
  });

  test('six accounts across the groups; the card and the loan are the liabilities, nothing else is overdrawn', () async {
    final db = await seeded();
    final planAccounts = {for (final p in await db.select(db.plans).get()) p.accountId};
    final accounts = [for (final a in await DriftAccountRepository(db).watchAccounts().first) if (!planAccounts.contains(a.id)) a]; // the plans' own accounts are checked elsewhere
    final groups = {for (final g in await DriftAccountRepository(db).watchGroups().first) g.id: g};
    // Listed in group order: Cash, Accounts, Card, Savings, then Loan and Insurance.
    expect(accounts.map((a) => a.name), ['Wallet', 'Sample Bank', 'E-Wallet', 'Sample Card', 'Sample Savings', 'Personal loan']);
    for (final a in accounts) {
      if (groups[a.groupId]!.kind == AccountKind.card) {
        expect(a.balance, lessThan(0), reason: 'the card is a debt');
        expect(-a.balance, lessThan(a.creditLimit!), reason: 'within its limit');
      } else if (groups[a.groupId]!.name == 'Loan and Insurance') {
        expect(a.balance, lessThan(0), reason: 'the loan is still owed');
        expect(a.balance, greaterThan(a.openingBalance), reason: 'but repayments have brought it down');
      } else {
        expect(a.balance, greaterThanOrEqualTo(0), reason: '${a.name} is not overdrawn');
      }
    }
    final totals = summarise(accounts);
    expect(totals.liabilities, lessThan(0), reason: 'the Accounts tab has liabilities to show');
    expect(totals.liabilities, accounts.where((a) => a.balance < 0).fold<int>(0, (sum, a) => sum + a.balance), reason: 'the card and the loan');
    final card = accounts.firstWhere((a) => a.name == 'Sample Card');
    expect((card.statementDay, card.paymentDueDay, card.creditLimit), (20, 10, 12000000));
    final billing = computeCardBilling(account: card, txs: await DriftTransactionRepository(db, FakeAttachmentFiles()).watchAll().first, today: today);
    expect(billing.outstanding, greaterThanOrEqualTo(0));
    expect(billing.utilization, isNotNull);
  });

  test('no ordinary account is ever overdrawn along the way, and the card never passes its limit', () async {
    final db = await seeded();
    final planAccounts = {for (final p in await db.select(db.plans).get()) p.accountId};
    final accounts = [for (final a in await DriftAccountRepository(db).watchAccounts().first) if (!planAccounts.contains(a.id)) a];
    final groups = {for (final g in await DriftAccountRepository(db).watchGroups().first) g.id: g};
    final txs = [for (final t in await allTx(db)) record(t)];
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

  test('the year is in the black overall; the Singapore trip makes March tight and the bonuses lift June and October', () async {
    final db = await seeded();
    final all = [for (final t in await allTx(db)) record(t)];
    expect(totalsOf(all).net, greaterThan(0), reason: 'the year so far is in the black');
    ({int income, int expense}) month(int m) {
      final t = totalsOf(all.where((x) => x.date.month == m));
      return (income: t.income, expense: t.expense);
    }
    final mar = month(3);
    expect(mar.expense / mar.income, greaterThan(1), reason: 'the Singapore trip costs more than that month earns');
    for (final m in [2, 4, 9]) {
      expect(month(m).expense / month(m).income, lessThan(0.9), reason: 'an ordinary month saves money (month $m)');
    }
    expect(month(6).income, greaterThan(month(5).income + 1500000), reason: 'the mid-year bonus');
    expect(month(10).income, greaterThan(month(9).income + 1000000), reason: 'the performance bonus');
    expect(month(8).income, greaterThan(month(5).income), reason: 'a raise from July');
  });

  test('pay days, rent, the card payment and the phone plan come round every month', () async {
    final db = await seeded();
    final txs = await allTx(db);
    List<DateTime> datesOf(String note) => txs.where((t) => t.note == note).map((t) => t.date).toList();
    List<DateTime> monthly(int day, int from, int to) => [for (var m = from; m <= to; m++) DateTime(2026, m, day)];
    expect(datesOf('Pay (1st half)'), monthly(5, 1, 11));
    expect(datesOf('Pay (2nd half)'), monthly(20, 1, 10)); // the 20th of November is still ahead
    expect(datesOf('Rent'), monthly(1, 1, 11));
    expect(datesOf('Card payment'), monthly(10, 1, 11));
    expect(datesOf('Loan repayment'), monthly(15, 1, 10));
    expect(datesOf('Savings'), monthly(16, 1, 10));
    expect(datesOf('Phone plan'), monthly(12, 3, 11)); // today is the 12th, so November's is in
    expect(datesOf('Insurance premium'), [DateTime(2026, 1, 10), DateTime(2026, 4, 10), DateTime(2026, 7, 10), DateTime(2026, 10, 10)]);
    expect(datesOf('Savings interest'), [for (var m = 1; m <= 10; m++) DateTime(2026, m + 1, 0)]); // month ends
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
    expect(transfers.where((t) => const ['Savings', 'Card payment', 'Loan repayment', 'Trip fund'].contains(t.note)).every((t) => t.feeMinor == 0), isTrue);
    expect(transfers.where((t) => t.feeMinor > 0).length, greaterThan(30));
    expect(transfers.where((t) => t.note == 'Trip fund').single.date, DateTime(2026, 3, 12)); // savings back to the bank
  });

  test('the repeats are set up so the engine carries on after today, with nothing doubled up', () async {
    final db = await seeded();
    final rules = await DriftRecurringRepository(db).watchAll().first;
    RecurringInfo rule(String note) => rules.firstWhere((r) => r.note == note);
    expect(rules.length, 4);
    final rent = rule('Rent');
    expect((rent.occurrences, rent.nextDate, rent.installmentsTotal, rent.paused), (11, DateTime(2026, 12, 1), null, false));
    final phone = rule('Phone plan');
    expect((phone.occurrences, phone.nextDate, phone.installmentsTotal), (9, DateTime(2026, 12, 12), 12)); // 3 of 12 to go
    expect(phone.isFinished, isFalse);
    final netflix = rule('Netflix');
    expect((netflix.occurrences, netflix.nextDate), (10, DateTime(2026, 11, 20))); // the 20th of November is still ahead
    final gym = rule('Gym membership');
    expect((gym.occurrences, gym.nextDate), (10, DateTime(2026, 12, 7))); // the first Monday of each month, from February
    expect((gym.weekdayPattern?.nth, gym.weekdayPattern?.weekday), (1, DateTime.monday));
    // Their transactions are linked, so they open as repeats.
    final linked = (await allTx(db)).where((t) => t.recurringRuleId != null).length;
    expect(linked, 11 + 9 + 10 + 10);

    final repo = DriftRecurringRepository(db);
    expect(await repo.generateDue(today), 0); // nothing is due yet: no duplicates
    expect(await repo.generateDue(DateTime(2026, 11, 20)), 1); // Netflix
    expect(await repo.generateDue(DateTime(2026, 12, 12)), 3); // gym 7 Dec, rent 1 Dec, phone 12 Dec
  });

  test('every feature has something to show: subcategories, tags, bookmarks, uncategorised, budgets, and no hidden descriptions', () async {
    final db = await seeded();
    final cats = await db.select(db.categories).get();
    for (final (child, parent) in [
      ('Groceries', 'Food'), ('Dining out', 'Food'), ('Snacks & coffee', 'Food'), ('Fuel', 'Transport'), ('Commute', 'Transport'),
      ('Ride-hailing', 'Transport'), ('Utilities', 'Bills'), ('Internet & phone', 'Bills'), ('Insurance', 'Bills'), ('Streaming', 'Entertainment'),
      ('Outings', 'Entertainment'), ('Pharmacy', 'Health'), ('Medical', 'Health'), ('Gifts', 'Shopping'), ('Personal care', 'Shopping'),
      ('Rent', 'Home'), ('Household', 'Home'),
    ]) {
      final c = cats.firstWhere((x) => x.name == child);
      expect(cats.firstWhere((x) => x.id == c.parentId).name, parent);
    }
    final txs = await allTx(db);
    expect(txs.where((t) => t.bookmarked).length, greaterThanOrEqualTo(8));
    expect(txs.where((t) => (t.description ?? '').isNotEmpty), isEmpty); // the form has no description, so none are made up
    expect(txs.where((t) => t.type == TxType.expense && t.categoryId == null).length, greaterThan(5));
    expect(txs.where((t) => t.note == 'Groceries').length, greaterThan(35)); // weekly
    final tagged = await db.select(db.transactionTags).get();
    final tagNames = {for (final t in await db.select(db.tags).get()) t.id: t.name};
    expect(tagged.map((x) => tagNames[x.tagId]).toSet(), {'Work', 'Family', 'Trip', 'Birthday', 'Reimbursable', 'Date night'});
    // Work lunches get paid back in a later month.
    expect(txs.where((t) => t.note == 'Client lunch').length, greaterThan(2));
    expect(txs.where((t) => t.note == 'Expense reimbursement').length, greaterThan(2));

    final budgets = await db.select(db.budgets).get();
    expect(budgets.where((b) => b.categoryId == null).single.amount, 7500000); // overall
    expect(budgets.where((b) => b.categoryId != null).length, 7);
  });

  test('planned events have budget items and linked spending; Mum\'s party ran over on catering, Christmas is still ahead', () async {
    final db = await seeded();
    final events = await DriftEventRepository(db, FakeAttachmentFiles()).watchAll().first;
    expect(events.map((e) => e.name), ['Singapore trip', "Mum's 60th birthday", 'Baguio weekend', 'Christmas']); // soonest first
    expect(events.every((e) => e.excludeFromMonthly), isTrue);
    expect(events.firstWhere((e) => e.name == 'Christmas').startDate.isAfter(today), isTrue);

    final txs = await allTx(db);
    final items = await db.select(db.eventItems).get();
    Iterable<Transaction> linked(String event) => txs.where((t) => t.eventId == events.firstWhere((e) => e.name == event).id);
    for (final t in txs.where((t) => t.eventItemId != null)) {
      expect(t.eventId, isNotNull);
      expect(items.firstWhere((i) => i.id == t.eventItemId).eventId, t.eventId, reason: 'an item belongs to the same event');
      expect(t.type, TxType.expense);
    }
    expect(linked('Singapore trip').length, greaterThan(15));
    expect(linked('Baguio weekend').length, 5);
    expect(linked('Christmas').length, 3); // bought early; nothing is dated in the future
    expect(linked('Singapore trip').every((t) => t.date.isBefore(DateTime(2026, 3, 25))), isTrue);

    final mum = events.firstWhere((e) => e.name == "Mum's 60th birthday");
    final catering = items.firstWhere((i) => i.eventId == mum.id && i.name == 'Catering');
    final spentOnCatering = txs.where((t) => t.eventItemId == catering.id).fold<int>(0, (a, t) => a + t.amount);
    expect(spentOnCatering, greaterThan(catering.amount), reason: 'the caterer ended up over budget');
    final overall = linked("Mum's 60th birthday").fold<int>(0, (a, t) => a + t.amount);
    expect(overall, lessThan(items.where((i) => i.eventId == mum.id).fold<int>(0, (a, i) => a + i.amount)), reason: 'but the party as a whole was within budget');

    // The days away have trip spending and no office commute.
    for (final day in [DateTime(2026, 3, 21), DateTime(2026, 10, 18)]) {
      final notes = txs.where((t) => t.date == day).map((t) => t.note).toSet();
      expect(notes.contains('Commute'), isFalse, reason: 'away on $day');
      expect(txs.where((t) => t.date == day && t.eventId != null), isNotEmpty);
    }
  });

  test('payments in other currencies keep what was paid, the rate, and the pesos that resulted', () async {
    final db = await seeded();
    final txs = (await allTx(db)).where((t) => t.foreignCurrency != null).toList();
    expect({for (final t in txs) t.foreignCurrency}, {'SGD', 'USD', 'AUD'});
    for (final t in txs) {
      expect(t.foreignAmount, greaterThan(0));
      expect(t.fxRate, greaterThan(1));
      expect(t.amount, (t.foreignAmount! * t.fxRate!).round(), reason: '${t.note} on ${t.date}');
    }
    final sgd = txs.where((t) => t.foreignCurrency == 'SGD');
    expect(sgd.length, greaterThan(12));
    expect(sgd.every((t) => t.fxRate! > 41 && t.fxRate! < 45), isTrue, reason: 'around 43 pesos to the Singapore dollar');
    // The monthly cloud plan is billed in USD, so the rate moves a little from month to month.
    final cloud = txs.where((t) => t.note == 'Cloud storage').toList();
    expect(cloud.length, 10);
    expect(cloud.map((t) => t.fxRate).toSet().length, greaterThan(5));
    expect(txs.where((t) => t.note == 'Online order from Sydney').single.foreignCurrency, 'AUD');
  });

  test('the repeated notes give the note suggestions and the Note view something to group', () async {
    final db = await seeded();
    final notes = <String, int>{};
    for (final t in await allTx(db)) {
      if ((t.note ?? '').isNotEmpty) notes[t.note!] = (notes[t.note!] ?? 0) + 1;
    }
    expect(notes['Lunch'], greaterThan(150));
    expect(notes['Commute'], greaterThan(300));
    expect(notes['Coffee'], greaterThan(60));
    expect(notes['Market'], greaterThan(40));
  });

  test('the dates adapt to when it is run', () async {
    // Early in the year there is only a little history, all of it in that year.
    final jan = await seeded(on: DateTime(2027, 1, 15));
    final janTx = await allTx(jan);
    expect(janTx.first.date, DateTime(2027, 1, 1));
    expect(janTx.last.date.isAfter(DateTime(2027, 1, 15)), isFalse);
    expect(janTx.length, lessThan(100));
    expect(janTx.length, lessThan((await allTx(await seeded())).length));
    // Events are planned for that year, and none of their spending is dated yet.
    final events = await jan.select(jan.events).get();
    expect(events.every((e) => e.startDate.year == 2027), isTrue);

    // On the very first day it still works.
    final first = await allTx(await seeded(on: DateTime(2026, 1, 1)));
    expect(first.every((t) => t.date == DateTime(2026, 1, 1)), isTrue);
    expect(first.any((t) => t.note == 'Rent'), isTrue);

    // At the end of the year everything has happened, and the repeats roll into next year.
    final dec = await seeded(on: DateTime(2026, 12, 31));
    final decTx = await allTx(dec);
    expect(decTx.where((t) => t.note == 'Pay (2nd half)').length, 12);
    expect(decTx.where((t) => t.note == 'Phone plan').length, 10);
    final phone = (await DriftRecurringRepository(dec).watchAll().first).firstWhere((r) => r.note == 'Phone plan');
    expect(phone.nextDate, DateTime(2027, 1, 12));
  });
}
