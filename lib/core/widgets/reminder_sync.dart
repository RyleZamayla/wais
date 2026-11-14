import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../l10n/app_localizations.dart';
import '../db/providers.dart';
import '../services/reminder_sync.dart';
import '../utils/streak.dart';

/// Keeps the daily reminder in step with what has been logged. While the reminder is on, it is
/// scheduled again when the app opens or comes back to the foreground, and whenever today becomes
/// logged (or stops being) or the streak changes. Switching the reminder on or changing its time
/// is handled by the Reminder screen itself.
class ReminderSync extends ConsumerStatefulWidget {
  const ReminderSync({super.key, required this.child});
  final Widget child;

  @override
  ConsumerState<ReminderSync> createState() => _ReminderSyncState();
}

class _ReminderSyncState extends ConsumerState<ReminderSync> with WidgetsBindingObserver {
  /// What the reminder was last scheduled for, to act only on a change. Null forces a new schedule.
  String? _last;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    // A new day may have begun, or the phone's time zone changed, while the app was away.
    if (state == AppLifecycleState.resumed && mounted) setState(() => _last = null);
  }

  @override
  Widget build(BuildContext context) {
    final settings = ref.watch(settingsMapProvider).value;
    final txs = ref.watch(allTransactionsProvider).value;
    final now = ref.watch(clockProvider)();
    if (settings != null && txs != null) {
      final streak = computeStreak(transactions: txs, restDays: parseRestDays(settings[SettingKeys.restDays]), today: now);
      final signature = '${streak.todayDone}|${streak.current}';
      if (signature != _last) {
        _last = signature;
        if (flagOfOptIn(settings, SettingKeys.reminderEnabled)) {
          final l = AppLocalizations.of(context);
          if (l != null) {
            final scheduler = ref.read(reminderSchedulerProvider);
            WidgetsBinding.instance.addPostFrameCallback((_) async {
              try {
                await scheduleReminder(scheduler: scheduler, l: l, settings: settings, transactions: txs, now: now);
              } catch (_) {
                // A reminder that cannot be scheduled must never get in the way of the app.
              }
            });
          }
        }
      }
    }
    return widget.child;
  }
}
