import 'package:drift/drift.dart' show Value;
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:wais/core/db/database.dart';
import 'package:wais/core/db/drift_repositories.dart';
import 'package:wais/core/db/repositories.dart';
import 'package:wais/core/db/tables.dart';
import 'package:wais/core/utils/loan.dart';
import 'package:wais/core/utils/plans.dart';

import 'helpers/fake_attachment_files.dart';

void main() {
  late AppDatabase db;
  late DriftPlanRepository plans;
  late DriftAccountRepository accounts;
  late DriftTransactionRepository txs;
  late int wallet;

  setUp(() async {
    db = AppDatabase(NativeDatabase.memory());
    plans = DriftPlanRepository(db);
    accounts = DriftAccountRepository(db);
    txs = DriftTransactionRepository(db, FakeAttachmentFiles());
    final group = (await db.select(db.accountGroups).get()).first.id;
    wallet = await accounts.addAccount(AccountDraft(groupId: group, name: 'Wallet', openingBalance: 100000));
  });
  tearDown(() => db.close());

  Future<int> balanceOf(int id) async => (await accounts.watchAccounts().first).firstWhere((a) => a.id == id).balance;

  LoanDraft borrowed({int fee = 0, bool existing = false, int paid = 0, InterestType type = InterestType.flat, double rate = 12}) => LoanDraft(
        kind: PlanKind.loanBorrowed, name: 'Car loan', principal: 120000, terms: 12, frequency: PlanFrequency.monthly,
        firstDueDate: DateTime(2026, 1, 15), interestType: type, annualRate: rate, upfrontFee: fee,
        existing: existing, paidCount: paid, releaseAccountId: wallet, releaseDate: DateTime(2026, 1, 1),
      );

  test('a new borrowed loan makes its account, the schedule and the release', () async {
    final id = await plans.createLoan(borrowed(fee: 2000, type: InterestType.none));
    final plan = (await plans.watchAll().first).single;
    expect(plan.id, id);
    final entries = await plans.watchEntries().first;
    expect(entries, hasLength(12));
    expect(entries.every((e) => !e.paid), isTrue);
    // The wallet gets the principal less the fee, and the loan account owes the whole principal.
    expect(await balanceOf(wallet), 100000 + 118000);
    expect(await balanceOf(plan.accountId!), -120000);
  });

  test('paying a step moves principal to the loan account and books the interest as an expense', () async {
    await plans.createLoan(borrowed());
    final plan = (await plans.watchAll().first).single;
    final first = (await plans.watchEntries().first).first;
    expect(first.interestPart, 1200); // 12% of 1,200.00 a year over 12 months = 144.00, 12.00 a month
    await plans.payEntry(first.id, accountId: wallet, date: DateTime(2026, 1, 15));

    expect(await balanceOf(plan.accountId!), -120000 + first.principalPart);
    expect(await balanceOf(wallet), 100000 + 120000 - first.amount);
    final paid = (await plans.watchEntries().first).first;
    expect(paid.paid, isTrue);
    final interestTx = (await db.select(db.transactions).get()).where((t) => t.type == TxType.expense).single;
    expect(interestTx.amount, 1200);
    final cat = await (db.select(db.categories)..where((c) => c.id.equals(interestTx.categoryId!))).getSingle();
    expect(cat.name, 'Loan interest');

    // Paying again does nothing.
    await plans.payEntry(first.id, accountId: wallet, date: DateTime(2026, 1, 16));
    expect((await db.select(db.transactions).get()).length, 3); // release, principal, interest
  });

  test('undoing a payment deletes what it posted and the step is due again', () async {
    await plans.createLoan(borrowed());
    final plan = (await plans.watchAll().first).single;
    final first = (await plans.watchEntries().first).first;
    await plans.payEntry(first.id, accountId: wallet, date: DateTime(2026, 1, 15));
    await plans.undoEntry(first.id);
    expect((await plans.watchEntries().first).first.paid, isFalse);
    expect(await balanceOf(plan.accountId!), -120000);
    expect((await db.select(db.transactions).get()).length, 1); // only the release
  });

  test('deleting the payment from the journal puts the step back and removes its interest too', () async {
    await plans.createLoan(borrowed());
    final first = (await plans.watchEntries().first).first;
    await plans.payEntry(first.id, accountId: wallet, date: DateTime(2026, 1, 15));
    final entry = await (db.select(db.planEntries)..where((e) => e.id.equals(first.id))).getSingle();
    await txs.delete(entry.transactionId!);
    expect((await plans.watchEntries().first).first.paid, isFalse);
    expect((await db.select(db.transactions).get()).length, 1);
  });

  test('deleting only the interest transaction keeps the step paid', () async {
    await plans.createLoan(borrowed());
    final first = (await plans.watchEntries().first).first;
    await plans.payEntry(first.id, accountId: wallet, date: DateTime(2026, 1, 15));
    final entry = await (db.select(db.planEntries)..where((e) => e.id.equals(first.id))).getSingle();
    await txs.delete(entry.interestTransactionId!);
    expect((await plans.watchEntries().first).first.paid, isTrue);
  });

  test('an existing loan posts nothing: paid steps are marked and the account starts at what is left', () async {
    await plans.createLoan(borrowed(existing: true, paid: 4, type: InterestType.none));
    final plan = (await plans.watchAll().first).single;
    final entries = await plans.watchEntries().first;
    expect(entries.where((e) => e.paid), hasLength(4));
    expect(await db.select(db.transactions).get(), isEmpty);
    expect(await balanceOf(plan.accountId!), -80000);
    expect(await balanceOf(wallet), 100000);
  });

  test('an extra payment comes off the end of the schedule', () async {
    await plans.createLoan(borrowed(type: InterestType.none)); // 12 steps of 10,000
    final plan = (await plans.watchAll().first).single;
    await plans.payExtra(plan.id, amount: 25000, accountId: wallet, date: DateTime(2026, 2, 1));
    final entries = await plans.watchEntries().first;
    final steps = entries.where((e) => e.kind == PlanEntryKind.instalment).toList();
    expect(steps, hasLength(10)); // two 10,000 steps gone, the third cut to 5,000
    expect(steps.last.principalPart, 5000);
    expect(steps.last.amount, 5000);
    expect(entries.where((e) => e.kind == PlanEntryKind.extra).single.paid, isTrue);
    expect(await balanceOf(plan.accountId!), -120000 + 25000);
    expect(steps.fold<int>(0, (s, e) => s + e.principalPart), 120000 - 25000);
  });

  test('an extra payment is capped at what is still owed', () async {
    await plans.createLoan(borrowed(type: InterestType.none));
    final plan = (await plans.watchAll().first).single;
    await plans.payExtra(plan.id, amount: 999999, accountId: wallet, date: DateTime(2026, 2, 1));
    expect(await balanceOf(plan.accountId!), 0);
    expect((await plans.watchEntries().first).where((e) => e.kind == PlanEntryKind.instalment), isEmpty);
  });

  group('adopting an account from before plans', () {
    Future<int> oldLoan({int balance = -90000}) async {
      final group = await db.into(db.accountGroups).insert(AccountGroupsCompanion.insert(name: 'Loan and Insurance', kind: AccountKind.asset, sortOrder: const Value(50)));
      return db.into(db.accounts).insert(AccountsCompanion.insert(groupId: group, name: 'Old car loan', openingBalance: Value(balance)));
    }

    LoanDraft terms(int accountId, {int paid = 3}) => LoanDraft(
          kind: PlanKind.loanBorrowed, name: 'Car loan', principal: 120000, terms: 12, frequency: PlanFrequency.monthly,
          firstDueDate: DateTime(2026, 1, 15), adoptAccountId: accountId, paidCount: paid,
        );

    test('the account becomes the plan account: same balance, nothing posted, no second account', () async {
      final old = await oldLoan(); // 900.00 still owed
      final before = (await db.select(db.accounts).get()).length;
      final planId = await plans.createLoan(terms(old));

      final plan = (await plans.watchAll().first).single;
      expect(plan.id, planId);
      expect(plan.accountId, old);
      expect((await db.select(db.accounts).get()).length, before);
      expect(await db.select(db.transactions).get(), isEmpty);
      expect(await balanceOf(old), -90000);
      final acc = await (db.select(db.accounts)..where((a) => a.id.equals(old))).getSingle();
      expect(acc.name, 'Old car loan'); // its name and history are untouched
      final group = await (db.select(db.accountGroups)..where((g) => g.id.equals(acc.groupId))).getSingle();
      expect(group.name, 'Plans');

      final entries = await plans.watchEntries().first;
      expect(entries.where((e) => e.paid), hasLength(3));
      expect(entries.where((e) => !e.paid).fold<int>(0, (s, e) => s + e.principalPart), 90000); // the schedule agrees with the account
    });

    test('the next instalment can then be paid from the plan', () async {
      final old = await oldLoan();
      await plans.createLoan(terms(old));
      final next = (await plans.watchEntries().first).firstWhere((e) => !e.paid);
      await plans.payEntry(next.id, accountId: wallet, date: DateTime(2026, 4, 15));
      expect(await balanceOf(old), -90000 + next.principalPart);
      expect(await balanceOf(wallet), 100000 - next.amount);
    });

    test('an account that already has a plan cannot be taken again, nor one that is gone', () async {
      final old = await oldLoan();
      await plans.createLoan(terms(old));
      await expectLater(plans.createLoan(terms(old)), throwsArgumentError);
      await expectLater(plans.createLoan(terms(99999)), throwsArgumentError);
      expect(await plans.watchAll().first, hasLength(1));
    });

    test('deleting the plan leaves the account and its history', () async {
      final old = await oldLoan();
      final id = await plans.createLoan(terms(old));
      await plans.delete(id);
      expect((await db.select(db.accounts).get()).any((a) => a.id == old), isTrue);
    });
  });

  group('paying ahead and rebates', () {
    test('paying instalments ahead with a rebate takes the waived interest off what is paid', () async {
      await plans.createLoan(borrowed()); // 12 steps: 10,000 principal + 1,200 interest each
      final plan = (await plans.watchAll().first).single;
      await plans.payAhead(plan.id, count: 3, rebate: 1500, accountId: wallet, date: DateTime(2026, 1, 2));

      final entries = await plans.watchEntries().first;
      final steps = entries.where((e) => e.kind == PlanEntryKind.instalment).toList();
      expect(steps.where((e) => e.paid), hasLength(3));
      expect(entries.where((e) => e.kind == PlanEntryKind.rebate).fold<int>(0, (s, e) => s + e.amount), 1500);
      expect(await balanceOf(plan.accountId!), -120000 + 30000);
      expect(await balanceOf(wallet), 220000 - (3 * 11200 - 1500));
      final interest = (await db.select(db.transactions).get()).where((t) => t.type == TxType.expense).fold<int>(0, (s, t) => s + t.amount);
      expect(interest, 3600 - 1500);

      final summary = summarisePlan(plan: plan, entries: entries, accounts: await accounts.watchAccounts().first, today: DateTime(2026, 1, 2));
      expect(summary.totalInterest, 14400 - 1500); // the waived interest is not part of the cost any more
      expect(summary.paidCount, 3);
    });

    test('undoing one of those instalments takes its rebate back and leaves the others', () async {
      await plans.createLoan(borrowed());
      final plan = (await plans.watchAll().first).single;
      await plans.payAhead(plan.id, count: 3, rebate: 900, accountId: wallet, date: DateTime(2026, 1, 2)); // 300 each
      final first = (await plans.watchEntries().first).first;
      await plans.undoEntry(first.id);

      final entries = await plans.watchEntries().first;
      expect(entries.firstWhere((e) => e.id == first.id).paid, isFalse);
      expect(entries.where((e) => e.kind == PlanEntryKind.rebate).map((e) => e.amount), [300, 300]);
      expect(entries.where((e) => e.kind == PlanEntryKind.instalment && e.paid), hasLength(2));
    });

    test('paying everything off settles the loan; the rebate is capped at the interest', () async {
      await plans.createLoan(borrowed());
      final plan = (await plans.watchAll().first).single;
      await plans.payAhead(plan.id, count: 99, rebate: 999999, accountId: wallet, date: DateTime(2026, 1, 2));
      expect(await balanceOf(plan.accountId!), 0);
      expect(await balanceOf(wallet), 220000 - 120000); // principal only: all the interest was waived
      expect((await db.select(db.transactions).get()).where((t) => t.type == TxType.expense), isEmpty);
      final entries = await plans.watchEntries().first;
      expect(entries.where((e) => e.kind == PlanEntryKind.instalment).every((e) => e.paid), isTrue);
      expect(entries.where((e) => e.kind == PlanEntryKind.rebate).fold<int>(0, (s, e) => s + e.amount), 14400);
    });

    test('with no rebate it is the same as paying each instalment', () async {
      await plans.createLoan(borrowed());
      final plan = (await plans.watchAll().first).single;
      await plans.payAhead(plan.id, count: 2, rebate: 0, accountId: wallet, date: DateTime(2026, 1, 2));
      expect(await balanceOf(wallet), 220000 - 2 * 11200);
      expect((await plans.watchEntries().first).where((e) => e.kind == PlanEntryKind.rebate), isEmpty);
    });

    test('on a loan you gave, the rebate is interest you give up', () async {
      await plans.createLoan(LoanDraft(
        kind: PlanKind.loanLent, name: 'Lent to Ana', principal: 60000, terms: 6, frequency: PlanFrequency.monthly,
        firstDueDate: DateTime(2026, 2, 1), interestType: InterestType.flat, annualRate: 10,
        releaseAccountId: wallet, releaseDate: DateTime(2026, 1, 1),
      )); // 6 steps: 10,000 + 500
      final plan = (await plans.watchAll().first).single;
      await plans.payAhead(plan.id, count: 6, rebate: 1000, accountId: wallet, date: DateTime(2026, 1, 10));
      expect(await balanceOf(plan.accountId!), 0);
      expect(await balanceOf(wallet), 40000 + 60000 + 3000 - 1000);
      expect((await db.select(db.transactions).get()).where((t) => t.type == TxType.income).fold<int>(0, (s, t) => s + t.amount), 2000);
    });

    test('the rebate is spread by interest and always adds up', () {
      expect(allocateRebate([1200, 1200, 1200], 1000), [333, 333, 334]);
      expect(allocateRebate([1200, 0, 600], 5000), [1200, 0, 600]); // capped at the total
      expect(allocateRebate([100, 100], -5), [0, 0]);
      expect(allocateRebate([0, 0], 10), [0, 0]);
    });

    test('the quote counts only interest on instalments not yet due', () async {
      await plans.createLoan(borrowed());
      final unpaid = (await plans.watchEntries().first).where((e) => e.kind == PlanEntryKind.instalment).toList();
      final q = quoteAhead(unpaid, 3, DateTime(2026, 2, 20)); // due 15 Jan, 15 Feb, 15 Mar
      expect(q.count, 3);
      expect((q.principal, q.interest, q.scheduled), (30000, 3600, 33600));
      expect(q.unearned, 1200); // only the 15 March one is still ahead
    });
  });

  test('a loan you gave runs the other way, and interest received is income', () async {
    await plans.createLoan(LoanDraft(
      kind: PlanKind.loanLent, name: 'Lent to Ana', principal: 60000, terms: 6, frequency: PlanFrequency.monthly,
      firstDueDate: DateTime(2026, 2, 1), interestType: InterestType.flat, annualRate: 10,
      releaseAccountId: wallet, releaseDate: DateTime(2026, 1, 1),
    ));
    final plan = (await plans.watchAll().first).single;
    expect(await balanceOf(plan.accountId!), 60000);
    expect(await balanceOf(wallet), 40000);
    final first = (await plans.watchEntries().first).first;
    await plans.payEntry(first.id, accountId: wallet, date: DateTime(2026, 2, 1));
    expect(await balanceOf(plan.accountId!), 60000 - first.principalPart);
    expect(await balanceOf(wallet), 40000 + first.amount);
    expect((await db.select(db.transactions).get()).where((t) => t.type == TxType.income).single.amount, first.interestPart);
  });

  test('deleting a plan keeps its account and transactions; deleting its account removes the plan', () async {
    await plans.createLoan(borrowed());
    final plan = (await plans.watchAll().first).single;
    await plans.delete(plan.id);
    expect(await plans.watchAll().first, isEmpty);
    expect(await plans.watchEntries().first, isEmpty);
    expect(await balanceOf(plan.accountId!), -120000);

    await plans.createLoan(borrowed());
    final again = (await plans.watchAll().first).single;
    await accounts.deleteAccount(again.accountId!);
    expect(await plans.watchAll().first, isEmpty);
  });

  test('deleting the account a step was paid from puts the step back', () async {
    await plans.createLoan(borrowed());
    final first = (await plans.watchEntries().first).first;
    await plans.payEntry(first.id, accountId: wallet, date: DateTime(2026, 1, 15));
    await accounts.deleteAccount(wallet);
    expect((await plans.watchEntries().first).first.paid, isFalse);
  });

  test('every plan account goes in the Plans group, not the retired loan group', () async {
    await plans.createLoan(borrowed());
    final plan = (await plans.watchAll().first).single;
    final acc = await (db.select(db.accounts)..where((a) => a.id.equals(plan.accountId!))).getSingle();
    final group = await (db.select(db.accountGroups)..where((g) => g.id.equals(acc.groupId))).getSingle();
    expect(group.name, 'Plans');
    expect((await db.select(db.accountGroups).get()).map((g) => g.name), isNot(contains('Loan and Insurance')));
  });

  group('savings circles', () {
    CircleDraft circle({int turn = 2, bool organiser = false, bool existing = false, int done = 0, bool receiverPays = true, Map<int, String> names = const {}}) => CircleDraft(
          name: 'Office paluwagan', members: 4, contribution: 10000, frequency: PlanFrequency.monthly,
          firstDate: DateTime(2026, 1, 15), myTurn: turn, isOrganiser: organiser, memberNames: names,
          existing: existing, doneRounds: done, receiverPays: receiverPays,
        );

    test('a circle makes its account in Plans, a contribution per round and the pot on your turn', () async {
      await plans.createCircle(circle());
      final plan = (await plans.watchAll().first).single;
      expect(plan.kind, PlanKind.circle);
      expect(plan.myTurn, 2);
      final entries = await plans.watchEntries().first;
      expect(entries.where((e) => e.kind == PlanEntryKind.contribution), hasLength(4));
      final payout = entries.singleWhere((e) => e.kind == PlanEntryKind.payout);
      expect((payout.seq, payout.amount), (2, 40000));
      expect(await db.select(db.transactions).get(), isEmpty);
      final acc = await (db.select(db.accounts)..where((a) => a.id.equals(plan.accountId!))).getSingle();
      expect((await (db.select(db.accountGroups)..where((g) => g.id.equals(acc.groupId))).getSingle()).name, 'Plans');
    });

    test('contributions move money into the circle account and the pot comes out of it', () async {
      await plans.createCircle(circle());
      final plan = (await plans.watchAll().first).single;
      final entries = await plans.watchEntries().first;
      final c1 = entries.firstWhere((e) => e.kind == PlanEntryKind.contribution && e.seq == 1);
      final c2 = entries.firstWhere((e) => e.kind == PlanEntryKind.contribution && e.seq == 2);
      final pot = entries.firstWhere((e) => e.kind == PlanEntryKind.payout);
      await plans.payEntry(c1.id, accountId: wallet, date: DateTime(2026, 1, 15));
      await plans.payEntry(c2.id, accountId: wallet, date: DateTime(2026, 2, 15));
      expect(await balanceOf(plan.accountId!), 20000);
      await plans.payEntry(pot.id, accountId: wallet, date: DateTime(2026, 2, 15));
      expect(await balanceOf(plan.accountId!), 20000 - 40000); // took the pot, still owes the later rounds
      expect(await balanceOf(wallet), 100000 - 20000 + 40000);
    });

    test('over a whole cycle you are out of pocket nothing and the circle account is back to zero', () async {
      await plans.createCircle(circle(turn: 1));
      final plan = (await plans.watchAll().first).single;
      for (final e in await plans.watchEntries().first) {
        await plans.payEntry(e.id, accountId: wallet, date: DateTime(2026, 1, 15));
      }
      expect(await balanceOf(plan.accountId!), 0);
      expect(await balanceOf(wallet), 100000 - 4 * 10000 + 40000);
    });

    test('when the receiver does not pay, their own round has no contribution', () async {
      await plans.createCircle(circle(receiverPays: false));
      final entries = await plans.watchEntries().first;
      expect(entries.where((e) => e.kind == PlanEntryKind.contribution), hasLength(3));
      expect(entries.singleWhere((e) => e.kind == PlanEntryKind.payout).amount, 30000);
    });

    test('a circle that is already running starts from where you are, and posts nothing', () async {
      await plans.createCircle(circle(turn: 2, existing: true, done: 3));
      final plan = (await plans.watchAll().first).single;
      // Put in 3 x 100.00, took the 400.00 pot in round 2.
      expect(await balanceOf(plan.accountId!), 30000 - 40000);
      final entries = await plans.watchEntries().first;
      expect(entries.where((e) => e.paid && e.kind == PlanEntryKind.contribution), hasLength(3));
      expect(entries.firstWhere((e) => e.kind == PlanEntryKind.payout).paid, isTrue);
      expect(await db.select(db.transactions).get(), isEmpty);
    });

    test('a circle you run keeps a line for every other member in every round', () async {
      await plans.createCircle(circle(organiser: true, names: {1: 'Ana', 3: 'Ben'}));
      final members = await plans.watchMembers().first;
      expect(members.map((m) => (m.turn, m.name)), [(1, 'Ana'), (3, 'Ben'), (4, 'Member 4')]);
      final due = (await plans.watchEntries().first).where((e) => e.kind == PlanEntryKind.memberDue).toList();
      expect(due, hasLength(12)); // 3 members x 4 rounds
      expect(due.every((e) => e.amount == 10000 && e.memberId != null), isTrue);
    });

    test('marking a member paid posts nothing; covering one posts your money in and they owe you', () async {
      await plans.createCircle(circle(organiser: true, names: {1: 'Ana'}));
      final plan = (await plans.watchAll().first).single;
      final due = (await plans.watchEntries().first).where((e) => e.kind == PlanEntryKind.memberDue && e.seq == 1).toList();
      await plans.markMemberPaid(due[0].id, date: DateTime(2026, 1, 15));
      expect(await db.select(db.transactions).get(), isEmpty);
      expect((await plans.watchEntries().first).firstWhere((e) => e.id == due[0].id).paid, isTrue);

      await plans.coverMember(due[1].id, accountId: wallet, date: DateTime(2026, 1, 15));
      expect(await balanceOf(wallet), 100000 - 10000);
      expect(await balanceOf(plan.accountId!), 10000);
      var e1 = (await plans.watchEntries().first).firstWhere((e) => e.id == due[1].id);
      expect((e1.covered, e1.paid), (true, false));

      await plans.repayMember(due[1].id, accountId: wallet, date: DateTime(2026, 2, 1));
      expect(await balanceOf(wallet), 100000);
      expect(await balanceOf(plan.accountId!), 0);
      e1 = (await plans.watchEntries().first).firstWhere((e) => e.id == due[1].id);
      expect((e1.covered, e1.paid), (true, true));
    });

    test('undo steps a member back one stage: repaid to covered, covered to waiting', () async {
      await plans.createCircle(circle(organiser: true, names: {1: 'Ana'}));
      final plan = (await plans.watchAll().first).single;
      final id = (await plans.watchEntries().first).firstWhere((e) => e.kind == PlanEntryKind.memberDue).id;
      await plans.coverMember(id, accountId: wallet, date: DateTime(2026, 1, 15));
      await plans.repayMember(id, accountId: wallet, date: DateTime(2026, 2, 1));

      await plans.undoEntry(id);
      var e = (await plans.watchEntries().first).firstWhere((x) => x.id == id);
      expect((e.covered, e.paid), (true, false));
      expect(await balanceOf(plan.accountId!), 10000);

      await plans.undoEntry(id);
      e = (await plans.watchEntries().first).firstWhere((x) => x.id == id);
      expect((e.covered, e.paid), (false, false));
      expect(await balanceOf(plan.accountId!), 0);
      expect(await db.select(db.transactions).get(), isEmpty);
    });

    test('a paid-in-cash member can be undone, and deleting a cover from the journal frees the line', () async {
      await plans.createCircle(circle(organiser: true, names: {1: 'Ana'}));
      final due = (await plans.watchEntries().first).where((e) => e.kind == PlanEntryKind.memberDue).toList();
      await plans.markMemberPaid(due[0].id, date: DateTime(2026, 1, 15));
      await plans.undoEntry(due[0].id);
      expect((await plans.watchEntries().first).firstWhere((e) => e.id == due[0].id).paid, isFalse);

      await plans.coverMember(due[1].id, accountId: wallet, date: DateTime(2026, 1, 15));
      final tx = (await db.select(db.transactions).get()).single;
      await txs.delete(tx.id);
      final e = (await plans.watchEntries().first).firstWhere((x) => x.id == due[1].id);
      expect((e.covered, e.paid, e.transactionId), (false, false, null));
    });

    test('contributions can be undone like loan payments', () async {
      await plans.createCircle(circle());
      final plan = (await plans.watchAll().first).single;
      final c1 = (await plans.watchEntries().first).firstWhere((e) => e.kind == PlanEntryKind.contribution);
      await plans.payEntry(c1.id, accountId: wallet, date: DateTime(2026, 1, 15));
      await plans.undoEntry(c1.id);
      expect(await balanceOf(plan.accountId!), 0);
      expect((await plans.watchEntries().first).firstWhere((e) => e.id == c1.id).paid, isFalse);
    });

    test('deleting a circle removes its members too', () async {
      await plans.createCircle(circle(organiser: true));
      final plan = (await plans.watchAll().first).single;
      await plans.delete(plan.id);
      expect(await plans.watchMembers().first, isEmpty);
    });
  });

  group('coops', () {
    CoopDraft coop({int contribution = 0, int share = 0, int savings = 0, int bucket = PlanBucket.shareCapital}) => CoopDraft(
          name: 'Teachers coop', coopName: 'Teachers Multi-Purpose', contribution: contribution, contributionBucket: bucket,
          frequency: PlanFrequency.monthly, firstDate: DateTime(2026, 1, 31), openingShare: share, openingSavings: savings,
        );
    Future<PlanInfo> only() async => (await plans.watchAll().first).single;

    test('a membership starts from what you already hold and posts nothing', () async {
      await plans.createCoop(coop(share: 500000, savings: 120000));
      final plan = await only();
      expect(plan.kind, PlanKind.coop);
      expect(await balanceOf(plan.accountId!), 620000);
      expect(await db.select(db.transactions).get(), isEmpty);
      final acc = await (db.select(db.accounts)..where((a) => a.id.equals(plan.accountId!))).getSingle();
      expect((await (db.select(db.accountGroups)..where((g) => g.id.equals(acc.groupId))).getSingle()).name, 'Plans');
    });

    test('a regular contribution keeps three waiting and tops up as you pay, dated on from the last', () async {
      await plans.createCoop(coop(contribution: 20000));
      var entries = (await plans.watchEntries().first).where((e) => e.kind == PlanEntryKind.contribution).toList();
      expect(entries.map((e) => e.dueDate), [DateTime(2026, 1, 31), DateTime(2026, 2, 28), DateTime(2026, 3, 31)]);
      await plans.payEntry(entries.first.id, accountId: wallet, date: DateTime(2026, 1, 31));
      entries = (await plans.watchEntries().first).where((e) => e.kind == PlanEntryKind.contribution).toList();
      expect(entries.where((e) => !e.paid), hasLength(3));
      expect(entries.last.dueDate, DateTime(2026, 4, 30));
      final plan = await only();
      expect(await balanceOf(plan.accountId!), 20000);
      expect(await balanceOf(wallet), 100000 - 20000);
    });

    test('skipping a contribution drops it and keeps three waiting', () async {
      await plans.createCoop(coop(contribution: 20000));
      final first = (await plans.watchEntries().first).first;
      await plans.skipEntry(first.id);
      final entries = (await plans.watchEntries().first).where((e) => e.kind == PlanEntryKind.contribution).toList();
      expect(entries.any((e) => e.id == first.id), isFalse);
      expect(entries.where((e) => !e.paid), hasLength(3));
      expect(entries.map((e) => e.dueDate).toSet(), hasLength(entries.length)); // no date used twice
    });

    test('deposits and withdrawals move money and track the bucket; a withdrawal is capped', () async {
      await plans.createCoop(coop());
      final plan = await only();
      await plans.coopDeposit(plan.id, amount: 30000, bucket: PlanBucket.savings, accountId: wallet, date: DateTime(2026, 2, 1));
      expect(await balanceOf(plan.accountId!), 30000);
      await plans.coopWithdraw(plan.id, amount: 999999, bucket: PlanBucket.savings, accountId: wallet, date: DateTime(2026, 2, 2));
      expect(await balanceOf(plan.accountId!), 0);
      expect(await balanceOf(wallet), 100000);
      // Nothing in share capital: nothing to take.
      await plans.coopWithdraw(plan.id, amount: 100, bucket: PlanBucket.shareCapital, accountId: wallet, date: DateTime(2026, 2, 3));
      expect((await db.select(db.transactions).get()), hasLength(2));
    });

    test('a dividend kept in the coop is income into the coop account; paid out it is income to you', () async {
      await plans.createCoop(coop(share: 100000));
      final plan = await only();
      await plans.coopDividend(plan.id, amount: 8000, bucket: PlanBucket.shareCapital, date: DateTime(2026, 3, 1));
      expect(await balanceOf(plan.accountId!), 108000);
      expect(await balanceOf(wallet), 100000);
      await plans.coopDividend(plan.id, amount: 5000, bucket: PlanBucket.paidOut, accountId: wallet, date: DateTime(2026, 3, 1));
      expect(await balanceOf(plan.accountId!), 108000);
      expect(await balanceOf(wallet), 105000);
      final income = (await db.select(db.transactions).get()).where((t) => t.type == TxType.income).toList();
      expect(income, hasLength(2));
      final cat = await (db.select(db.categories)..where((c) => c.id.equals(income.first.categoryId!))).getSingle();
      expect(cat.name, 'Dividend');
      // A paid-out dividend with no account to land in is ignored.
      await plans.coopDividend(plan.id, amount: 1, bucket: PlanBucket.paidOut, date: DateTime(2026, 3, 2));
      expect((await db.select(db.transactions).get()), hasLength(2));
    });

    test('taking back a deposit removes its step; an opening balance cannot be taken back', () async {
      await plans.createCoop(coop(share: 50000));
      final plan = await only();
      await plans.coopDeposit(plan.id, amount: 10000, bucket: PlanBucket.savings, accountId: wallet, date: DateTime(2026, 2, 1));
      var entries = await plans.watchEntries().first;
      final deposit = entries.firstWhere((e) => e.kind == PlanEntryKind.deposit && e.bucket == PlanBucket.savings);
      await plans.undoEntry(deposit.id);
      entries = await plans.watchEntries().first;
      expect(entries.where((e) => e.bucket == PlanBucket.savings), isEmpty);
      expect(await balanceOf(plan.accountId!), 50000);
      final opening = entries.single;
      await plans.undoEntry(opening.id);
      expect(await plans.watchEntries().first, hasLength(1));
    });

    test('deleting the transaction from the journal removes the withdrawal step too', () async {
      await plans.createCoop(coop(savings: 40000));
      final plan = await only();
      await plans.coopWithdraw(plan.id, amount: 10000, bucket: PlanBucket.savings, accountId: wallet, date: DateTime(2026, 2, 1));
      await txs.delete((await db.select(db.transactions).get()).single.id);
      expect((await plans.watchEntries().first).where((e) => e.kind == PlanEntryKind.withdrawal), isEmpty);
    });

    test('a loan from a coop sends the capital build-up to the coop and the fee away, the rest to you', () async {
      await plans.createCoop(coop(share: 100000));
      final coopPlan = await only();
      await plans.createLoan(LoanDraft(
        kind: PlanKind.loanBorrowed, name: 'Coop loan', principal: 100000, terms: 10, frequency: PlanFrequency.monthly,
        firstDueDate: DateTime(2026, 2, 15), upfrontFee: 3000, capitalBuildUp: 5000, coopPlanId: coopPlan.id,
        releaseAccountId: wallet, releaseDate: DateTime(2026, 1, 15),
      ));
      final loan = (await plans.watchAll().first).firstWhere((p) => p.kind == PlanKind.loanBorrowed);
      expect(await balanceOf(loan.accountId!), -100000);
      expect(await balanceOf(wallet), 100000 + 100000 - 3000 - 5000);
      expect(await balanceOf(coopPlan.accountId!), 105000);
      final deposit = (await plans.watchEntries().first).firstWhere((e) => e.planId == coopPlan.id && e.kind == PlanEntryKind.deposit && e.transactionId != null);
      expect((deposit.amount, deposit.bucket), (5000, PlanBucket.shareCapital));
    });

    test('a build-up with no coop chosen is ignored', () async {
      await plans.createLoan(LoanDraft(
        kind: PlanKind.loanBorrowed, name: 'Plain loan', principal: 100000, terms: 10, frequency: PlanFrequency.monthly,
        firstDueDate: DateTime(2026, 2, 15), capitalBuildUp: 5000, releaseAccountId: wallet, releaseDate: DateTime(2026, 1, 15),
      ));
      expect(await balanceOf(wallet), 200000);
    });
  });
}
