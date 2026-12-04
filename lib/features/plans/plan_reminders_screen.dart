import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/db/providers.dart';
import '../../core/theme/app_theme.dart';
import '../../l10n/app_localizations.dart';

/// Plans > Reminders: switch the notifications on, say how long before and at what time.
class PlanRemindersScreen extends ConsumerStatefulWidget {
  const PlanRemindersScreen({super.key});

  @override
  ConsumerState<PlanRemindersScreen> createState() => _PlanRemindersScreenState();
}

class _PlanRemindersScreenState extends ConsumerState<PlanRemindersScreen> {
  static const dayOptions = [0, 1, 2, 3, 7];
  bool _denied = false;

  Future<void> _toggle(bool on) async {
    if (on) {
      if (!await ref.read(reminderSchedulerProvider).requestPermission()) {
        if (mounted) setState(() => _denied = true);
        return;
      }
      setState(() => _denied = false);
    }
    await ref.putSetting(SettingKeys.planRemindersEnabled, on ? '1' : '0');
  }

  Future<void> _pickTime() async {
    final t = planReminderSettingsOf(ref.read(settingsMapProvider).value);
    final picked = await showTimePicker(context: context, initialTime: TimeOfDay(hour: t.hour, minute: t.minute));
    if (picked == null) return;
    await ref.putSetting(SettingKeys.planReminderHour, '${picked.hour}');
    await ref.putSetting(SettingKeys.planReminderMinute, '${picked.minute}');
  }

  Future<void> _pickDays() async {
    final l = AppLocalizations.of(context)!;
    final current = planReminderSettingsOf(ref.read(settingsMapProvider).value).days;
    final picked = await showDialog<int>(
      context: context,
      builder: (ctx) => SimpleDialog(
        title: Text(l.planRemindersWhenPick),
        children: [
          for (final d in dayOptions)
            SimpleDialogOption(
              key: Key('plan-reminder-days-$d'),
              onPressed: () => Navigator.pop(ctx, d),
              child: Row(children: [
                Expanded(child: Text(_daysText(l, d))),
                if (d == current) Icon(Icons.check, color: Theme.of(ctx).colorScheme.primary),
              ]),
            ),
        ],
      ),
    );
    if (picked != null) await ref.putSetting(SettingKeys.planReminderDays, '$picked');
  }

  String _daysText(AppLocalizations l, int d) => d == 0 ? l.planRemindersOnDay : l.planRemindersDaysBefore(d);

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context)!;
    final settings = ref.watch(settingsMapProvider).value;
    final enabled = flagOfOptIn(settings, SettingKeys.planRemindersEnabled);
    final t = planReminderSettingsOf(settings);
    return Scaffold(
      appBar: AppBar(title: Text(l.planRemindersTitle)),
      body: ListView(children: [
        Padding(padding: const EdgeInsets.fromLTRB(16, 8, 16, 8), child: Text(l.planRemindersIntro, style: TextStyle(color: context.mc.muted))),
        SwitchListTile(
          key: const Key('plan-reminders-switch'),
          secondary: const Icon(Icons.notifications_none),
          title: Text(l.planRemindersEnable),
          value: enabled,
          onChanged: _toggle,
        ),
        if (_denied) Padding(padding: const EdgeInsets.fromLTRB(16, 0, 16, 8), child: Text(l.reminderDenied, style: TextStyle(color: context.mc.warn))),
        ListTile(
          key: const Key('plan-reminders-days'),
          enabled: enabled,
          leading: const Icon(Icons.event_available_outlined),
          title: Text(l.planRemindersWhen),
          trailing: Text(_daysText(l, t.days), style: const TextStyle(fontSize: 16)),
          onTap: enabled ? _pickDays : null,
        ),
        ListTile(
          enabled: enabled,
          leading: const Icon(Icons.schedule),
          title: Text(l.planRemindersTime),
          trailing: Text(TimeOfDay(hour: t.hour, minute: t.minute).format(context), style: const TextStyle(fontSize: 16)),
          onTap: enabled ? _pickTime : null,
        ),
      ]),
    );
  }
}
