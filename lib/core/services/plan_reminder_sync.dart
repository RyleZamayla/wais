import 'package:intl/intl.dart';

import '../../l10n/app_localizations.dart';
import '../db/providers.dart';
import '../db/repositories.dart';
import '../db/tables.dart';
import '../utils/plan_reminders.dart';
import 'reminder_scheduler.dart';

/// The plan notifications that should be scheduled now, with their text.
List<PlanReminder> planReminders({
  required AppLocalizations l,
  required Map<String, String> settings,
  required List<PlanInfo> plans,
  required List<PlanEntryInfo> entries,
  required DateTime now,
}) {
  final t = planReminderSettingsOf(settings);
  final fmt = moneyOf(settings);
  final df = DateFormat.MMMd(l.localeName);
  return [
    for (final n in planReminderNotices(plans: plans, entries: entries, now: now, hour: t.hour, minute: t.minute, daysBefore: t.days))
      PlanReminder(
        entryId: n.entry.id,
        title: switch ((n.plan.kind, n.entry.kind)) {
          (PlanKind.loanLent, _) => l.planNotifExpect(n.plan.name),
          (_, PlanEntryKind.payout) => l.planNotifPot(n.plan.name),
          _ => l.planNotifPay(n.plan.name),
        },
        body: n.overdue
            ? l.planNotifBodyOverdue(fmt.withSymbol(n.entry.amount), df.format(n.entry.dueDate))
            : l.planNotifBody(fmt.withSymbol(n.entry.amount), df.format(n.entry.dueDate)),
        when: n.when,
      ),
  ];
}
