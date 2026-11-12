import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/db/providers.dart';
import '../../../core/db/tables.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/utils/stats.dart';
import '../../../l10n/app_localizations.dart';
import '../../transactions/transaction_widgets.dart';
import '../stats_providers.dart';
import '../stats_widgets.dart';

/// A donut of where the money went (or came from), then the categories ranked by amount.
/// Subcategories count under their parent. Tapping a category lists its transactions.
class StatsChartView extends ConsumerWidget {
  const StatsChartView({super.key, required this.kind});
  final TxType kind; // income or expense

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = AppLocalizations.of(context)!;
    final fmt = ref.watchMoney();
    final mc = Theme.of(context).extension<MoneyColors>()!;
    final range = ref.watchStatsRange();
    final txs = ref.watchTransactionsIn(range);
    final categories = ref.watchCategoryMap();
    final shares = categoryShares(txs, kind, categories);
    if (shares.isEmpty) return ListView(children: [EmptyNote(l.noTransactionsPeriod)]);

    final total = shares.fold<int>(0, (s, e) => s + e.amount);
    String percent(double f) => '${(f * 100).round()}%';

    return ListView(padding: const EdgeInsets.only(bottom: 32), children: [
      SizedBox(
        height: 250,
        child: Stack(alignment: Alignment.center, children: [
          PieChart(PieChartData(
            sectionsSpace: 2,
            centerSpaceRadius: 74,
            // Tapping a slice opens that category, the same as tapping its row below.
            pieTouchData: PieTouchData(touchCallback: (event, response) {
              final index = response?.touchedSection?.touchedSectionIndex ?? -1;
              if (event is FlTapUpEvent && index >= 0 && index < shares.length) {
                context.push('/stats/category?type=${kind.name}&id=${shares[index].id}');
              }
            }),
            sections: [
              for (final s in shares)
                () {
                  final color = shareColor(s.id, categories);
                  final dark = ThemeData.estimateBrightnessForColor(color) == Brightness.dark;
                  return PieChartSectionData(
                    value: s.amount.toDouble(),
                    color: color,
                    radius: 46,
                    // Small slices go without a label: it would not fit. The list has every figure.
                    showTitle: s.fraction >= 0.06,
                    title: percent(s.fraction),
                    titleStyle: TextStyle(fontSize: 12, fontWeight: FontWeight.w700, color: dark ? Colors.white : Colors.black87),
                  );
                }(),
            ],
          )),
          Column(mainAxisSize: MainAxisSize.min, children: [
            Text(kind == TxType.income ? l.typeIncome : l.typeExpense, style: TextStyle(color: mc.muted, fontSize: 12)),
            const SizedBox(height: 2),
            Text(fmt.withSymbol(total), style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w700)),
          ]),
        ]),
      ),
      const Divider(height: 1),
      for (final s in shares)
        InkWell(
          onTap: () => context.push('/stats/category?type=${kind.name}&id=${s.id}'),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
            child: Row(children: [
              ColorBadge(text: percent(s.fraction), color: shareColor(s.id, categories)),
              const SizedBox(width: 12),
              Icon(shareIcon(s.id, categories), size: 20, color: shareColor(s.id, categories)),
              const SizedBox(width: 8),
              Expanded(child: Text(shareName(l, s.id, categories), maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 16))),
              Text(fmt.withSymbol(s.amount), style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w600)),
              Icon(Icons.chevron_right, size: 20, color: mc.muted),
            ]),
          ),
        ),
    ]);
  }
}
