import '../db/repositories.dart';
import '../db/tables.dart';
import 'period.dart';

/// A notification to schedule for one plan step that is coming up (or overdue).
class PlanReminderNotice {
  const PlanReminderNotice({required this.plan, required this.entry, required this.when, required this.overdue});
  final PlanInfo plan;
  final PlanEntryInfo entry;

  /// When to show it (local time).
  final DateTime when;

  /// The step was due before today. At most one of these is made per plan.
  final bool overdue;
}

/// How many notifications are scheduled at most. The phone allows about 64 pending ones in all, and
/// the daily reminder and the inactive-account alerts need room too.
const int kMaxPlanReminders = 30;

/// Steps worth a reminder: money you pay, a payment you are waiting for, or the pot you take. Steps
/// that only record money you handed over or took (deposits, withdrawals, dividends), extra
/// payments, and what other members owe you in a circle you run, never are.
bool _worthReminding(PlanInfo plan, PlanEntryInfo e) {
  if (e.paid) return false;
  return switch (e.kind) {
    PlanEntryKind.instalment => plan.kind == PlanKind.loanBorrowed || plan.kind == PlanKind.loanLent,
    PlanEntryKind.contribution => plan.kind == PlanKind.circle || plan.kind == PlanKind.coop,
    PlanEntryKind.payout => plan.kind == PlanKind.circle,
    _ => false,
  };
}

/// The reminders to have scheduled right now.
///
/// A step is announced [daysBefore] days ahead (0 = on the day) at [hour]:[minute]. If that moment
/// has already gone but the step is not yet due, the reminder is for the next [hour]:[minute] as
/// long as that is still on or before the due day. A step that is already overdue gets one
/// reminder at the next [hour]:[minute] (only the earliest one per plan, so a long-ignored plan does
/// not flood the phone). The soonest [limit] are kept.
List<PlanReminderNotice> planReminderNotices({
  required List<PlanInfo> plans,
  required List<PlanEntryInfo> entries,
  required DateTime now,
  required int hour,
  required int minute,
  required int daysBefore,
  int limit = kMaxPlanReminders,
}) {
  final today = dateOnly(now);
  var nextTime = DateTime(now.year, now.month, now.day, hour, minute);
  if (!nextTime.isAfter(now)) nextTime = DateTime(now.year, now.month, now.day + 1, hour, minute);

  final byPlan = <int, List<PlanEntryInfo>>{};
  for (final e in entries) {
    byPlan.putIfAbsent(e.planId, () => []).add(e);
  }
  final out = <PlanReminderNotice>[];
  for (final plan in plans) {
    final mine = (byPlan[plan.id] ?? const <PlanEntryInfo>[]).where((e) => _worthReminding(plan, e)).toList()
      ..sort((a, b) {
        final c = a.dueDate.compareTo(b.dueDate);
        return c != 0 ? c : a.seq.compareTo(b.seq);
      });
    var overdueDone = false;
    for (final e in mine) {
      final due = dateOnly(e.dueDate);
      if (due.isBefore(today)) {
        if (overdueDone) continue;
        overdueDone = true;
        out.add(PlanReminderNotice(plan: plan, entry: e, when: nextTime, overdue: true));
        continue;
      }
      final ideal = DateTime(due.year, due.month, due.day - daysBefore, hour, minute);
      if (ideal.isAfter(now)) {
        out.add(PlanReminderNotice(plan: plan, entry: e, when: ideal, overdue: false));
      } else if (!dateOnly(nextTime).isAfter(due)) {
        out.add(PlanReminderNotice(plan: plan, entry: e, when: nextTime, overdue: false));
      }
    }
  }
  out.sort((a, b) {
    final c = a.when.compareTo(b.when);
    return c != 0 ? c : a.entry.id.compareTo(b.entry.id);
  });
  return out.take(limit).toList();
}
