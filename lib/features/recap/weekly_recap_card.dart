import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';

import '../../core/db/providers.dart';
import '../../core/theme/app_theme.dart';
import '../../core/utils/weekly_recap.dart';
import '../../l10n/app_localizations.dart';

String _weekKey(DateTime d) => '${d.year}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}';

/// A card on the Trans tab looking back at the last full week. It shows until the user closes
/// it, and comes back with the next week's figures.
class WeeklyRecapCard extends ConsumerWidget {
  const WeeklyRecapCard({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = AppLocalizations.of(context)!;
    final mc = Theme.of(context).extension<MoneyColors>()!;
    final fmt = ref.watchMoney();
    final locale = Localizations.localeOf(context).toString();
    final txs = ref.watch(allTransactionsProvider).value;
    final settings = ref.watch(settingsMapProvider).value;
    final categories = ref.watch(allCategoriesProvider).value;
    final budgets = ref.watch(budgetsProvider).value;
    if (txs == null || settings == null || categories == null || budgets == null) return const SizedBox.shrink();

    final recap = computeWeeklyRecap(
      transactions: txs, categories: categories, budgets: budgets, today: ref.watch(clockProvider)(),
      firstWeekday: firstWeekdayOf(settings), monthStartDay: monthStartDayOf(settings),
    );
    if (recap == null || settings[SettingKeys.recapDismissed] == _weekKey(recap.weekStart)) return const SizedBox.shrink();

    final days = DateFormat.MMMd(locale);
    final change = recap.changePercent;
    final top = recap.topCategoryId == null ? null : categories.where((c) => c.id == recap.topCategoryId).firstOrNull;
    final budget = recap.budget;
    final lines = <String>[
      if (change != null) (change == 0 ? l.recapSame : (change > 0 ? l.recapMore(change) : l.recapLess(-change))),
      if (top != null) l.recapTop(top.name, fmt.withSymbol(recap.topCategorySpent)),
      if (budget != null) (budget.isOver ? l.recapBudgetOver(fmt.withSymbol(-budget.remaining)) : l.recapBudgetLeft(fmt.withSymbol(budget.remaining))),
    ];

    return Padding(
      padding: const EdgeInsets.fromLTRB(12, 4, 12, 4),
      child: Material(
        color: Theme.of(context).colorScheme.surfaceContainer,
        borderRadius: BorderRadius.circular(14),
        child: Padding(
          padding: const EdgeInsets.fromLTRB(14, 10, 4, 10),
          child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Padding(padding: const EdgeInsets.only(top: 2), child: Icon(Icons.insights_outlined, color: mc.muted)),
            const SizedBox(width: 10),
            Expanded(
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text('${l.recapTitle} · ${l.recapDates(days.format(recap.weekStart), days.format(recap.weekEnd))}', style: TextStyle(color: mc.muted, fontSize: 12)),
                const SizedBox(height: 2),
                Text(l.recapSpent(fmt.withSymbol(recap.spent)), style: const TextStyle(fontWeight: FontWeight.w600)),
                for (final line in lines) Text(line, style: TextStyle(color: mc.muted, fontSize: 12)),
              ]),
            ),
            IconButton(
              tooltip: l.recapDismiss,
              icon: const Icon(Icons.close, size: 20),
              onPressed: () => ref.putSetting(SettingKeys.recapDismissed, _weekKey(recap.weekStart)),
            ),
          ]),
        ),
      ),
    );
  }
}
