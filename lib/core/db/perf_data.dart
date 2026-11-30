import 'dart:math';

import 'package:drift/drift.dart';

import '../utils/period.dart';
import 'database.dart';
import 'seed.dart';
import 'tables.dart';

/// Build with `--dart-define=PERF_DATA=true` to open the app on a separate, pre-filled database
/// (`cashcompass_perf`, named in database.dart) that holds years of history. The real database is left untouched, so this is
/// safe to install over an app that has real data. Used to feel how the app behaves after long use.
const bool kPerfData = bool.fromEnvironment('PERF_DATA');

/// Fills an empty test database: the usual sample year (accounts, subcategories, events, budgets,
/// repeats...) plus about [olderYears] earlier years of everyday entries, roughly [perDay] a day.
/// Does nothing if the database already has transactions, so a relaunch keeps what was made.
Future<void> seedPerfData(AppDatabase db, {DateTime? today, int olderYears = 4, int perDay = 6}) async {
  final existing = await (db.selectOnly(db.transactions)..addColumns([db.transactions.id.count()])).map((r) => r.read(db.transactions.id.count())).getSingle();
  if ((existing ?? 0) > 0) return;

  final end = dateOnly(today ?? DateTime.now());
  await seedSampleData(db, today: end); // this year, with every feature filled in

  final accounts = [for (final a in await db.select(db.accounts).get()) a.id];
  final categories = await db.select(db.categories).get();
  final expense = [for (final c in categories) if (c.type == TxType.expense) c.id];
  final income = [for (final c in categories) if (c.type == TxType.income) c.id];
  const notes = ['coffee', 'lunch with team', 'grab ride', 'groceries', 'electric bill', 'netflix', 'gym', 'pharmacy', 'parking', 'snacks', null, null];
  final rnd = Random(42);
  final first = DateTime(end.year, 1, 1);
  final firstOlder = DateTime(first.year - olderYears, 1, 1);
  final days = first.difference(firstOlder).inDays;

  await db.batch((b) {
    for (var d = 0; d < days; d++) {
      final date = DateTime(firstOlder.year, firstOlder.month, firstOlder.day + d);
      final count = max(1, perDay - 2 + rnd.nextInt(5));
      for (var i = 0; i < count; i++) {
        final r = rnd.nextInt(100);
        final type = r < 5 ? TxType.income : (r < 9 ? TxType.transfer : TxType.expense);
        final from = accounts[rnd.nextInt(accounts.length)];
        final to = type == TxType.transfer ? accounts[(accounts.indexOf(from) + 1 + rnd.nextInt(accounts.length - 1)) % accounts.length] : null;
        final category = type == TxType.transfer ? null : (type == TxType.income ? income[rnd.nextInt(income.length)] : expense[rnd.nextInt(expense.length)]);
        b.insert(
          db.transactions,
          TransactionsCompanion.insert(
            type: type,
            date: date.add(Duration(hours: 7 + rnd.nextInt(14), minutes: rnd.nextInt(60))),
            amount: (5 + rnd.nextInt(type == TxType.income ? 20000 : 1500)) * 100,
            accountId: from,
            toAccountId: Value(to),
            categoryId: Value(category),
            feeMinor: Value(type == TxType.transfer && rnd.nextInt(3) == 0 ? 1500 : 0),
            note: Value(type == TxType.expense ? notes[rnd.nextInt(notes.length)] : null),
            bookmarked: Value(rnd.nextInt(300) == 0),
          ),
        );
      }
    }
  });
}
