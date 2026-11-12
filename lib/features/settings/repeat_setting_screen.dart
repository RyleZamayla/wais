import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';

import '../../core/db/providers.dart';
import '../../core/db/repositories.dart';
import '../../core/db/tables.dart';
import '../../core/utils/recurrence.dart';
import '../../core/theme/app_theme.dart';
import '../../l10n/app_localizations.dart';
import '../transactions/transaction_pickers.dart';
import '../transactions/transaction_providers.dart';
import '../transactions/transaction_widgets.dart';

/// More > Repeat Setting: every repeating transaction and installment plan. Pause or resume
/// one, or delete it (the transactions it already made stay).
class RepeatSettingScreen extends ConsumerWidget {
  const RepeatSettingScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = AppLocalizations.of(context)!;
    final fmt = ref.watchMoney();
    final mc = Theme.of(context).extension<MoneyColors>()!;
    final rules = ref.watch(recurringProvider).value ?? const <RecurringInfo>[];
    final lookup = ref.watchTxLookup();
    final df = DateFormat.yMMMd(Localizations.localeOf(context).toString());
    final repo = ref.read(recurringRepoProvider);

    return Scaffold(
      appBar: AppBar(title: Text(l.repeatSetting)),
      body: rules.isEmpty
          ? EmptyNote(l.repeatEmpty)
          : ListView(padding: const EdgeInsets.only(bottom: 32), children: [
              for (final r in rules)
                ListTile(
                  leading: Icon(r.type == TxType.transfer ? Icons.swap_horiz : Icons.repeat, color: r.paused || r.isFinished ? mc.muted : null),
                  title: Text(
                    (r.note ?? '').trim().isNotEmpty ? r.note!.trim() : (r.type == TxType.transfer ? l.transferLabel : (lookup.categories[r.categoryId]?.name ?? l.uncategorised)),
                  ),
                  subtitle: Text([
                    '${fmt.withSymbol(r.amount)} · ${_cadence(context, l, r)}',
                    if (r.installmentsTotal != null) l.repeatProgress(r.occurrences, r.installmentsTotal!),
                    r.isFinished ? l.repeatFinished : (r.paused ? l.repeatPaused : l.repeatNext(df.format(r.nextDate))),
                  ].join('\n')),
                  isThreeLine: true,
                  trailing: Row(mainAxisSize: MainAxisSize.min, children: [
                    Switch(value: !r.paused && !r.isFinished, onChanged: r.isFinished ? null : (on) => repo.setPaused(r.id, !on)),
                    IconButton(
                      tooltip: l.delete,
                      icon: const Icon(Icons.delete_outline),
                      onPressed: () async {
                        final ok = await showDialog<bool>(
                          context: context,
                          builder: (ctx) => AlertDialog(
                            title: Text(l.deleteRepeatTitle),
                            content: Text(l.deleteRepeatBody),
                            actions: [
                              TextButton(onPressed: () => Navigator.pop(ctx, false), child: Text(l.cancel)),
                              TextButton(onPressed: () => Navigator.pop(ctx, true), child: Text(l.delete, style: const TextStyle(color: AppColors.expenseRed))),
                            ],
                          ),
                        );
                        if (ok == true) await repo.delete(r.id);
                      },
                    ),
                  ]),
                ),
            ]),
    );
  }
}

/// "Monthly", or for a weekday rule "First Monday monthly" / "Fridays weekly".
String _cadence(BuildContext context, AppLocalizations l, RecurringInfo r) {
  final p = r.weekdayPattern;
  final freq = frequencyLabel(l, r.frequency);
  if (p == null || r.frequency == Frequency.daily) return freq;
  final day = weekdayName(context, p.weekday);
  return r.frequency == Frequency.weekly ? '$day · $freq' : '${ordinalLabel(l, p.nth)} $day · $freq';
}
