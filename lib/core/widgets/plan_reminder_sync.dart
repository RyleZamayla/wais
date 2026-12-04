import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../l10n/app_localizations.dart';
import '../db/providers.dart';
import '../services/plan_reminder_sync.dart';

/// Keeps the plan notifications in step with the plans. They are planned again when the app opens
/// or comes back to the foreground (a new day may have begun), and whenever a plan, a payment, the
/// on/off switch or the timing changes. While the feature is off, anything left scheduled is cleared.
class PlanReminderSync extends ConsumerStatefulWidget {
  const PlanReminderSync({super.key, required this.child});
  final Widget child;

  @override
  ConsumerState<PlanReminderSync> createState() => _PlanReminderSyncState();
}

class _PlanReminderSyncState extends ConsumerState<PlanReminderSync> with WidgetsBindingObserver {
  /// What was last scheduled, to act only on a change. Null forces a new schedule.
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
    if (state == AppLifecycleState.resumed && mounted) setState(() => _last = null);
  }

  @override
  Widget build(BuildContext context) {
    final settings = ref.watch(settingsMapProvider).value;
    final plans = ref.watch(plansProvider).value;
    final entries = ref.watch(planEntriesProvider).value;
    final now = ref.watch(clockProvider)();
    final l = AppLocalizations.of(context);
    if (settings != null && plans != null && entries != null && l != null) {
      final scheduler = ref.read(reminderSchedulerProvider);
      if (!flagOfOptIn(settings, SettingKeys.planRemindersEnabled)) {
        if (_last != 'off') {
          _last = 'off';
          WidgetsBinding.instance.addPostFrameCallback((_) async {
            try {
              await scheduler.cancelPlanReminders();
            } catch (_) {
              // Clearing notifications must never get in the way of the app.
            }
          });
        }
      } else {
        final reminders = planReminders(l: l, settings: settings, plans: plans, entries: entries, now: now);
        final signature = [for (final r in reminders) '${r.entryId}|${r.when.toIso8601String()}|${r.title}|${r.body}'].join(';');
        if (signature != _last) {
          _last = signature;
          WidgetsBinding.instance.addPostFrameCallback((_) async {
            try {
              await scheduler.schedulePlanReminders(reminders);
            } catch (_) {
              // A notification that cannot be scheduled must never get in the way of the app.
            }
          });
        }
      }
    }
    return widget.child;
  }
}
