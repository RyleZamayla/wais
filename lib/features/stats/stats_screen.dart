import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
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
import 'views/event_budgets_view.dart';
import 'views/note_view.dart';
import 'views/stats_chart_view.dart';
import '../tour/tour_targets.dart';

enum _Segment { stats, budget, note }

/// The Stats tab: Stats (chart), Budget and Note views of one period at a time.
class StatsScreen extends ConsumerStatefulWidget {
  const StatsScreen({super.key});

  @override
  ConsumerState<StatsScreen> createState() => _StatsScreenState();
}

class _StatsScreenState extends ConsumerState<StatsScreen>
    with TickerProviderStateMixin {
  /// The two kinds of budget on the Budget view: monthly, and events. Swipe or tap to switch.
  late final TabController _budgetTab;

  /// How the Notes view is sorted. Kept here so Income and Expense share it as you swipe.
  late NoteSort _noteSort;
  bool _noteDescending = true;

  /// Week / Month / Quarter / Year, as the same underlined tabs. Tap only: the periods are one
  /// screen with a different date range, so there are no pages to swipe between.
  late final TabController _periodTab;

  /// Income (page 0) / Expense (page 1). Swiping the Chart or Notes view moves it, and so does tapping the toggle.
  late final TabController _kindTab;
  _Segment _segment = _Segment.stats;
  TxType get _kind => _kindTab.index == 0 ? TxType.income : TxType.expense;

  @override
  void initState() {
    super.initState();
    // Made up front: creating a controller while the screen is torn down throws.
    _budgetTab = TabController(length: 2, vsync: this);
    _kindTab = TabController(length: 2, vsync: this, initialIndex: 1)
      ..addListener(() => setState(() {}));
    _noteSort = NoteSort.amount;
    _periodTab = TabController(
      length: StatsPeriodType.values.length,
      vsync: this,
      initialIndex: ref.read(statsPeriodProvider).type.index,
    );
  }

  @override
  void dispose() {
    _budgetTab.dispose();
    _kindTab.dispose();
    _periodTab.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context)!;
    final period = ref.watch(statsPeriodProvider);
    // Keep the tabs in step if the period changes some other way.
    ref.listen(statsPeriodProvider, (_, next) {
      if (_periodTab.index != next.type.index) {
        _periodTab.animateTo(next.type.index);
      }
    });
    final notifier = ref.read(statsPeriodProvider.notifier);
    final startDay = ref.watchMonthStartDay();
    // Budgets are monthly, so the Budget view always shows a month.
    final effectiveType = _segment == _Segment.budget
        ? StatsPeriodType.month
        : period.type;
    final range = ref.watchStatsRange(asType: effectiveType);
    final totals = totalsOf(ref.watchTransactionsIn(range));
    final showKind = _segment != _Segment.budget;

    return Scaffold(
      appBar: AppBar(title: Text(l.tabStats)),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 4, 16, 0),
            child: Row(
              children: [
                Expanded(
                  child: SegmentedButton<_Segment>(
                    key: tourKey(TourTarget.statsViews),
                    showSelectedIcon: false,
                    segments: [
                      ButtonSegment(
                        value: _Segment.stats,
                        label: Text(
                          l.statsBreakdown,
                          maxLines: 1,
                          softWrap: false,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                      ButtonSegment(
                        value: _Segment.budget,
                        label: Text(
                          l.budgetTitle,
                          maxLines: 1,
                          softWrap: false,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                      ButtonSegment(
                        value: _Segment.note,
                        label: Text(
                          l.statsNotes,
                          maxLines: 1,
                          softWrap: false,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                    ],
                    selected: {_segment},
                    onSelectionChanged: (s) =>
                        setState(() => _segment = s.first),
                  ),
                ),
              ],
            ),
          ),
          // Under the three views: the period tabs, or on Budget the two kinds of budget (budgets are monthly).
          if (_segment == _Segment.budget)
            TabBar(
              controller: _budgetTab,
              tabs: [
                Tab(text: l.budgetTypeMonthly),
                Tab(text: l.budgetTypeEvents),
              ],
            )
          else
            TabBar(
              key: tourKey(TourTarget.statsPeriod),
              controller: _periodTab,
              onTap: (i) => notifier.setType(StatsPeriodType.values[i]),
              // Scales down a little rather than cutting a word, e.g. "Quarter" on a narrow phone or large text.
              tabs: [
                for (final t in StatsPeriodType.values)
                  Tab(
                    child: FittedBox(
                      fit: BoxFit.scaleDown,
                      child: Text(
                        periodTypeName(l, t),
                        maxLines: 1,
                        softWrap: false,
                      ),
                    ),
                  ),
              ],
            ),
          if (effectiveType == StatsPeriodType.custom)
            _CustomRangePicker(
              start: range.start,
              end: range.end.subtract(const Duration(days: 1)),
              onChanged: notifier.setCustom,
            )
          else
            PeriodNavigator(
              label: statsPeriodLabel(
                context,
                effectiveType,
                period.anchor,
                startDay: startDay,
                firstWeekday: ref.watchFirstWeekday(),
              ),
              todayTooltip: l.goToThisMonth,
              onPrevious: () => notifier.shift(-1, as: effectiveType),
              onNext: () => notifier.shift(1, as: effectiveType),
              onToday: notifier.goToToday,
            ),
          if (showKind)
            _KindToggle(
              kind: _kind,
              totals: totals,
              onChanged: (k) => _kindTab.animateTo(k == TxType.income ? 0 : 1),
            ),
          // The sort bar sits outside the scrolling list, so it stays on screen while the notes scroll.
          if (_segment == _Segment.note)
            NoteSortBar(
              sort: _noteSort,
              descending: _noteDescending,
              onChanged: (sort, descending) => setState(() {
                _noteSort = sort;
                _noteDescending = descending;
              }),
            ),
          Expanded(
            child: switch (_segment) {
              _Segment.stats => TabBarView(
                controller: _kindTab,
                children: const [
                  StatsChartView(kind: TxType.income),
                  StatsChartView(kind: TxType.expense),
                ],
              ),
              _Segment.budget => TabBarView(
                controller: _budgetTab,
                children: const [BudgetView(), EventBudgetsView()],
              ),
              _Segment.note => TabBarView(
                controller: _kindTab,
                children: [
                  NoteView(
                    kind: TxType.income,
                    sort: _noteSort,
                    descending: _noteDescending,
                  ),
                  NoteView(
                    kind: TxType.expense,
                    sort: _noteSort,
                    descending: _noteDescending,
                  ),
                ],
              ),
            },
          ),
        ],
      ),
    );
  }
}

/// "Income ₱…" and "Exp. ₱…" as two tabs; the chosen one is underlined.
class _KindToggle extends ConsumerWidget {
  const _KindToggle({
    required this.kind,
    required this.totals,
    required this.onChanged,
  });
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
            decoration: BoxDecoration(
              border: Border(
                bottom: BorderSide(
                  color: selected ? color : context.mc.divider,
                  width: selected ? 2.5 : 1,
                ),
              ),
            ),
            child: Column(
              children: [
                Text(
                  label,
                  style: TextStyle(
                    fontSize: 12,
                    color: selected ? color : mc.muted,
                  ),
                ),
                const SizedBox(height: 2),
                FittedBox(
                  child: Text(
                    fmt.withSymbol(amount),
                    style: TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.w700,
                      color: selected ? color : mc.muted,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      );
    }

    return Row(
      children: [
        tab(TxType.income, l.typeIncome, totals.income, mc.income),
        tab(TxType.expense, l.typeExpense, totals.expense, mc.expense),
      ],
    );
  }
}

/// Start and end date for the Custom period: two tappable fields, each opening a date picker.
/// Picking a start after the end (or an end before the start) moves the other date along.
class _CustomRangePicker extends StatelessWidget {
  const _CustomRangePicker({
    required this.start,
    required this.end,
    required this.onChanged,
  });
  final DateTime start, end;
  final void Function(DateTime start, DateTime end) onChanged;

  Future<DateTime?> _pick(BuildContext context, DateTime initial) =>
      showDatePicker(
        context: context,
        initialDate: initial,
        firstDate: DateTime(2000),
        lastDate: DateTime(2100),
      );

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context)!;
    final locale = Localizations.localeOf(context).toString();
    final fmt = DateFormat.yMMMd(locale);
    Widget field(
      Key key,
      String label,
      DateTime value,
      Future<void> Function() onTap,
    ) => Expanded(
      child: InkWell(
        key: key,
        borderRadius: BorderRadius.circular(12),
        onTap: onTap,
        child: InputDecorator(
          decoration: InputDecoration(
            labelText: label,
            prefixIcon: const Icon(Icons.event_outlined),
            border: const OutlineInputBorder(),
            isDense: true,
          ),
          child: Text(fmt.format(value)),
        ),
      ),
    );
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 4),
      child: Row(
        children: [
          field(const Key('custom-start'), l.customFrom, start, () async {
            final d = await _pick(context, start);
            if (d != null) onChanged(d, end.isBefore(d) ? d : end);
          }),
          const SizedBox(width: 12),
          field(const Key('custom-end'), l.customTo, end, () async {
            final d = await _pick(context, end);
            if (d != null) onChanged(start.isAfter(d) ? d : start, d);
          }),
        ],
      ),
    );
  }
}
