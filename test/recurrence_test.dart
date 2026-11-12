import 'package:wais/core/utils/recurrence.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('daily and weekly', () {
    expect(nextOccurrence(DateTime(2026, 11, 9), Frequency.daily), DateTime(2026, 11, 10));
    expect(nextOccurrence(DateTime(2026, 11, 30), Frequency.daily), DateTime(2026, 12, 1));
    expect(nextOccurrence(DateTime(2026, 11, 9), Frequency.weekly), DateTime(2026, 11, 16));
    expect(nextOccurrence(DateTime(2026, 12, 28), Frequency.weekly), DateTime(2027, 1, 4));
  });

  test('monthly clamps to the last day of shorter months', () {
    expect(nextOccurrence(DateTime(2026, 11, 9), Frequency.monthly), DateTime(2026, 12, 9));
    expect(nextOccurrence(DateTime(2026, 1, 31), Frequency.monthly), DateTime(2026, 2, 28));
    expect(nextOccurrence(DateTime(2028, 1, 31), Frequency.monthly), DateTime(2028, 2, 29)); // leap year
    expect(nextOccurrence(DateTime(2026, 12, 15), Frequency.monthly), DateTime(2027, 1, 15));
  });

  test('yearly handles 29 Feb', () {
    expect(nextOccurrence(DateTime(2026, 11, 9), Frequency.yearly), DateTime(2027, 11, 9));
    expect(nextOccurrence(DateTime(2028, 2, 29), Frequency.yearly), DateTime(2029, 2, 28));
  });

  test('time of day is ignored', () {
    expect(nextOccurrence(DateTime(2026, 11, 9, 23, 59), Frequency.daily), DateTime(2026, 11, 10));
  });

  test('frequency names round-trip, unknown falls back to monthly', () {
    for (final f in Frequency.values) {
      expect(Frequency.fromName(f.name), f);
    }
    expect(Frequency.fromName('nonsense'), Frequency.monthly);
    expect(Frequency.fromName(null), Frequency.monthly);
  });

  group('weekday pattern (first Monday etc.)', () {
    const firstMon = WeekdayPattern(nth: 1, weekday: DateTime.monday);
    const lastFri = WeekdayPattern(nth: WeekdayPattern.last, weekday: DateTime.friday);

    test('nth weekday of a month', () {
      expect(nthWeekdayOfMonth(2026, 11, firstMon), DateTime(2026, 11, 2));
      expect(nthWeekdayOfMonth(2026, 12, firstMon), DateTime(2026, 12, 7));
      expect(nthWeekdayOfMonth(2026, 8, const WeekdayPattern(nth: 1, weekday: DateTime.saturday)), DateTime(2026, 8, 1));
      expect(nthWeekdayOfMonth(2026, 11, const WeekdayPattern(nth: 4, weekday: DateTime.thursday)), DateTime(2026, 11, 26));
      expect(nthWeekdayOfMonth(2026, 11, lastFri), DateTime(2026, 11, 27));
      expect(nthWeekdayOfMonth(2026, 5, lastFri), DateTime(2026, 5, 29));
    });

    test('next occurrence moves to the same pattern next month, across years', () {
      expect(nextOccurrence(DateTime(2026, 11, 2), Frequency.monthly, weekdayPattern: firstMon), DateTime(2026, 12, 7));
      expect(nextOccurrence(DateTime(2026, 12, 7), Frequency.monthly, weekdayPattern: firstMon), DateTime(2027, 1, 4));
      expect(nextOccurrence(DateTime(2026, 11, 27), Frequency.monthly, weekdayPattern: lastFri), DateTime(2026, 12, 25));
    });

    test('weekly goes to the chosen weekday, a full week on if it is the same one', () {
      const fri = WeekdayPattern(nth: 1, weekday: DateTime.friday);
      expect(nextOccurrence(DateTime(2026, 11, 2), Frequency.weekly, weekdayPattern: fri), DateTime(2026, 11, 6));
      expect(nextOccurrence(DateTime(2026, 11, 6), Frequency.weekly, weekdayPattern: fri), DateTime(2026, 11, 13));
      expect(nextOccurrence(DateTime(2026, 11, 6), Frequency.weekly, weekdayPattern: firstMon), DateTime(2026, 11, 9));
    });

    test('yearly keeps the month and follows the weekday', () {
      expect(nextOccurrence(DateTime(2026, 11, 2), Frequency.yearly, weekdayPattern: firstMon), DateTime(2027, 11, 1));
      expect(nextOccurrence(DateTime(2027, 11, 1), Frequency.yearly, weekdayPattern: firstMon), DateTime(2028, 11, 6));
    });

    test('daily ignores it', () {
      expect(nextOccurrence(DateTime(2026, 11, 2), Frequency.daily, weekdayPattern: firstMon), DateTime(2026, 11, 3));
    });

    test('every result lands on the chosen weekday', () {
      var d = DateTime(2026, 1, 5);
      for (var i = 0; i < 48; i++) {
        d = nextOccurrence(d, Frequency.monthly, weekdayPattern: firstMon);
        expect(d.weekday, DateTime.monday);
        expect(d.day, lessThanOrEqualTo(7));
      }
    });

    test('fromParts needs both halves', () {
      expect(WeekdayPattern.fromParts(null, 1), isNull);
      expect(WeekdayPattern.fromParts(1, null), isNull);
      expect(WeekdayPattern.fromParts(1, 1), firstMon);
    });
  });
}
