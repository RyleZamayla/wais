import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/db/providers.dart';
import '../../core/services/reminder_sync.dart';
import '../../core/theme/app_theme.dart';
import '../../l10n/app_localizations.dart';

/// More > Alarm Setting: a daily reminder to record income and expenses.
class AlarmScreen extends ConsumerStatefulWidget {
  const AlarmScreen({super.key});

  @override
  ConsumerState<AlarmScreen> createState() => _AlarmScreenState();
}

class _AlarmScreenState extends ConsumerState<AlarmScreen> {
  bool _denied = false;

  Future<void> _schedule() {
    final l = AppLocalizations.of(context)!;
    return scheduleReminder(
      scheduler: ref.read(reminderSchedulerProvider),
      l: l,
      settings: ref.read(settingsMapProvider).value,
      transactions: ref.read(allTransactionsProvider).value,
      now: ref.read(clockProvider)(),
    );
  }

  Future<void> _toggle(bool on) async {
    final scheduler = ref.read(reminderSchedulerProvider);
    if (on) {
      if (!await scheduler.requestPermission()) {
        if (mounted) setState(() => _denied = true);
        return;
      }
      setState(() => _denied = false);
      await ref.putSetting(SettingKeys.reminderEnabled, '1');
      await _schedule();
    } else {
      await ref.putSetting(SettingKeys.reminderEnabled, '0');
      await scheduler.cancel();
    }
  }

  Future<void> _pickTime() async {
    final t = reminderTimeOf(ref.read(settingsMapProvider).value);
    final picked = await showTimePicker(context: context, initialTime: TimeOfDay(hour: t.hour, minute: t.minute));
    if (picked == null) return;
    await ref.putSetting(SettingKeys.reminderHour, '${picked.hour}');
    await ref.putSetting(SettingKeys.reminderMinute, '${picked.minute}');
    if (flagOfOptIn(ref.read(settingsMapProvider).value, SettingKeys.reminderEnabled)) await _schedule();
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context)!;
    final settings = ref.watch(settingsMapProvider).value;
    final enabled = flagOfOptIn(settings, SettingKeys.reminderEnabled);
    final t = reminderTimeOf(settings);
    return Scaffold(
      appBar: AppBar(title: Text(l.alarmSetting)),
      body: ListView(children: [
        Padding(padding: const EdgeInsets.fromLTRB(16, 8, 16, 8), child: Text(l.alarmIntro, style: const TextStyle(color: AppColors.muted))),
        SwitchListTile(secondary: const Icon(Icons.notifications_none), title: Text(l.reminderEnable), value: enabled, onChanged: _toggle),
        if (_denied)
          Padding(padding: const EdgeInsets.fromLTRB(16, 0, 16, 8), child: Text(l.reminderDenied, style: const TextStyle(color: Color(0xFFFFB454)))),
        ListTile(
          enabled: enabled,
          leading: const Icon(Icons.schedule),
          title: Text(l.reminderTime),
          trailing: Text(TimeOfDay(hour: t.hour, minute: t.minute).format(context), style: const TextStyle(fontSize: 16)),
          onTap: enabled ? _pickTime : null,
        ),
      ]),
    );
  }
}
