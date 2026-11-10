import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../l10n/app_localizations.dart';
import '../db/providers.dart';

/// Whether background work (making due repeat transactions, ...) runs. Tests switch it off.
final backgroundTasksEnabledProvider = Provider<bool>((ref) => true);

/// Runs housekeeping when the app opens and each time it comes back to the foreground.
class AppLifecycleHooks extends ConsumerStatefulWidget {
  const AppLifecycleHooks({super.key, required this.child});
  final Widget child;

  @override
  ConsumerState<AppLifecycleHooks> createState() => _AppLifecycleHooksState();
}

class _AppLifecycleHooksState extends ConsumerState<AppLifecycleHooks> with WidgetsBindingObserver {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    WidgetsBinding.instance.addPostFrameCallback((_) => _runDueTasks());
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) _runDueTasks();
  }

  Future<void> _runDueTasks() async {
    if (!ref.read(backgroundTasksEnabledProvider)) return;
    try {
      await ref.read(recurringRepoProvider).generateDue(DateTime.now()); // repeat transactions that have come due
    } catch (_) {
      // Housekeeping must never stop the app from starting.
    }
    await _rearmReminder();
  }

  /// Schedules the daily reminder again, so it survives a reinstall or a change of time zone.
  /// Reads the settings once rather than watching them, so nothing is left listening.
  Future<void> _rearmReminder() async {
    try {
      final settings = ref.read(settingsRepoProvider);
      if (await settings.get(SettingKeys.reminderEnabled) != '1') return;
      final hour = await settings.get(SettingKeys.reminderHour);
      final minute = await settings.get(SettingKeys.reminderMinute);
      if (!mounted) return;
      final l = AppLocalizations.of(context);
      if (l == null) return;
      final t = reminderTimeOf({SettingKeys.reminderHour: hour ?? '', SettingKeys.reminderMinute: minute ?? ''});
      await ref.read(reminderSchedulerProvider).scheduleDaily(hour: t.hour, minute: t.minute, title: l.reminderTitle, body: l.reminderBody);
    } catch (_) {
      // Housekeeping must never stop the app from starting.
    }
  }

  @override
  Widget build(BuildContext context) => widget.child;
}
