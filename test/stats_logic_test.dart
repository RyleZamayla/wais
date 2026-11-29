import 'package:wais/core/db/repositories.dart';
import 'package:wais/core/db/tables.dart';
import 'package:wais/core/utils/period.dart';
import 'package:wais/core/utils/stats.dart';
import 'package:wais/core/utils/tx_aggregates.dart';
import 'package:flutter_test/flutter_test.dart';

int _id = 0;
TxRecord tx(TxType type, DateTime d, int amount, {int? cat, int fee = 0, int? to, String? note}) => TxRecord(
      id: ++_id, type: type, date: d, amount: amount, accountId: 1, toAccountId: to, categoryId: cat, feeMinor: fee, note: note,
    );

CategoryInfo cat(int id, String name, {int? parent, TxType type = TxType.expense}) =>
    CategoryInfo(id: id, name: name, type: type, iconIndex: 0, colorValue: 0xFF000000 + id, sortOrder: 0, parentId: parent);

void main() {
  final categories = {for (final c in [cat(1, 'Food'), cat(2, 'Dining', parent: 1), cat(3, 'Bills'), cat(4, 'Salary', type: TxType.income)]) c.id: c};

  group('statsRange', () {
    test('custom covers the picked first and last day, both included', () {
      final p = StatsPeriod(StatsPeriodType.custom, DateTime(2026, 11, 29), customStart: DateTime(2026, 10, 15), customEnd: DateTime(2026, 11, 3));
      final r = statsRange(p);
      expect((r.start, r.end), (DateTime(2026, 10, 15), DateTime(2026, 11, 4)));
      expect(r.contains(DateTime(2026, 11, 3)), isTrue);
      expect(r.contains(DateTime(2026, 11, 4)), isFalse);
    });
    test('custom with the dates the wrong way round swaps them, and with none is the last 30 days', () {
      final swapped = statsRange(StatsPeriod(StatsPeriodType.custom, DateTime(2026, 11, 29), customStart: DateTime(2026, 11, 20), customEnd: DateTime(2026, 11, 10)));
      expect((swapped.start, swapped.end), (DateTime(2026, 11, 10), DateTime(2026, 11, 21)));
      final fresh = statsRange(StatsPeriod(StatsPeriodType.custom, DateTime(2026, 11, 29)));
      expect((fresh.start, fresh.end), (DateTime(2026, 10, 31), DateTime(2026, 11, 30)));
    });
    test('week is Sunday to Saturday, end exclusive', () {
      final r = statsRange(StatsPeriod(StatsPeriodType.week, DateTime(2026, 11, 11))); // a Wednesday
      expect(r.start, DateTime(2026, 11, 8));
      expect(r.end, DateTime(2026, 11, 15));
      expect(statsRange(StatsPeriod(StatsPeriodType.week, DateTime(2026, 11, 8))).start, DateTime(2026, 11, 8)); // a Sunday
      expect(statsRange(StatsPeriod(StatsPeriodType.week, DateTime(2026, 11, 14))).start, DateTime(2026, 11, 8)); // a Saturday
    });
    test('a week can cross a month and a year', () {
      final r = statsRange(StatsPeriod(StatsPeriodType.week, DateTime(2026, 12, 30)));
      expect((r.start, r.end), (DateTime(2026, 12, 27), DateTime(2027, 1, 3)));
    });
    test('month, quarter and year', () {
      final a = DateTime(2026, 11, 9);
      expect(statsRange(StatsPeriod(StatsPeriodType.month, a)).end, DateTime(2026, 12, 1));
      final q = statsRange(StatsPeriod(StatsPeriodType.quarter, a));
      expect((q.start, q.end), (DateTime(2026, 10, 1), DateTime(2027, 1, 1)));
      final y = statsRange(StatsPeriod(StatsPeriodType.year, a));
      expect((y.start, y.end), (DateTime(2026, 1, 1), DateTime(2027, 1, 1)));
      expect(statsRange(StatsPeriod(StatsPeriodType.quarter, DateTime(2026, 2, 1))).start, DateTime(2026, 1, 1));
    });
    test('a custom month start day moves months, quarters and years', () {
      // "Nov" = 25 Oct - 24 Nov; "Q4" = 25 Sep - 24 Dec; "2026" = 25 Dec 2025 - 24 Dec 2026
      final a = DateTime(2026, 11, 10);
      final m = statsRange(StatsPeriod(StatsPeriodType.month, a), startDay: 25);
      expect((m.start, m.end), (DateTime(2026, 10, 25), DateTime(2026, 11, 25)));
      final q = statsRange(StatsPeriod(StatsPeriodType.quarter, a), startDay: 25);
      expect((q.start, q.end), (DateTime(2026, 9, 25), DateTime(2026, 12, 25)));
      final y = statsRange(StatsPeriod(StatsPeriodType.year, a), startDay: 25);
      expect((y.start, y.end), (DateTime(2025, 12, 25), DateTime(2026, 12, 25)));
    });
  });

  group('shiftAnchor', () {
    DateRange after(StatsPeriod p, int d, {int startDay = 1}) =>
        statsRange(StatsPeriod(p.type, shiftAnchor(p, d, startDay: startDay)), startDay: startDay);

    test('weeks move by seven days', () {
      final p = StatsPeriod(StatsPeriodType.week, DateTime(2026, 11, 11));
      expect(after(p, 1).start, DateTime(2026, 11, 15));
      expect(after(p, -2).start, DateTime(2026, 10, 25));
    });
    test('months, quarters and years roll over the year edge', () {
      expect(after(StatsPeriod(StatsPeriodType.month, DateTime(2026, 12, 20)), 1).start, DateTime(2027, 1, 1));
      expect(after(StatsPeriod(StatsPeriodType.month, DateTime(2026, 1, 5)), -1).start, DateTime(2025, 12, 1));
      expect(after(StatsPeriod(StatsPeriodType.quarter, DateTime(2026, 11, 9)), 1).start, DateTime(2027, 1, 1));
      expect(after(StatsPeriod(StatsPeriodType.quarter, DateTime(2026, 2, 9)), -1).start, DateTime(2025, 10, 1));
      expect(after(StatsPeriod(StatsPeriodType.year, DateTime(2026, 6, 1)), -1).start, DateTime(2025, 1, 1));
    });
    test('stepping forward then back returns to the same period, even with a start day', () {
      for (final startDay in [1, 10, 25, 31]) {
        for (final type in StatsPeriodType.values) {
          final p = StatsPeriod(type, DateTime(2026, 11, 9));
          final there = StatsPeriod(type, shiftAnchor(p, 3, startDay: startDay));
          final back = StatsPeriod(type, shiftAnchor(there, -3, startDay: startDay));
          expect(statsRange(back, startDay: startDay).start, statsRange(p, startDay: startDay).start, reason: '$type startDay=$startDay');
        }
      }
    });
    test('consecutive months have no gap or overlap', () {
      final p = StatsPeriod(StatsPeriodType.month, DateTime(2026, 11, 9));
      for (final startDay in [1, 15, 25]) {
        final a = statsRange(p, startDay: startDay);
        final b = statsRange(StatsPeriod(p.type, shiftAnchor(p, 1, startDay: startDay)), startDay: startDay);
        expect(b.start, a.end);
      }
    });
    test('quarter number', () {
      expect(quarterOf(DateTime(2026, 11, 9)), (year: 2026, quarter: 4));
      expect(quarterOf(DateTime(2026, 3, 31)), (year: 2026, quarter: 1));
      expect(quarterOf(DateTime(2026, 10, 25), startDay: 25), (year: 2026, quarter: 4)); // labelled Nov
    });
  });

  group('categoryShares', () {
    final d = DateTime(2026, 11, 3);
    final txs = [
      tx(TxType.expense, d, 600, cat: 1),
      tx(TxType.expense, d, 200, cat: 2), // Dining rolls up into Food
      tx(TxType.expense, d, 150, cat: 3),
      tx(TxType.expense, d, 50), // uncategorised
      tx(TxType.transfer, d, 5000, to: 2, fee: 100),
      tx(TxType.income, d, 9999, cat: 4),
    ];
    test('expense shares: subcategories roll up, fees and uncategorised are their own slices', () {
      final s = categoryShares(txs, TxType.expense, categories);
      expect(s.map((e) => (e.id, e.amount)), [(1, 800), (3, 150), (kTransferFeeId, 100), (kUncategorisedId, 50)]);
      expect(s.fold<double>(0, (a, e) => a + e.fraction), closeTo(1, 1e-9));
      expect(s.first.fraction, closeTo(800 / 1100, 1e-9));
    });
    test('income shares ignore expenses and transfers', () {
      final s = categoryShares(txs, TxType.income, categories);
      expect(s.map((e) => (e.id, e.amount)), [(4, 9999)]);
    });
    test('nothing in, nothing out', () {
      expect(categoryShares(const [], TxType.expense, categories), isEmpty);
      expect(categoryShares([tx(TxType.expense, d, 0, cat: 1)], TxType.expense, categories), isEmpty);
    });
    test('ties are ordered by id so the list is stable', () {
      final s = categoryShares([tx(TxType.expense, d, 100, cat: 3), tx(TxType.expense, d, 100, cat: 1)], TxType.expense, categories);
      expect(s.map((e) => e.id), [1, 3]);
    });
    test('the transactions behind a slice, newest first', () {
      final a = tx(TxType.expense, DateTime(2026, 11, 1), 10, cat: 1);
      final b = tx(TxType.expense, DateTime(2026, 11, 5), 20, cat: 2);
      final c = tx(TxType.expense, DateTime(2026, 11, 3), 30, cat: 3);
      expect(transactionsOfShare([a, b, c], TxType.expense, 1, categories).map((t) => t.id), [b.id, a.id]);
      final fee = tx(TxType.transfer, d, 5000, to: 2, fee: 100);
      expect(transactionsOfShare([a, fee], TxType.expense, kTransferFeeId, categories), [fee]);
      expect(shareAmountOf(fee, kTransferFeeId), 100);
      expect(shareAmountOf(a, 1), 10);
    });
  });

  group('noteGroups', () {
    final d = DateTime(2026, 11, 3);
    final txs = [
      tx(TxType.expense, d, 100, note: 'Lunch'),
      tx(TxType.expense, DateTime(2026, 11, 4), 150, note: ' lunch '), // same note: case and spaces ignored
      tx(TxType.expense, d, 900, note: 'Rent'),
      tx(TxType.expense, d, 40),
      tx(TxType.expense, d, 10, note: ''),
      tx(TxType.income, d, 5000, note: 'Pay'),
    ];
    test('groups by note with count and total, only for the chosen type', () {
      final g = noteGroups(txs, TxType.expense);
      final lunch = g.firstWhere((x) => x.key == 'lunch');
      expect((lunch.display, lunch.count, lunch.total), ('Lunch', 2, 250)); // first spelling is shown
      expect(lunch.txs.first.date, DateTime(2026, 11, 4)); // newest first
      final none = g.firstWhere((x) => x.key.isEmpty);
      expect((none.display, none.count, none.total), ('', 2, 50)); // missing and blank notes together
      expect(g.any((x) => x.key == 'pay'), isFalse);
      expect(noteGroups(txs, TxType.income).single.total, 5000);
    });
    test('sorting by amount, count and name, both ways, ties by name', () {
      final g = noteGroups(txs, TxType.expense);
      List<String> order(NoteSort s, bool desc) => sortNoteGroups(g, s, descending: desc).map((x) => x.display).toList();
      expect(order(NoteSort.amount, true), ['Rent', 'Lunch', '']); // 900, 250, 50
      expect(order(NoteSort.amount, false), ['', 'Lunch', 'Rent']);
      expect(order(NoteSort.count, true), ['', 'Lunch', 'Rent']); // 2, 2 (tie: name), 1
      expect(order(NoteSort.name, false), ['', 'Lunch', 'Rent']);
      expect(order(NoteSort.name, true), ['Rent', 'Lunch', '']);
      expect(g.length, 3); // sorting does not change the input
    });
  });

  group('categoryBudgetBreakdown', () {
    final d = DateTime(2026, 11, 3);
    const budgets = [BudgetInfo(id: 1, amount: 1000, categoryId: 1), BudgetInfo(id: 2, amount: 500, categoryId: 3), BudgetInfo(id: 3, amount: 9999)];
    test('spent per budgeted category (subcategories included) and the rest as not budgeted', () {
      final b = categoryBudgetBreakdown(
        budgets: budgets,
        categories: categories,
        monthTxs: [
          tx(TxType.expense, d, 600, cat: 1),
          tx(TxType.expense, d, 300, cat: 2), // Dining counts toward Food
          tx(TxType.expense, d, 700, cat: 3),
          tx(TxType.expense, d, 80), // uncategorised: not budgeted
          tx(TxType.transfer, d, 5000, to: 2, fee: 20), // fee: not budgeted
          tx(TxType.income, d, 5000, cat: 4),
        ],
      );
      expect(b.rows.map((r) => (r.category.name, r.budget, r.spent, r.remaining, r.isOver)), [('Food', 1000, 900, 100, false), ('Bills', 500, 700, -200, true)]);
      expect(b.rows.last.fraction, 1.0); // clamped for drawing
      expect(b.notBudgeted, 100);
    });
    test('the overall budget and unknown categories are not category rows', () {
      final b = categoryBudgetBreakdown(
        budgets: const [BudgetInfo(id: 1, amount: 500), BudgetInfo(id: 2, amount: 500, categoryId: 99)],
        categories: categories,
        monthTxs: [tx(TxType.expense, d, 40, cat: 1)],
      );
      expect(b.rows, isEmpty);
      expect(b.notBudgeted, 40);
    });
    test('no budgets: everything is not budgeted', () {
      final b = categoryBudgetBreakdown(budgets: const [], categories: categories, monthTxs: [tx(TxType.expense, d, 40, cat: 1)]);
      expect((b.rows.length, b.notBudgeted), (0, 40));
    });
  });
}
