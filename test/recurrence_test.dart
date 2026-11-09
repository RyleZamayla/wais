import 'package:cashcompass/core/utils/recurrence.dart';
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
}
