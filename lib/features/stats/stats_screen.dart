import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/db/providers.dart';
import '../../core/db/tables.dart';
import '../../core/theme/app_theme.dart';
import '../../core/utils/stats.dart';
import '../../core/utils/tx_aggregates.dart';
import '../../l10n/app_localizations.dart';
import '../transactions/transaction_widgets.dart';
import 'stats_providers.dart';
import 'stats_widgets.dart';
import 'views/budget_view.dart';
import 'views/note_view.dart';
import 'views/stats_chart_view.dart';

enum _Segment { stats, budget, note }

/// The Stats tab: Stats (chart), Budget and Note views of one period at a time.
class StatsScreen extends ConsumerStatefulWidget {
  const StatsScreen({super.key});

  @override
  ConsumerState<StatsScreen> createState() => _StatsScreenState();
}

class _StatsScreenState extends ConsumerState<StatsScreen> {
  _Segment _segment = _Segment.stats;
  TxType _kind = TxType.expense;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context)!;
    final period = ref.watch(statsPeriodProvider);
    final notifier = ref.read(statsPeriodProvider.notifier);
    final startDay = ref.watchMonthStartDay();
    // Budgets are monthly, so the Budget view always shows a month.
    final effectiveType = _segment == _Segment.budget ? StatsPeriodType.month : period.type;
    final range = ref.watchStatsRange(asType: effectiveType);
    final totals = totalsOf(ref.watchTransactionsIn(range));
    final showKind = _segment != _Segment.budget;

    return Scaffold(
      appBar: AppBar(title: Text(l.tabStats)),
      body: Column(children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 4, 16, 0),
          child: Row(children: [
            Expanded(
              child: SegmentedButton<_Segment>(
                showSelectedIcon: false,
                segments: [
                  ButtonSegment(value: _Segment.stats, label: Text(l.statsBreakdown, maxLines: 1, softWrap: false, overflow: TextOverflow.ellipsis)),
                  ButtonSegment(value: _Segment.budget, label: Text(l.budgetTitle, maxLines: 1, softWrap: false, overflow: TextOverflow.ellipsis)),
                  ButtonSegment(value: _Segment.note, label: Text(l.statsNotes, maxLines: 1, softWrap: false, overflow: TextOverflow.ellipsis)),
                ],
                selected: {_segment},
                onSelectionChanged: (s) => setState(() => _segment = s.first),
              ),
            ),
          ]),
        ),
        // The period choice has its own row under the three tabs, so the tabs look the same on every view.
        // Budgets are monthly: on that view the row stays, with only Month available.
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 0),
          child: Row(children: [
            for (final t in StatsPeriodType.values)
              Expanded(
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 3),
                  child: ChoiceChip(
                    showCheckmark: false,
                    visualDensity: VisualDensity.compact,
                    padding: const EdgeInsets.symmetric(horizontal: 2),
                    labelPadding: EdgeInsets.zero,
                    // Scales down a little rather than cutting a word, e.g. "Quarter" on a narrow phone or large text.
                    label: SizedBox(width: double.infinity, child: FittedBox(fit: BoxFit.scaleDown, child: Text(periodTypeName(l, t), maxLines: 1, softWrap: false))),
                    selected: effectiveType == t,
                    onSelected: _segment == _Segment.budget ? null : (_) => notifier.setType(t),
                  ),
                ),
              ),
          ]),
        ),
        PeriodNavigator(
          label: statsPeriodLabel(context, effectiveType, period.anchor, startDay: startDay, firstWeekday: ref.watchFirstWeekday()),
          todayTooltip: l.goToThisMonth,
          onPrevious: () => notifier.shift(-1, as: effectiveType),
          onNext: () => notifier.shift(1, as: effectiveType),
          onToday: notifier.goToToday,
        ),
        if (showKind) _KindToggle(kind: _kind, totals: totals, onChanged: (k) => setState(() => _kind = k)),
        Expanded(
          child: switch (_segment) {
            _Segment.stats => StatsChartView(kind: _kind),
            _Segment.budget => const BudgetView(),
            _Segment.note => NoteView(kind: _kind),
          },
        ),
      ]),
    );
  }
}

/// "Income ₱…" and "Exp. ₱…" as two tabs; the chosen one is underlined.
class _KindToggle extends ConsumerWidget {
  const _KindToggle({required this.kind, required this.totals, required this.onChanged});
  final TxType kind;
  final Totals totals;
  final ValueChanged<TxType> onChanged;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = AppLocalizations.of(context)!;
    final fmt = ref.watchMoney();
    final mc = Theme.of(context).extension<MoneyColors>()!;

    Widget tab(TxType type, String label, int amount, Color color) {
      final selected = kind == type;
      return Expanded(
        child: InkWell(
          onTap: () => onChanged(type),
          child: Container(
            padding: const EdgeInsets.symmetric(vertical: 12),
            decoration: BoxDecoration(border: Border(bottom: BorderSide(color: selected ? color : AppColors.divider, width: selected ? 2.5 : 1))),
            child: Column(children: [
              Text(label, style: TextStyle(fontSize: 12, color: selected ? color : mc.muted)),
              const SizedBox(height: 2),
              FittedBox(child: Text(fmt.withSymbol(amount), style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700, color: selected ? color : mc.muted))),
            ]),
          ),
        ),
      );
    }

    return Row(children: [
      tab(TxType.income, l.typeIncome, totals.income, mc.income),
      tab(TxType.expense, l.typeExpense, totals.expense, mc.expense),
    ]);
  }
}
