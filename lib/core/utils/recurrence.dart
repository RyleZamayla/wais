/// How often a repeating transaction occurs.
enum Frequency {
  daily,
  weekly,
  monthly,
  yearly;

  static Frequency fromName(String? name) =>
      Frequency.values.firstWhere((f) => f.name == name, orElse: () => Frequency.monthly);
}

/// What the user chose in the Repeat / Installment control.
/// [installments] == null means repeat indefinitely; otherwise it is the total number of
/// payments, including the first one that is created straight away.
class RecurrenceDraft {
  const RecurrenceDraft({required this.frequency, this.installments});
  final Frequency frequency;
  final int? installments;
  bool get isInstallment => installments != null;
}

/// The date after [from] for [frequency]. Months and years clamp to the last day
/// (31 Jan -> 28 Feb, 29 Feb 2028 -> 28 Feb 2029). [anchorDay] is the day of the month the series
/// keeps coming back to, so 31 Jan -> 28 Feb -> 31 Mar rather than drifting to the 28th.
DateTime nextOccurrence(DateTime from, Frequency frequency, {int? anchorDay}) {
  final d = DateTime(from.year, from.month, from.day);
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
