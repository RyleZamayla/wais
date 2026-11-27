import '../db/repositories.dart';

/// An account that is due an inactivity notification, and when to show it.
class InactivityNotice {
  const InactivityNotice({required this.accountId, required this.accountName, required this.days, required this.when, required this.weekly});
  final int accountId, days;
  final String accountName;
  final DateTime when;

  /// True when the account is already past its limit: the notification then repeats weekly
  /// until something is logged, instead of arriving once on the day it falls due.
  final bool weekly;
}

/// The latest day each account was used: a transaction that is not in the future, on the account
/// or as the destination of a transfer.
Map<int, DateTime> lastActivityByAccount(List<TxRecord> transactions, DateTime now) {
  final last = <int, DateTime>{};
  void see(int? id, DateTime d) {
    if (id == null) return;
    final seen = last[id];
    if (seen == null || d.isAfter(seen)) last[id] = d;
  }

  for (final t in transactions) {
    if (t.date.isAfter(now)) continue;
    see(t.accountId, t.date);
    see(t.toAccountId, t.date);
  }
  return last;
}

/// The notifications to have scheduled right now, one per watched account.
///
/// An account counts from its last transaction (or from the day the alert was switched on if it has
/// none). The notice falls due [InactivityNotice.days] days later at [hour]:[minute]. If that moment
/// has passed already, the notice is for the next [hour]:[minute] and repeats weekly. Hidden accounts
/// and accounts with the alert off are skipped.
List<InactivityNotice> planInactivityNotices({
  required List<AccountInfo> accounts,
  required List<TxRecord> transactions,
  required DateTime now,
  required int hour,
  required int minute,
}) {
  final last = lastActivityByAccount(transactions, now);
  final notices = <InactivityNotice>[];
  for (final a in accounts) {
    final days = a.inactivityDays;
    if (days == null || days <= 0 || a.hidden) continue;
    final candidates = [if (last[a.id] != null) last[a.id]!, if (a.inactivitySince != null) a.inactivitySince!];
    if (candidates.isEmpty) continue;
    final start = candidates.reduce((x, y) => x.isAfter(y) ? x : y);
    final due = DateTime(start.year, start.month, start.day + days, hour, minute);
    if (due.isAfter(now)) {
      notices.add(InactivityNotice(accountId: a.id, accountName: a.name, days: days, when: due, weekly: false));
    } else {
      var next = DateTime(now.year, now.month, now.day, hour, minute);
      if (!next.isAfter(now)) next = DateTime(now.year, now.month, now.day + 1, hour, minute);
      notices.add(InactivityNotice(accountId: a.id, accountName: a.name, days: days, when: next, weekly: true));
    }
  }
  return notices;
}
