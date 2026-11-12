import 'package:wais/core/db/database.dart';
import 'package:wais/core/db/drift_repositories.dart';
import 'package:wais/core/db/recurring_backfill.dart';
import 'package:wais/core/db/repositories.dart';
import 'package:wais/core/db/tables.dart';
import 'package:wais/core/utils/recurrence.dart';
import 'package:drift/drift.dart' show Value;
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';

import 'helpers/fake_attachment_files.dart';

void main() {
  late AppDatabase db;
  late DriftTransactionRepository txs;
  late DriftRecurringRepository rules;
  late int wallet, bank;

  setUp(() async {
    db = AppDatabase(NativeDatabase.memory());
    txs = DriftTransactionRepository(db, FakeAttachmentFiles());
    rules = DriftRecurringRepository(db);
    final accounts = DriftAccountRepository(db);
    final g = (await accounts.watchGroups().first).first;
    wallet = await accounts.addAccount(AccountDraft(groupId: g.id, name: 'Wallet'));
    bank = await accounts.addAccount(AccountDraft(groupId: g.id, name: 'Bank'));
  });
  tearDown(() => db.close());

  Future<int> start(DateTime date, Frequency f, {int? installments, TxType type = TxType.expense, int fee = 0, String? note}) => txs.add(TxDraft(
        type: type, date: date, amount: 5000, accountId: wallet, toAccountId: type == TxType.transfer ? bank : null,
        feeMinor: fee, note: note, recurrence: RecurrenceDraft(frequency: f, installments: installments),
      ));

  Future<List<TxRecord>> all() => txs.watchAll().first;

  group('first-Monday style repeats', () {
    test('rule stores the pattern and generates on that weekday', () async {
      const firstMon = WeekdayPattern(nth: 1, weekday: DateTime.monday);
      await txs.add(TxDraft(
        type: TxType.expense, date: DateTime(2026, 11, 2), amount: 5000, accountId: wallet,
        recurrence: const RecurrenceDraft(frequency: Frequency.monthly, weekdayPattern: firstMon),
      ));
      final rule = (await rules.watchAll().first).single;
      expect(rule.weekdayPattern, firstMon);
      expect(rule.nextDate, DateTime(2026, 12, 7));

      await rules.generateDue(DateTime(2027, 2, 10));
      final dates = (await all()).map((t) => t.date).toList()..sort();
      expect(dates, [DateTime(2026, 11, 2), DateTime(2026, 12, 7), DateTime(2027, 1, 4), DateTime(2027, 2, 1)]);
      expect(dates.every((d) => d.weekday == DateTime.monday), isTrue);
    });

    test('a daily repeat does not store a pattern', () async {
      await txs.add(TxDraft(
        type: TxType.expense, date: DateTime(2026, 11, 2), amount: 5000, accountId: wallet,
        recurrence: const RecurrenceDraft(frequency: Frequency.daily, weekdayPattern: WeekdayPattern(nth: 1, weekday: 1)),
      ));
      expect((await rules.watchAll().first).single.weekdayPattern, isNull);
    });
  });

  group('nextOccurrence with an anchor day', () {
    test('keeps coming back to the anchor day after a short month', () {
      var d = DateTime(2026, 1, 31);
      final seen = <DateTime>[];
      for (var i = 0; i < 4; i++) {
        d = nextOccurrence(d, Frequency.monthly, anchorDay: 31);
        seen.add(d);
      }
      expect(seen, [DateTime(2026, 2, 28), DateTime(2026, 3, 31), DateTime(2026, 4, 30), DateTime(2026, 5, 31)]);
      // Without the anchor it drifts to the 28th.
      expect(nextOccurrence(DateTime(2026, 2, 28), Frequency.monthly), DateTime(2026, 3, 28));
    });
    test('a 29 February series returns to the 29th in leap years', () {
      expect(nextOccurrence(DateTime(2028, 2, 29), Frequency.yearly, anchorDay: 29), DateTime(2029, 2, 28));
      expect(nextOccurrence(DateTime(2031, 2, 28), Frequency.yearly, anchorDay: 29), DateTime(2032, 2, 29));
    });
  });

  group('generateDue', () {
    test('a monthly series from the 31st makes each due month and then waits', () async {
      await start(DateTime(2026, 1, 31), Frequency.monthly, note: 'Rent');
      expect(await rules.generateDue(DateTime(2026, 2, 27)), 0); // nothing is due yet
      expect(await rules.generateDue(DateTime(2026, 3, 31)), 2); // 28 Feb and 31 Mar
      final made = (await all()).where((t) => t.recurringRuleId != null).map((t) => t.date).toList()..sort();
      expect(made, [DateTime(2026, 1, 31), DateTime(2026, 2, 28), DateTime(2026, 3, 31)]); // the first one plus two
      expect(await rules.generateDue(DateTime(2026, 3, 31)), 0); // a second run makes no duplicates
      final r = (await rules.watchAll().first).single;
      expect((r.nextDate, r.occurrences), (DateTime(2026, 4, 30), 3));
      expect((await all()).every((t) => t.note == 'Rent' && t.amount == 5000 && t.accountId == wallet), isTrue);
    });

    test('a transaction due today is made today', () async {
      await start(DateTime(2026, 1, 28), Frequency.monthly);
      expect(await rules.generateDue(DateTime(2026, 2, 28, 9, 30)), 1); // the time of day does not matter
    });

    test('catches up on every missed period', () async {
      await start(DateTime(2026, 1, 1), Frequency.weekly);
      expect(await rules.generateDue(DateTime(2026, 2, 1)), 4); // 8, 15, 22, 29 Jan
    });

    test('an installment plan stops after its last payment', () async {
      await start(DateTime(2026, 1, 1), Frequency.weekly, installments: 3);
      expect(await rules.generateDue(DateTime(2026, 6, 1)), 2); // payments 2 and 3 only
      final r = (await rules.watchAll().first).single;
      expect((r.occurrences, r.isFinished), (3, true));
      expect(await rules.generateDue(DateTime(2027, 1, 1)), 0);
      expect((await all()).length, 3);
    });

    test('a paused rule makes nothing; resuming skips what was missed', () async {
      await start(DateTime(2020, 1, 15), Frequency.monthly);
      final id = (await rules.watchAll().first).single.id;
      await rules.setPaused(id, true);
      expect(await rules.generateDue(DateTime(2030, 1, 1)), 0);
      expect((await rules.watchAll().first).single.paused, isTrue);

      await rules.setPaused(id, false);
      final r = (await rules.watchAll().first).single;
      final now = DateTime.now();
      expect(r.paused, isFalse);
      expect(r.nextDate.isBefore(DateTime(now.year, now.month, now.day)), isFalse); // moved up to today or later
      expect(r.nextDate.day, 15); // still on its day
      expect((await all()).length, 1); // nothing was backfilled
    });

    test('a transfer series repeats the accounts, the amount and the fee', () async {
      await start(DateTime(2026, 1, 10), Frequency.monthly, type: TxType.transfer, fee: 1500, note: 'Savings');
      await rules.generateDue(DateTime(2026, 2, 10));
      final t = (await all()).last;
      expect((t.type, t.accountId, t.toAccountId, t.amount, t.feeMinor, t.note), (TxType.transfer, wallet, bank, 5000, 1500, 'Savings'));
    });

    test('a 29 February series lands on the 29th again in the next leap year', () async {
      await start(DateTime(2028, 2, 29), Frequency.yearly);
      await rules.generateDue(DateTime(2032, 3, 1));
      final dates = (await all()).map((t) => t.date).toList()..sort();
      expect(dates, [DateTime(2028, 2, 29), DateTime(2029, 2, 28), DateTime(2030, 2, 28), DateTime(2031, 2, 28), DateTime(2032, 2, 29)]);
    });

    test('deleting a rule keeps the transactions it made, and they can still be opened', () async {
      final firstId = await start(DateTime(2026, 1, 1), Frequency.weekly);
      await rules.generateDue(DateTime(2026, 1, 15));
      await rules.delete((await rules.watchAll().first).single.id);
      expect(await rules.watchAll().first, isEmpty);
      expect((await all()).length, 3);
      final detail = (await txs.getDetail(firstId))!;
      expect(detail.record.recurringRuleId, isNotNull); // the link remains, the rule is gone
      expect(detail.frequency, isNull);
    });

    test('a runaway series is capped per run and finishes on the next', () async {
      await start(DateTime(2020, 1, 1), Frequency.daily);
      expect(await rules.generateDue(DateTime(2026, 11, 10)), 1000);
      expect(await rules.generateDue(DateTime(2026, 11, 10)), greaterThan(0));
    });
  });

  test('upgrading from v2 gives existing rules the day of their first transaction as the anchor', () async {
    final first = await txs.add(TxDraft(type: TxType.expense, date: DateTime(2026, 1, 31), amount: 100, accountId: wallet));
    final ruleId = await db.into(db.recurringRules).insert(RecurringRulesCompanion.insert(
          type: TxType.expense, amount: 100, accountId: wallet, frequency: 'monthly', nextDate: DateTime(2026, 2, 28)));
    await (db.update(db.transactions)..where((t) => t.id.equals(first))).write(TransactionsCompanion(recurringRuleId: Value(ruleId)));
    expect((await db.select(db.recurringRules).getSingle()).anchorDay, isNull);
    await backfillRecurringAnchors(db);
    expect((await db.select(db.recurringRules).getSingle()).anchorDay, 31); // not the 28th its next date shows
  });

  test('tags can be renamed and deleted, which takes them off transactions', () async {
    final tags = DriftTagRepository(db);
    final id = await tags.add('Work');
    final t = await txs.add(TxDraft(type: TxType.expense, date: DateTime(2026, 1, 1), amount: 1, accountId: wallet, tagIds: [id]));
    expect(await tags.countUsage(id), 1);
    await tags.rename(id, '  Office ');
    expect((await tags.watchAll().first).single.name, 'Office');
    await tags.rename(id, '   '); // blank names are ignored
    expect((await tags.watchAll().first).single.name, 'Office');
    await tags.delete(id);
    expect(await tags.watchAll().first, isEmpty);
    expect((await txs.getDetail(t))!.tagIds, isEmpty);
  });
}
