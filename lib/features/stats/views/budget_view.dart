import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/db/providers.dart';
import '../../../core/db/repositories.dart';
import '../../../core/db/tables.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/utils/budget.dart';
import '../../../core/utils/category_icons.dart';
import '../../../core/utils/event_budget.dart';
import '../../../core/utils/stats.dart';
import '../../../core/utils/tx_aggregates.dart';
import '../../../l10n/app_localizations.dart';
import '../../transactions/views/summary_view.dart';
import '../stats_providers.dart';

/// How the month is going against the monthly budget: the total, then each category that has one.
/// Budgets are monthly, so this view always works in months. Event budgets are on their own page
/// (see [EventBudgetsView]).
class BudgetView extends ConsumerWidget {
  const BudgetView({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = AppLocalizations.of(context)!;
    final fmt = ref.watchMoney();
    final mc = Theme.of(context).extension<MoneyColors>()!;
    final scheme = Theme.of(context).colorScheme;
    final range = ref.watchStatsRange(asType: StatsPeriodType.month);
    final events = ref.watch(eventsProvider).value ?? const <EventInfo>[];
    final rangeTxs = ref.watchTransactionsIn(range);
    // Spending on events set to stay out of the monthly budget is not counted here.
    final txs = withoutExcludedEvents(rangeTxs, events);
    // What the left-out events spent this month, so the switch has a visible effect.
    final excludedIds = {
      for (final e in events)
        if (e.excludeFromMonthly) e.id,
    };
    final leftOut = rangeTxs
        .where(
          (t) => t.type == TxType.expense && excludedIds.contains(t.eventId),
        )
        .fold<int>(0, (s, t) => s + t.amount);
    final categories = ref.watchCategoryMap();
    final budgets = ref.watch(budgetsProvider).value ?? const [];
    final total = totalBudget(budgets);
    final spent = totalsOf(txs).expense; // includes transfer fees
    final breakdown = categoryBudgetBreakdown(
      budgets: budgets,
      categories: categories,
      monthTxs: txs,
    );

    Widget settingButton({bool filled = false}) => filled
        ? FilledButton.icon(
            onPressed: () => context.push('/more/budget'),
            icon: const Icon(Icons.tune, size: 18),
            label: Text(l.budgetSetting),
          )
        : OutlinedButton.icon(
            onPressed: () => context.push('/more/budget'),
            icon: const Icon(Icons.tune, size: 18),
            label: Text(l.budgetSetting),
          );

    final leftOutNote = Padding(
      padding: const EdgeInsets.only(top: 12),
      child: Row(
        children: [
          Icon(Icons.celebration_outlined, size: 16, color: mc.muted),
          const SizedBox(width: 6),
          Expanded(
            child: Text(
              l.budgetEventsLeftOut(fmt.withSymbol(leftOut)),
              style: TextStyle(color: mc.muted, fontSize: 12),
            ),
          ),
        ],
      ),
    );

    final card = Container(
      margin: const EdgeInsets.fromLTRB(16, 4, 16, 12),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: scheme.surfaceContainer,
        borderRadius: BorderRadius.circular(16),
      ),
      child: total <= 0
          ? Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  l.budgetNotSetShort,
                  style: Theme.of(context).textTheme.titleMedium,
                ),
                const SizedBox(height: 6),
                Text(l.budgetNone, style: TextStyle(color: mc.muted)),
                const SizedBox(height: 12),
                settingButton(filled: true),
                if (leftOut > 0) leftOutNote,
              ],
            )
          : Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Align(alignment: Alignment.centerRight, child: settingButton()),
                const SizedBox(height: 4),
                BudgetBar(
                  progress: computeBudget(
                    budget: total,
                    spent: spent,
                    range: range,
                    today: DateTime.now(),
                  ),
                  remainingLabel: l.budgetRemainingMonthly,
                ),
                if (leftOut > 0) leftOutNote,
              ],
            ),
    );

    Widget categoryRow(CategoryBudgetRow r) {
      final color = r.isOver
          ? mc.expense
          : (r.fraction > 0.8
                ? const Color(0xFFFFB454)
                : Color(r.category.colorValue));
      return Padding(
        padding: const EdgeInsets.fromLTRB(16, 10, 16, 10),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(
                  categoryIcon(r.category.iconIndex),
                  size: 20,
                  color: Color(r.category.colorValue),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    r.category.name,
                    style: const TextStyle(fontSize: 16),
                  ),
                ),
                Text(
                  l.budgetOfBudget(
                    fmt.withSymbol(r.spent),
                    fmt.withSymbol(r.budget),
                  ),
                  style: TextStyle(color: mc.muted, fontSize: 13),
                ),
              ],
            ),
            const SizedBox(height: 8),
            ClipRRect(
              borderRadius: BorderRadius.circular(4),
              child: LinearProgressIndicator(
                value: r.fraction,
                minHeight: 7,
                color: color,
                backgroundColor: AppColors.divider,
              ),
            ),
            const SizedBox(height: 4),
            Text(
              r.isOver
                  ? '${l.budgetOver} ${fmt.withSymbol(-r.remaining)}'
                  : '${l.budgetRemaining} ${fmt.withSymbol(r.remaining)}',
              style: TextStyle(
                fontSize: 12,
                color: r.isOver ? mc.expense : mc.muted,
              ),
            ),
          ],
        ),
      );
    }

    return ListView(
      padding: const EdgeInsets.only(bottom: 32),
      children: [
        card,
        if (breakdown.rows.isNotEmpty) ...[
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 4, 16, 4),
            child: Text(
              l.budgetByCategory,
              style: TextStyle(color: mc.muted, fontSize: 12),
            ),
          ),
          for (final r in breakdown.rows) categoryRow(r),
        ],
        if (breakdown.rows.isNotEmpty && breakdown.notBudgeted > 0)
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 10, 16, 10),
            child: Row(
              children: [
                Icon(Icons.help_outline, size: 20, color: mc.muted),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    l.budgetNotBudgeted,
                    style: const TextStyle(fontSize: 16),
                  ),
                ),
                Text(
                  fmt.withSymbol(breakdown.notBudgeted),
                  style: TextStyle(
                    color: mc.expense,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ],
            ),
          ),
      ],
    );
  }
}
