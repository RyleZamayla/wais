/// Period helpers. A "month" starts on [startDay] (1 = calendar month).
class DateRange {
  const DateRange(this.start, this.end);

  /// Inclusive start, exclusive end (both at local midnight).
  final DateTime start;
  final DateTime end;

  bool contains(DateTime d) => !d.isBefore(start) && d.isBefore(end);
}

DateTime dateOnly(DateTime d) => DateTime(d.year, d.month, d.day);

/// A whole number that identifies the calendar day of [d] (20261129), cheap to compare and hash. Hot
/// loops over every transaction use this instead of [dateOnly], which creates a new object each call.
int dayKey(DateTime d) => d.year * 10000 + d.month * 100 + d.day;

int _clampDay(int year, int month, int day) {
  final last = DateTime(year, month + 1, 0).day;
  return day > last ? last : day;
}

/// The period labelled by [year]/[month] when months begin on [startDay].
/// With startDay 25, "Nov" runs 25 Oct to 24 Nov. startDay 1 is the calendar month.
DateRange monthRange(int year, int month, {int startDay = 1}) {
  if (startDay <= 1) {
    return DateRange(DateTime(year, month, 1), DateTime(year, month + 1, 1));
  }
  final start = DateTime(year, month - 1, _clampDay(year, month - 1, startDay));
  final end = DateTime(year, month, _clampDay(year, month, startDay));
  return DateRange(start, end);
}

/// Which labelled month (year, month) a date belongs to.
({int year, int month}) monthOf(DateTime d, {int startDay = 1}) {
  if (startDay <= 1 || d.day < startDay) {
    return (year: d.year, month: d.month);
  }
  final n = DateTime(d.year, d.month + 1, 1);
  return (year: n.year, month: n.month);
}

/// The first day of the week containing [d]. [firstWeekday] is [DateTime.sunday] (default) or
/// [DateTime.monday].
DateTime startOfWeek(DateTime d, {int firstWeekday = DateTime.sunday}) {
  final day = dateOnly(d);
  return DateTime(day.year, day.month, day.day - (day.weekday - firstWeekday + 7) % 7);
}

/// Week ranges (inclusive dates) covering [range], each shown in full even when spanning a
/// boundary (e.g. 11/29 ~ 12/5), newest first. Weeks start on [firstWeekday].
List<({DateTime start, DateTime end})> weeksOf(DateRange range, {int firstWeekday = DateTime.sunday}) {
  final last = range.end.subtract(const Duration(days: 1));
  var cursor = startOfWeek(range.start, firstWeekday: firstWeekday);
  final out = <({DateTime start, DateTime end})>[];
  while (!cursor.isAfter(last)) {
    out.add((start: cursor, end: cursor.add(const Duration(days: 6))));
    cursor = cursor.add(const Duration(days: 7));
  }
  return out.reversed.toList();
}

/// Next occurrence of a day-of-month on or after [from] (for billing/due dates).
DateTime nextDayOfMonth(DateTime from, int day) {
  final f = dateOnly(from);
  final thisMonth = DateTime(f.year, f.month, _clampDay(f.year, f.month, day));
  if (!thisMonth.isBefore(f)) return thisMonth;
  return DateTime(f.year, f.month + 1, _clampDay(f.year, f.month + 1, day));
}

/// Most recent occurrence of a day-of-month on or before [from] (e.g. last statement date).
DateTime previousDayOfMonth(DateTime from, int day) {
  final f = dateOnly(from);
  final thisMonth = DateTime(f.year, f.month, _clampDay(f.year, f.month, day));
  if (!thisMonth.isAfter(f)) return thisMonth;
  return DateTime(f.year, f.month - 1, _clampDay(f.year, f.month - 1, day));
}

/// Whole calendar days from [from] to [to] (negative if [to] is earlier).
int daysBetween(DateTime from, DateTime to) =>
    DateTime.utc(to.year, to.month, to.day).difference(DateTime.utc(from.year, from.month, from.day)).inDays;
