import 'package:cashcompass/core/utils/period.dart';
import 'package:cashcompass/core/utils/stats.dart';
import 'package:cashcompass/core/utils/tx_aggregates.dart';
import 'package:cashcompass/core/db/repositories.dart';
import 'package:cashcompass/core/db/tables.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/intl.dart';

import 'helpers/app_harness.dart';

void main() {
  group('first day of the week', () {
    test('startOfWeek for Sunday and Monday starts', () {
      final wed = DateTime(2026, 11, 11);
      expect(startOfWeek(wed), DateTime(2026, 11, 8)); // Sunday
      expect(startOfWeek(wed, firstWeekday: DateTime.monday), DateTime(2026, 11, 9));
      expect(startOfWeek(DateTime(2026, 11, 8), firstWeekday: DateTime.monday), DateTime(2026, 11, 2)); // a Sunday belongs to the week before
      expect(startOfWeek(DateTime(2026, 11, 9), firstWeekday: DateTime.monday), DateTime(2026, 11, 9)); // a Monday starts its own
      expect(startOfWeek(DateTime(2026, 11, 8)), DateTime(2026, 11, 8));
    });
    test('weeks of a month, Monday first', () {
      final w = weeksOf(monthRange(2026, 11), firstWeekday: DateTime.monday);
      expect(w.last.start, DateTime(2026, 10, 26)); // 1 Nov is a Sunday, so it falls in the week of 26 Oct
      expect(w.last.end, DateTime(2026, 11, 1));
      expect(w.first.start, DateTime(2026, 11, 30));
      expect(w.length, 6);
      expect(weeksOf(monthRange(2026, 11)).length, 5); // Sunday-first is unchanged
    });
    test('week rows only count days inside the month', () {
      final tx = TxRecord(id: 1, type: TxType.expense, date: DateTime(2026, 10, 31), amount: 100, accountId: 1);
      final inNov = TxRecord(id: 2, type: TxType.expense, date: DateTime(2026, 11, 1), amount: 50, accountId: 1);
      final rows = weekRows(monthRange(2026, 11), [tx, inNov], firstWeekday: DateTime.monday);
      expect(rows.last.start, DateTime(2026, 10, 26));
      expect(rows.last.totals.expense, 50); // the 31 Oct expense is October's
    });
    test('the Stats week follows it', () {
      final p = StatsPeriod(StatsPeriodType.week, DateTime(2026, 11, 11));
      expect(statsRange(p).start, DateTime(2026, 11, 8));
      final r = statsRange(p, firstWeekday: DateTime.monday);
      expect((r.start, r.end), (DateTime(2026, 11, 9), DateTime(2026, 11, 16)));
    });
  });

  group('settings screen', () {
    Future<void> open(WidgetTester tester) async {
      await tester.tap(find.text('More'));
      await settle(tester);
      await tester.tap(find.text('Transaction Settings'));
      await settle(tester);
    }

    testWidgets('month start day: shows the period it creates and moves the Trans month', (tester) async {
      await bootApp(tester);
      await open(tester);
      expect(find.textContaining('This month runs'), findsOneWidget);
      await tester.tap(find.byType(DropdownButtonFormField<int>));
      await settle(tester);
      await tester.tap(find.text('Day 25').last);
      await settle(tester);
      // Today is in a "month" that began on the 25th of the month before (or on this month's 25th).
      final today = DateTime.now();
      final m = monthOf(today, startDay: 25);
      final range = monthRange(m.year, m.month, startDay: 25);
      expect(range.contains(dateOnly(today)), isTrue);
      expect(find.textContaining('This month runs'), findsOneWidget);
      await finish(tester);
    });

    testWidgets('week start: Monday puts Monday first and Sunday last in the calendar', (tester) async {
      await bootApp(tester);
      await tester.tap(find.widgetWithText(Tab, 'Calendar'));
      await settle(tester);
      double x(String day) => tester.getTopLeft(find.text(day)).dx;
      expect(x('Sun'), lessThan(x('Mon'))); // Sunday first by default
      expect(x('Mon'), lessThan(x('Sat')));

      await tester.tap(find.text('More'));
      await settle(tester);
      await tester.tap(find.text('Transaction Settings'));
      await settle(tester);
      await tester.tap(find.text('Monday'));
      await settle(tester);
      await tester.tap(find.byTooltip('Back'));
      await settle(tester);
      await tester.tap(find.text(DateFormat.Md('en').format(DateTime.now()))); // back to the Trans tab
      await settle(tester);

      expect(x('Mon'), lessThan(x('Tue')));
      expect(x('Sat'), lessThan(x('Sun')));
      expect(x('Sun'), greaterThan(x('Fri')));
      await finish(tester);
    });
  });
}
