import '../../l10n/app_localizations.dart';
import '../db/providers.dart';
import '../db/repositories.dart';
import '../utils/inactivity.dart';
import 'reminder_scheduler.dart';

/// The notifications that should be scheduled now, with their text.
List<InactivityAlert> inactivityAlerts({
  required AppLocalizations l,
  required Map<String, String> settings,
  required List<AccountInfo> accounts,
  required List<TxRecord> transactions,
  required DateTime now,
}) {
  final t = inactivityTimeOf(settings);
  return [
    for (final n in planInactivityNotices(accounts: accounts, transactions: transactions, now: now, hour: t.hour, minute: t.minute))
      InactivityAlert(
        accountId: n.accountId,
        title: l.inactivityNotifTitle(n.accountName),
        body: l.inactivityNotifBody(n.days),
        when: n.when,
        weekly: n.weekly,
      ),
  ];
}
