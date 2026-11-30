// ignore_for_file: avoid_print
// Opt-in scale benchmark: how long the app's data paths take once a user has years of history.
//
//   PERF=1 flutter test test/perf_scale_test.dart
//
// It builds a heavy user (about 6 entries a day, ending today) in an in-memory database and times
// the work that runs on the UI thread. Times are from the machine running the test, which is
// usually several times faster than a mid-range phone, so read them as a floor, not a promise.
// A frame is 16 ms at 60 fps; anything that runs on the UI thread should stay well under that.
import 'dart:io';
import 'dart:math';

import 'package:drift/drift.dart';
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:wais/core/db/database.dart';
import 'package:wais/core/db/drift_repositories.dart';
import 'package:wais/core/db/repositories.dart';
import 'package:wais/core/db/tables.dart';
import 'package:wais/core/utils/inactivity.dart';
import 'package:wais/core/utils/milestones.dart';
import 'package:wais/core/utils/period.dart';
import 'package:wais/core/utils/stats.dart';
import 'package:wais/core/utils/streak.dart';
import 'package:wais/core/utils/tx_aggregates.dart';
import 'package:wais/core/utils/weekly_recap.dart';
import 'package:wais/core/utils/widget_snapshot.dart';
import 'package:wais/core/utils/event_budget.dart';

import 'helpers/fake_attachment_files.dart';

final _perf = Platform.environment['PERF'] == '1';
final _sizes = (Platform.environment['PERF_SIZES'] ?? '10000,50000,150000').split(',').map(int.parse).toList();

/// Median of [runs] timings of [f], in milliseconds.
double _ms(void Function() f, {int runs = 7}) {
  f(); // warm up
  final t = <int>[];
  for (var i = 0; i < runs; i++) {
    final sw = Stopwatch()..start();
    f();
    t.add(sw.elapsedMicroseconds);
  }
  t.sort();
  return t[t.length ~/ 2] / 1000;
}

Future<double> _msAsync(Future<void> Function() f, {int runs = 5}) async {
  await f();
  final t = <int>[];
  for (var i = 0; i < runs; i++) {
    final sw = Stopwatch()..start();
    await f();
    t.add(sw.elapsedMicroseconds);
  }
  t.sort();
  return t[t.length ~/ 2] / 1000;
}

void _row(String what, double ms, {String note = ''}) =>
    print('  ${what.padRight(58)} ${ms.toStringAsFixed(1).padLeft(8)} ms  ${ms > 16 ? '>frame ' : '        '}$note');

