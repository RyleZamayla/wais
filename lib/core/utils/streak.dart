import '../db/repositories.dart';
import 'period.dart';

/// How many days in a row the user has kept their records.
///
/// A day counts when it has a transaction the user made (repeat rules that run by themselves do
/// not count) or when the user marked it "nothing to log". Days after today never count.
class Streak {
  const Streak({required this.current, required this.longest, required this.todayDone});

  /// Consecutive counted days ending today, or ending yesterday while today is still open.
  final int current;
  final int longest;

  /// Today is already counted.
  final bool todayDone;

  static const none = Streak(current: 0, longest: 0, todayDone: false);
}

String _key(DateTime d) => '${d.year.toString().padLeft(4, '0')}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}';

/// The rest days saved in settings (see `SettingKeys.restDays`); anything unreadable is ignored.
Set<DateTime> parseRestDays(String? raw) {
  final out = <DateTime>{};
  for (final part in (raw ?? '').split(',')) {
    final d = DateTime.tryParse(part.trim());
    if (d != null) out.add(dateOnly(d));
  }
  return out;
}

/// The settings value for [days]: the most recent 400 only, so it never grows without end.
String encodeRestDays(Iterable<DateTime> days) {
  final sorted = days.map(dateOnly).toSet().toList()..sort();
  final recent = sorted.length > 400 ? sorted.sublist(sorted.length - 400) : sorted;
  return recent.map(_key).join(',');
}

/// The days that count towards the streak: days with a transaction made by hand, and rest days.
/// Repeat rules that run by themselves, and days after [today], do not count.
Set<DateTime> countedDays({required Iterable<TxRecord> transactions, required Set<DateTime> restDays, required DateTime today}) {
  final end = dateOnly(today);
  final endKey = dayKey(end);
  // One pass, and a new date object only for each new day (not for each transaction).
  final seen = <int>{};
  final out = <DateTime>{};
  for (final t in transactions) {
    if (t.recurringRuleId != null) continue;
    final k = dayKey(t.date);
    if (k <= endKey && seen.add(k)) out.add(DateTime(t.date.year, t.date.month, t.date.day));
  }
  for (final d in restDays) {
    if (!d.isAfter(end)) out.add(dateOnly(d));
  }
  return out;
}

Streak computeStreak({required Iterable<TxRecord> transactions, required Set<DateTime> restDays, required DateTime today}) =>
    streakOfDays(countedDays(transactions: transactions, restDays: restDays, today: today), today);

/// The streak for days already known to count (see [countedDays]).
Streak streakOfDays(Set<DateTime> counted, DateTime today) {
  final end = dateOnly(today);
  if (counted.isEmpty) return Streak.none;

  // Longest run anywhere in the history.
  final days = counted.toList()..sort();
  var longest = 1, run = 1;
  for (var i = 1; i < days.length; i++) {
    run = daysBetween(days[i - 1], days[i]) == 1 ? run + 1 : 1;
    if (run > longest) longest = run;
  }

  // Current run: today if counted, otherwise it may still be alive from yesterday.
  final todayDone = counted.contains(end);
  var cursor = todayDone ? end : DateTime(end.year, end.month, end.day - 1);
  var current = 0;
  while (counted.contains(cursor)) {
    current++;
    cursor = DateTime(cursor.year, cursor.month, cursor.day - 1);
  }
  return Streak(current: current, longest: longest, todayDone: todayDone);
}
