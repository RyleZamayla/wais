import '../../l10n/app_localizations.dart';
import '../db/providers.dart';
import '../db/repositories.dart';
import '../utils/streak.dart';
import 'reminder_scheduler.dart';

/// Schedules the daily reminder as it should be right now.
///
/// If today is already logged (a transaction, or a day marked "nothing to log") the first
/// notification is tomorrow's, so the reminder only speaks up when it is needed. While a streak
/// is alive the text mentions it.
Future<void> scheduleReminder({
  required ReminderScheduler scheduler,
  required AppLocalizations l,
  required Map<String, String>? settings,
  required List<TxRecord>? transactions,
  required DateTime now,
}) {
  final streak = transactions == null
      ? Streak.none
      : computeStreak(transactions: transactions, restDays: parseRestDays(settings?[SettingKeys.restDays]), today: now);
  final t = reminderTimeOf(settings);
  return scheduler.scheduleDaily(
    hour: t.hour,
    minute: t.minute,
    title: l.reminderTitle,
    body: streak.current > 0 ? l.reminderStreakBody(streak.current) : l.reminderBody,
    skipToday: streak.todayDone,
  );
}
