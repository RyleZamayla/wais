import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';

import '../../core/db/providers.dart';
import '../../core/db/repositories.dart';
import '../../core/theme/app_theme.dart';
import '../../core/utils/inactivity.dart';
import '../../l10n/app_localizations.dart';

/// More > Inactive accounts: warns before an account sits unused for so long that the bank or
/// e-wallet could freeze or close it. Each account has its own number of days.
class InactivityScreen extends ConsumerStatefulWidget {
  const InactivityScreen({super.key});

  @override
  ConsumerState<InactivityScreen> createState() => _InactivityScreenState();
}

class _InactivityScreenState extends ConsumerState<InactivityScreen> {
  static const dayOptions = [7, 14, 30, 60, 90, 120, 180, 365];
  static const defaultDays = 30;
  bool _denied = false;

  Future<void> _toggle(bool on) async {
    if (on) {
      if (!await ref.read(reminderSchedulerProvider).requestPermission()) {
        if (mounted) setState(() => _denied = true);
        return;
      }
      setState(() => _denied = false);
    }
    await ref.putSetting(SettingKeys.inactivityEnabled, on ? '1' : '0');
  }

  Future<void> _pickTime() async {
    final t = inactivityTimeOf(ref.read(settingsMapProvider).value);
    final picked = await showTimePicker(context: context, initialTime: TimeOfDay(hour: t.hour, minute: t.minute));
    if (picked == null) return;
    await ref.putSetting(SettingKeys.inactivityHour, '${picked.hour}');
    await ref.putSetting(SettingKeys.inactivityMinute, '${picked.minute}');
  }

  Future<void> _watch(AccountInfo a, bool on) => ref
      .read(accountRepoProvider)
      .setInactivityAlert(a.id, days: on ? (a.inactivityDays ?? defaultDays) : null, since: on ? (a.inactivitySince ?? ref.read(clockProvider)()) : null);

  Future<void> _pickDays(AccountInfo a) async {
    final l = AppLocalizations.of(context)!;
    final current = a.inactivityDays ?? defaultDays;
    final options = {...dayOptions, current}.toList()..sort();
    final picked = await showDialog<int>(
      context: context,
      builder: (ctx) => SimpleDialog(
        title: Text(l.inactivityAfterTitle),
        children: [
          for (final d in options)
            SimpleDialogOption(
              onPressed: () => Navigator.pop(ctx, d),
              child: Row(children: [
                Expanded(child: Text(l.inactivityDaysOption(d))),
                if (d == current) Icon(Icons.check, color: Theme.of(ctx).colorScheme.primary),
              ]),
            ),
        ],
      ),
    );
    if (picked == null || picked == a.inactivityDays) return;
    // A new limit counts from the last transaction, not from when the alert was first switched on.
    await ref.read(accountRepoProvider).setInactivityAlert(a.id, days: picked, since: a.inactivitySince ?? ref.read(clockProvider)());
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context)!;
    final settings = ref.watch(settingsMapProvider).value;
    final accounts = (ref.watch(accountsProvider).value ?? const <AccountInfo>[]).where((a) => !a.hidden).toList();
    final txs = ref.watch(allTransactionsProvider).value ?? const [];
    final enabled = flagOfOptIn(settings, SettingKeys.inactivityEnabled);
    final t = inactivityTimeOf(settings);
    final last = lastActivityByAccount(txs, ref.watch(clockProvider)());
    final df = DateFormat.yMMMd(Localizations.localeOf(context).toString());
    return Scaffold(
      appBar: AppBar(title: Text(l.inactivitySetting)),
      body: ListView(children: [
        Padding(padding: const EdgeInsets.fromLTRB(16, 8, 16, 8), child: Text(l.inactivityIntro, style: TextStyle(color: context.mc.muted))),
        SwitchListTile(secondary: const Icon(Icons.notifications_none), title: Text(l.inactivityEnable), value: enabled, onChanged: _toggle),
        if (_denied)
          Padding(padding: const EdgeInsets.fromLTRB(16, 0, 16, 8), child: Text(l.reminderDenied, style: TextStyle(color: context.mc.warn))),
        ListTile(
          enabled: enabled,
          leading: const Icon(Icons.schedule),
          title: Text(l.inactivityTime),
          trailing: Text(TimeOfDay(hour: t.hour, minute: t.minute).format(context), style: const TextStyle(fontSize: 16)),
          onTap: enabled ? _pickTime : null,
        ),
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 20, 16, 4),
          child: Text(l.inactivityAccounts, style: TextStyle(color: context.mc.muted, fontWeight: FontWeight.w600)),
        ),
        if (accounts.isEmpty)
          Padding(padding: const EdgeInsets.all(16), child: Text(l.inactivityNoAccounts, style: TextStyle(color: context.mc.muted))),
        for (final a in accounts)
          SwitchListTile(
            key: ValueKey('inactivity-${a.id}'),
            title: Text(a.name),
            subtitle: Text([
              if (a.inactivityDays != null) l.inactivityAfter(a.inactivityDays!),
              last[a.id] == null ? l.inactivityNoActivity : l.inactivityLast(df.format(last[a.id]!)),
            ].join(' · ')),
            value: a.inactivityDays != null,
            onChanged: enabled ? (v) => _watch(a, v) : null,
            secondary: IconButton(
              tooltip: l.inactivityAfterTitle,
              icon: const Icon(Icons.timelapse),
              onPressed: enabled && a.inactivityDays != null ? () => _pickDays(a) : null,
            ),
          ),
      ]),
    );
  }
}
