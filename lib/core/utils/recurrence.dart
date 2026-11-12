/// How often a repeating transaction occurs.
enum Frequency {
  daily,
  weekly,
  monthly,
  yearly;

  static Frequency fromName(String? name) =>
      Frequency.values.firstWhere((f) => f.name == name, orElse: () => Frequency.monthly);
}

/// "The first Monday of the month". [nth] is 1-4, or [last] for the last one; [weekday] follows
/// [DateTime.monday]..[DateTime.sunday]. Handy for a payee that only takes payments on business
/// days, since a fixed date can land on a weekend.
class WeekdayPattern {
  const WeekdayPattern({required this.nth, required this.weekday})
      : assert(nth >= 1 && nth <= last),
        assert(weekday >= DateTime.monday && weekday <= DateTime.sunday);
  static const last = 5;
  final int nth;
  final int weekday;

  @override
  bool operator ==(Object other) => other is WeekdayPattern && other.nth == nth && other.weekday == weekday;
  @override
  int get hashCode => Object.hash(nth, weekday);

  /// Null when either half is missing (a rule that repeats on a fixed date).
  static WeekdayPattern? fromParts(int? nth, int? weekday) =>
      nth == null || weekday == null || nth < 1 || nth > last || weekday < 1 || weekday > 7
          ? null
          : WeekdayPattern(nth: nth, weekday: weekday);
}

/// The [WeekdayPattern] day in [month] of [year], e.g. the first Monday of November 2026.
DateTime nthWeekdayOfMonth(int year, int month, WeekdayPattern p) {
  if (p.nth == WeekdayPattern.last) {
    final lastDay = DateTime(year, month + 1, 0);
    return DateTime(year, month, lastDay.day - (lastDay.weekday - p.weekday + 7) % 7);
  }
  final first = DateTime(year, month, 1);
  return DateTime(year, month, 1 + (p.weekday - first.weekday + 7) % 7 + (p.nth - 1) * 7);
}

/// The first date on or after [from] that matches [p] in its own month or a later one.
DateTime firstWeekdayMatchOnOrAfter(DateTime from, WeekdayPattern p) {
  final d = DateTime(from.year, from.month, from.day);
  final thisMonth = nthWeekdayOfMonth(d.year, d.month, p);
  return thisMonth.isBefore(d) ? nthWeekdayOfMonth(d.year, d.month + 1, p) : thisMonth;
}

/// What the user chose in the Repeat / Installment control.
/// [installments] == null means repeat indefinitely; otherwise it is the total number of
/// payments, including the first one that is created straight away.
class RecurrenceDraft {
  const RecurrenceDraft({required this.frequency, this.installments, this.weekdayPattern});
  final Frequency frequency;
  final int? installments;

  /// Used by weekly, monthly and yearly; null means follow the transaction's own date.
  final WeekdayPattern? weekdayPattern;
  bool get isInstallment => installments != null;
}

/// The date after [from] for [frequency]. Months and years clamp to the last day
/// (31 Jan -> 28 Feb, 29 Feb 2028 -> 28 Feb 2029). [anchorDay] is the day of the month the series
/// keeps coming back to, so 31 Jan -> 28 Feb -> 31 Mar rather than drifting to the 28th.
/// With a [weekdayPattern] the series follows a weekday instead of a date: monthly and yearly go to
/// that "first Monday"-style day of the next month or year, weekly goes to that weekday (its
/// [WeekdayPattern.nth] is ignored). Daily ignores it.
DateTime nextOccurrence(DateTime from, Frequency frequency, {int? anchorDay, WeekdayPattern? weekdayPattern}) {
  final d = DateTime(from.year, from.month, from.day);
  if (weekdayPattern != null) {
    switch (frequency) {
      case Frequency.monthly:
        return nthWeekdayOfMonth(d.year, d.month + 1, weekdayPattern);
      case Frequency.yearly:
        return nthWeekdayOfMonth(d.year + 1, d.month, weekdayPattern);
      case Frequency.weekly:
        // The next such weekday after [from] (a full week later if it is the same weekday).
        final ahead = (weekdayPattern.weekday - d.weekday + 7) % 7;
        return DateTime(d.year, d.month, d.day + (ahead == 0 ? 7 : ahead));
      case Frequency.daily:
        break;
    }
  }
  switch (frequency) {
    case Frequency.daily:
      return DateTime(d.year, d.month, d.day + 1);
    case Frequency.weekly:
      return DateTime(d.year, d.month, d.day + 7);
    case Frequency.monthly:
      return _clamped(d.year, d.month + 1, anchorDay ?? d.day);
    case Frequency.yearly:
      return _clamped(d.year + 1, d.month, anchorDay ?? d.day);
  }
}

DateTime _clamped(int year, int month, int day) {
  final last = DateTime(year, month + 1, 0).day;
  return DateTime(year, month, day > last ? last : day);
}
