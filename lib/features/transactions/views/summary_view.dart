import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/db/providers.dart';
import '../../../core/db/repositories.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/utils/budget.dart';
import '../../../core/utils/period.dart';
import '../../../core/utils/tx_aggregates.dart';
import '../../../l10n/app_localizations.dart';
import '../transaction_providers.dart';
import '../../tour/tour_targets.dart';
import '../export_sheet.dart';
import '../transaction_widgets.dart';

/// Expenses by account group, and how the month is going against the budget.
class SummaryView extends ConsumerWidget {
  const SummaryView({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = AppLocalizations.of(context)!;
    final fmt = ref.watchMoney();
    final mc = Theme.of(context).extension<MoneyColors>()!;
    final txs = ref.watchMonthTransactions();
    final groups = ref.watch(groupsProvider).value ?? const <AccountGroupInfo>[];
    final accounts = ref.watch(accountsProvider).value ?? const <AccountInfo>[];
    final byGroup = expenseByGroup(txs, accounts, groups);

    // The budget always looks at every expense, whatever the filter says.
    final range = ref.watchMonthRange();
    final all = ref.watch(allTransactionsProvider).value ?? const [];
    final spent = totalsOf(all.where((t) => range.contains(dateOnly(t.date)))).expense;
    final budget = totalBudget(ref.watch(budgetsProvider).value ?? const []);

    Widget card(String title, IconData icon, Widget child) => Container(
          margin: const EdgeInsets.fromLTRB(16, 4, 16, 12),
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(color: Theme.of(context).colorScheme.surfaceContainer, borderRadius: BorderRadius.circular(16)),
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Row(children: [Icon(icon, color: mc.muted, size: 20), const SizedBox(width: 8), Text(title, style: Theme.of(context).textTheme.titleMedium)]),
            const SizedBox(height: 12),
            child,
          ]),
        );

    return ListView(padding: const EdgeInsets.only(bottom: 96), children: [
      TotalsStrip(totals: totalsOf(txs)),
      card(
        l.summaryByGroup,
        Icons.account_balance_wallet_outlined,
        byGroup.isEmpty
            ? Text(l.summaryNoExpenses, style: TextStyle(color: mc.muted))
            : Column(children: [
                for (final e in byGroup)
                  // Tapping a group lists the expenses behind its total.
                  InkWell(
                    borderRadius: BorderRadius.circular(8),
                    onTap: () => context.push('/transactions/group/${e.group.id}'),
                    child: Padding(
                      padding: const EdgeInsets.symmetric(vertical: 8),
                      child: Row(children: [
                        Expanded(
                          child: Text(
                            e.group.name,
                            style: TextStyle(color: Theme.of(context).colorScheme.primary, decoration: TextDecoration.underline, decorationColor: Theme.of(context).colorScheme.primary),
                          ),
                        ),
                        Text(fmt.withSymbol(e.expense), style: TextStyle(color: mc.expense, fontWeight: FontWeight.w600)),
                        Icon(Icons.chevron_right, size: 20, color: mc.muted),
                      ]),
                    ),
                  ),
              ]),
      ),
      card(
        l.budgetTitle,
        Icons.price_check_outlined,
        budget <= 0
            ? Text(l.budgetNone, style: TextStyle(color: mc.muted))
            : BudgetBar(progress: computeBudget(budget: budget, spent: spent, range: range, today: DateTime.now())),
      ),
      Padding(
        padding: const EdgeInsets.fromLTRB(16, 0, 16, 0),
        child: OutlinedButton.icon(
          key: tourKey(TourTarget.exportButton),
          onPressed: () => showExportSheet(context),
          icon: const Icon(Icons.table_chart_outlined),
          label: Padding(padding: const EdgeInsets.symmetric(vertical: 12), child: Text(l.exportExcel)),
        ),
      ),
    ]);
  }
}

/// Remaining amount, a progress bar with a "Today" marker, and spent vs total.
class BudgetBar extends ConsumerWidget {
  const BudgetBar({super.key, required this.progress, this.remainingLabel});
  final BudgetProgress progress;

  /// Replaces the default "Remaining" caption (the Stats tab says "Remaining (monthly)").
  final String? remainingLabel;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = AppLocalizations.of(context)!;
    final fmt = ref.watchMoney();
    final mc = Theme.of(context).extension<MoneyColors>()!;
    final scheme = Theme.of(context).colorScheme;
    final p = progress;
    final barColor = p.isOver ? mc.expense : (p.aheadOfPace ? mc.warn : scheme.primary);
    final today = p.todayFraction;

    return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Text(p.isOver ? l.budgetOver : (remainingLabel ?? l.budgetRemaining), style: TextStyle(color: mc.muted, fontSize: 12)),
      Text(fmt.withSymbol(p.remaining), style: TextStyle(fontSize: 28, fontWeight: FontWeight.w700, color: p.isOver ? mc.expense : null)),
      const SizedBox(height: 12),
      LayoutBuilder(builder: (context, box) {
        final w = box.maxWidth;
        const labelWidth = 44.0;
        return SizedBox(
          height: 44,
          child: Stack(clipBehavior: Clip.none, children: [
            Positioned(
              left: 0,
              right: 0,
              top: 26,
              height: 12,
              child: ClipRRect(
                borderRadius: BorderRadius.circular(6),
                child: Stack(children: [
                  Container(color: context.mc.divider),
                  FractionallySizedBox(widthFactor: p.spentFraction, child: Container(color: barColor)),
                ]),
              ),
            ),
            if (today != null) ...[
              Positioned(
                left: (w * today - labelWidth / 2).clamp(0.0, w - labelWidth),
                top: 0,
                width: labelWidth,
                child: Text(l.budgetToday, textAlign: TextAlign.center, style: TextStyle(fontSize: 11, color: mc.muted)),
              ),
              Positioned(left: w * today - 1, top: 18, width: 2, height: 28, child: ColoredBox(color: scheme.onSurface)),
            ],
          ]),
        );
      }),
      const SizedBox(height: 8),
      // Wraps onto two lines when the text is large or the amounts are long, instead of overflowing.
      Wrap(alignment: WrapAlignment.spaceBetween, spacing: 12, runSpacing: 2, children: [
        Text('${l.budgetSpent} ${fmt.withSymbol(p.spent)}', style: TextStyle(color: mc.expense, fontSize: 13)),
        Text('${l.budgetTotal} ${fmt.withSymbol(p.budget)}', style: TextStyle(color: mc.muted, fontSize: 13)),
      ]),
      if (p.aheadOfPace && !p.isOver)
        Padding(padding: const EdgeInsets.only(top: 8), child: Text(l.budgetPace, style: TextStyle(color: context.mc.warn, fontSize: 12))),
    ]);
  }
}
