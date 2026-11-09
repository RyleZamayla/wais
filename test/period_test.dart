import 'package:cashcompass/core/utils/period.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('calendar month range', () {
    final r = monthRange(2026, 11);
    expect(r.start, DateTime(2026, 11, 1));
    expect(r.end, DateTime(2026, 12, 1));
  });

  test('custom start day shifts the month', () {
    final r = monthRange(2026, 11, startDay: 25);
    expect(r.start, DateTime(2026, 10, 25));
    expect(r.end, DateTime(2026, 11, 25));
    expect(monthOf(DateTime(2026, 10, 25), startDay: 25), (year: 2026, month: 11));
    expect(monthOf(DateTime(2026, 10, 24), startDay: 25), (year: 2026, month: 10));
  });

  test('start day 31 clamps in short months', () {
    final r = monthRange(2026, 3, startDay: 31);
    expect(r.start, DateTime(2026, 2, 28));
  });

  test('weeks are Sunday-first and shown in full (Nov 2026)', () {
    final w = weeksOf(monthRange(2026, 11));
    expect(w.length, 5);
    expect(w.first.start, DateTime(2026, 11, 29));
    expect(w.first.end, DateTime(2026, 12, 5));
    expect(w.last.start, DateTime(2026, 11, 1));
    expect(w.last.end, DateTime(2026, 11, 7));
  });

  test('next billing/due day', () {
    expect(nextDayOfMonth(DateTime(2026, 11, 9), 20), DateTime(2026, 11, 20));
    expect(nextDayOfMonth(DateTime(2026, 11, 21), 20), DateTime(2026, 12, 20));
    expect(nextDayOfMonth(DateTime(2026, 1, 31), 31), DateTime(2026, 1, 31));
  });
}