void main() {
  for (final n in _sizes) {
    test('scale: $n transactions', () async {
      final db = AppDatabase(NativeDatabase.memory());
      addTearDown(db.close);
      final rnd = Random(7);
      final groups = await db.select(db.accountGroups).get();
      final accountIds = <int>[
        for (var i = 0; i < 6; i++)
          await db.into(db.accounts).insert(AccountsCompanion.insert(groupId: groups.first.id, name: 'Account $i')),
      ];
      final catIds = <int>[
        for (var i = 0; i < 14; i++)
          await db.into(db.categories).insert(CategoriesCompanion.insert(name: 'Cat $i', type: TxType.expense)),
      ];
      final subIds = <int>[
        for (var i = 0; i < 28; i++)
          await db.into(db.categories).insert(CategoriesCompanion.insert(name: 'Sub $i', type: TxType.expense, parentId: Value(catIds[i % 14]))),
      ];
      final incomeCat = await db.into(db.categories).insert(CategoriesCompanion.insert(name: 'Salary', type: TxType.income));
      final today = dateOnly(DateTime.now());
      final events = <int>[
        for (var i = 0; i < 12; i++)
          await db.into(db.events).insert(EventsCompanion.insert(
              name: 'Event $i', startDate: today.subtract(Duration(days: 60 * i + 5)), endDate: today.subtract(Duration(days: 60 * i))))
      ];
      for (final e in events) {
        for (var k = 0; k < 6; k++) {
          await db.into(db.eventItems).insert(EventItemsCompanion.insert(eventId: e, name: 'Item $k', amount: 50000, categoryId: Value(catIds[k])));
        }
      }
      final notes = ['coffee', 'lunch with team', 'grab ride', 'groceries', 'electric bill', 'netflix', 'gym', 'pharmacy', null, null];
      final days = (n / 6).ceil();
      final sw = Stopwatch()..start();
      await db.batch((b) {
        for (var i = 0; i < n; i++) {
          final date = today.subtract(Duration(days: i * days ~/ n));
          final r = rnd.nextInt(100);
          final type = r < 6 ? TxType.income : (r < 10 ? TxType.transfer : TxType.expense);
          final account = accountIds[rnd.nextInt(accountIds.length)];
          b.insert(
            db.transactions,
            TransactionsCompanion.insert(
              type: type,
              date: date,
              amount: 100 + rnd.nextInt(500000),
              accountId: account,
              toAccountId: Value(type == TxType.transfer ? accountIds[(accountIds.indexOf(account) + 1) % accountIds.length] : null),
              categoryId: Value(type == TxType.transfer ? null : (type == TxType.income ? incomeCat : (rnd.nextBool() ? catIds : subIds)[rnd.nextInt(14)])),
              note: Value(notes[rnd.nextInt(notes.length)]),
              eventId: Value(type == TxType.expense && rnd.nextInt(40) == 0 ? events[rnd.nextInt(events.length)] : null),
              bookmarked: Value(rnd.nextInt(200) == 0),
            ),
          );
        }
      });
        print('\n=== $n transactions over ${(days / 365).toStringAsFixed(1)} years (built in ${sw.elapsedMilliseconds} ms) ===');

      final files = FakeAttachmentFiles();
      final repo = DriftTransactionRepository(db, files);
      final accounts = DriftAccountRepository(db);

      // ---- database layer ----
      print('-- database --');
      _row('watchAll first emission (query + map every row)', await _msAsync(() async => repo.watchAll().first));
      _row('watchAccounts first emission (balances)', await _msAsync(() async => accounts.watchAccounts().first));
      final month = monthRange(today.year, today.month);
      _row('watchRange one month first emission', await _msAsync(() async => repo.watchRange(month.start, month.end).first));
      final accountId = accountIds.first;
      _row('watchForAccount first emission', await _msAsync(() async => repo.watchForAccount(accountId).first));
      // The cost of saving one transaction while the app is open: the full list is re-read and re-mapped.
      final all = await repo.watchAll().first;
      final sub = repo.watchAll().listen((_) {});
      final accSub = accounts.watchAccounts().listen((_) {});
      await Future<void>.delayed(const Duration(milliseconds: 300));
      final t = <int>[];
      for (var i = 0; i < 5; i++) {
        final w = Stopwatch()..start();
        final next = repo.watchAll().skip(1).first;
        await repo.add(TxDraft(type: TxType.expense, date: today, amount: 100, accountId: accountId, categoryId: catIds.first));
        await next;
        t.add(w.elapsedMilliseconds);
      }
      await sub.cancel();
      await accSub.cancel();
      t.sort();
      _row('save 1 entry -> watchAll re-emits (user waits for this)', t[t.length ~/ 2].toDouble());
      final ghost = await db.customSelect('EXPLAIN QUERY PLAN SELECT * FROM transactions WHERE account_id = 1').get();
        print('  plan for account lookup: ${ghost.map((r) => r.data.values.last).join(' | ')}');

      // ---- pure functions, run on the UI thread on every rebuild ----
      print('-- UI-thread work over the full list --');
      final cats = {
        for (final c in await db.select(db.categories).get())
          c.id: CategoryInfo(id: c.id, name: c.name, type: c.type, iconIndex: 0, colorValue: 0, sortOrder: 0, parentId: c.parentId)
      };
      final accList = await accounts.watchAccounts().first;
      final range = monthRange(today.year, today.month);
      _row('month filter (watchMonthTransactions)', _ms(() {
        txsInRange(all, range).toList().reversed.toList();
      }));
      final monthTxs = all.where((t) => range.contains(dateOnly(t.date))).toList();
        print('  (a month holds ${monthTxs.length} entries)');
      _row('totalsOf(month)', _ms(() => totalsOf(monthTxs)));
      _row('groupByDay(month)', _ms(() => groupByDay(monthTxs)));
      _row('year view: yearMonths (Journal > Months)', _ms(() => yearMonths(today.year, all)));
      final yr = statsRange(StatsPeriod(StatsPeriodType.year, today));
      final yearTxs = all.where((t) => yr.contains(dateOnly(t.date))).toList();
      _row('Insights year: filter + amountByCategory', _ms(() {
        amountByCategory(txsInRange(all, yr), TxType.expense);
      }));
      _row('Insights year: categoryShares', _ms(() => categoryShares(yearTxs, TxType.expense, cats)));
      final budgets = [BudgetInfo(id: 1, amount: 7500000)];
      _row('Insights budget: categoryBudgetBreakdown(month)', _ms(() => categoryBudgetBreakdown(budgets: budgets, categories: cats, monthTxs: monthTxs)));
      _row('computeStreak (every rebuild of Today card)', _ms(() => computeStreak(transactions: all, restDays: {}, today: today)));
      _row('buildWidgetSnapshot (home-screen widget sync)', _ms(() => buildWidgetSnapshot(
          transactions: all, restDays: {}, budgets: budgets, goals: const [], contributions: const [], accounts: accList, today: today)));
      _row('computeMilestones', _ms(() => computeMilestones(
          transactions: all, restDays: {}, budgets: budgets, goals: const [], contributions: const [], accounts: accList, today: today)));
      _row('computeWeeklyRecap', _ms(() => computeWeeklyRecap(transactions: all, categories: cats.values, budgets: budgets, today: today)));
      _row('planInactivityNotices', _ms(() => planInactivityNotices(accounts: accList, transactions: all, now: DateTime.now(), hour: 10, minute: 0)));
      final eventInfos = [for (final e in await db.select(db.events).get()) EventInfo(id: e.id, name: e.name, startDate: e.startDate, endDate: e.endDate, iconIndex: 0, colorValue: 0, excludeFromMonthly: false)];
      final items = [for (final i in await db.select(db.eventItems).get()) EventItemInfo(id: i.id, eventId: i.eventId, name: i.name, amount: i.amount, sortOrder: i.sortOrder, categoryId: i.categoryId)];
      _row('event progress for ${eventInfos.length} events (events screen)', _ms(() {
        for (final e in eventInfos) {
          computeEventProgress(event: e, items: items.where((i) => i.eventId == e.id), allTxs: all, categories: cats);
        }
      }));
      final accountNames = {for (final a in accList) a.id: a.name};
      bool matches(TxRecord t, String q) {
        bool has(String? s) => (s ?? '').toLowerCase().contains(q);
        final amountText = (t.amount / 100).toStringAsFixed(2);
        return has(t.note) || has(t.description) || has(cats[t.categoryId]?.name ?? (t.type == TxType.transfer ? null : 'uncategorised')) || has(accountNames[t.accountId]) || amountText.contains(q);
      }
      for (final q in ['a', 'coffee', 'zzz']) {
        var hits = 0;
        final ms = _ms(() => hits = all.reversed.where((t) => matches(t, q)).toList().length);
        _row('search "$q" (per keystroke)', ms, note: '$hits results -> that many tiles are built at once');
      }
      _row('bookmarks filter', _ms(() => all.where((t) => t.bookmarked).toList().reversed.toList()));
    }, skip: _perf ? false : 'set PERF=1 to run the scale benchmark', timeout: const Timeout(Duration(minutes: 10)));
  }
}
