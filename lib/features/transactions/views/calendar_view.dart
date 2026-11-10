import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';

import '../../../core/db/providers.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/utils/period.dart';
import '../../../core/utils/tx_aggregates.dart';
import '../../../l10n/app_localizations.dart';
import '../transaction_providers.dart';
import '../transaction_widgets.dart';

/// Month grid with income, expense and net per day. Tapping a day that has records opens a panel
/// with all of them; each one opens for editing.
class CalendarView extends ConsumerStatefulWidget {
  const CalendarView({super.key});

  @override
  ConsumerState<CalendarView> createState() => _CalendarViewState();
}

class _CalendarViewState extends ConsumerState<CalendarView> {
  DateTime? _selected;
  DateTime? _forRangeStart;

  @override
  Widget build(BuildContext context) {
    final fmt = ref.watchMoney();
    final mc = Theme.of(context).extension<MoneyColors>()!;
    final range = ref.watchMonthRange();
    final txs = ref.watchMonthTransactions();
    final byDay = totalsByDay(txs);
    final today = dateOnly(DateTime.now());
    final locale = Localizations.localeOf(context).toString();

    // New month: start on today if it is in this month, otherwise on the first day.
    if (_forRangeStart != range.start) {
      _forRangeStart = range.start;
      _selected = range.contains(today) ? today : range.start;
    }
    final selected = _selected!;

    final last = range.end.subtract(const Duration(days: 1));
    final firstWeekday = ref.watchFirstWeekday();
    final gridStart = startOfWeek(range.start, firstWeekday: firstWeekday);
    final gridEnd = startOfWeek(last, firstWeekday: firstWeekday).add(const Duration(days: 6));
    final dayCount = daysBetween(gridStart, gridEnd) + 1;
    final weeks = dayCount ~/ 7;

    Widget cell(DateTime day) {
      final inRange = range.contains(day);
      final t = byDay[day];
      final isToday = day == today;
      final isSelected = day == selected && inRange;
      final both = t != null && t.income > 0 && t.expense > 0;
      Widget line(String text, Color c) => FittedBox(
            fit: BoxFit.scaleDown,
            alignment: Alignment.centerLeft,
            child: Text(text, style: TextStyle(fontSize: 10, color: c, height: 1.15)),
          );
      final numberColor = !inRange
          ? mc.muted.withValues(alpha: 0.4)
          : day.weekday == DateTime.sunday
              ? AppColors.sunday
              : day.weekday == DateTime.saturday
                  ? AppColors.saturday
                  : null;
      return Expanded(
        child: GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTap: inRange
              ? () {
                  setState(() => _selected = day);
                  if (t != null) showDaySheet(context, day); // only days with records open the panel
                }
              : null,
          child: Container(
            height: 66,
            margin: const EdgeInsets.all(1.5),
            padding: const EdgeInsets.fromLTRB(4, 3, 3, 2),
            decoration: BoxDecoration(
              color: isSelected ? Theme.of(context).colorScheme.surfaceContainerHigh : Theme.of(context).colorScheme.surfaceContainer.withValues(alpha: inRange ? 1 : 0.4),
              borderRadius: BorderRadius.circular(8),
              border: isToday ? Border.all(color: Theme.of(context).colorScheme.primary, width: 1.5) : null,
            ),
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text('${day.day}', style: TextStyle(fontSize: 12, fontWeight: isToday ? FontWeight.w700 : FontWeight.w500, color: numberColor)),
              // The amounts shrink to fit the cell instead of overflowing at large text sizes.
              Expanded(
                child: Align(
                  alignment: Alignment.bottomLeft,
                  child: (inRange && t != null)
                      ? FittedBox(
                          fit: BoxFit.scaleDown,
                          alignment: Alignment.bottomLeft,
                          child: Column(crossAxisAlignment: CrossAxisAlignment.start, mainAxisSize: MainAxisSize.min, children: [
                            if (t.income > 0) line(fmt.compact(t.income), mc.income),
                            if (t.expense > 0) line(fmt.compact(t.expense), mc.expense),
                            if (both) line(fmt.compact(t.net), Theme.of(context).colorScheme.onSurface),
                          ]),
                        )
                      : const SizedBox.shrink(),
                ),
              ),
            ]),
          ),
        ),
      );
    }

    // 2023-01-01 was a Sunday: used to get localised weekday names starting from the first weekday.
    final headerDays = [for (var i = 0; i < 7; i++) gridStart.add(Duration(days: i))];
    final weekdayNames = [for (final d in headerDays) DateFormat.E(locale).format(d)];

    return ListView(padding: const EdgeInsets.only(bottom: 96), children: [
      Padding(
        padding: const EdgeInsets.symmetric(horizontal: 12),
        child: Row(children: [
          for (var i = 0; i < 7; i++)
            Expanded(
              child: Text(
                weekdayNames[i],
                textAlign: TextAlign.center,
                style: TextStyle(fontSize: 12, color: headerDays[i].weekday == DateTime.sunday ? AppColors.sunday : (headerDays[i].weekday == DateTime.saturday ? AppColors.saturday : mc.muted)),
              ),
            ),
        ]),
      ),
      const SizedBox(height: 4),
      Padding(
        padding: const EdgeInsets.symmetric(horizontal: 12),
        child: Column(children: [
          for (var w = 0; w < weeks; w++) Row(children: [for (var d = 0; d < 7; d++) cell(gridStart.add(Duration(days: w * 7 + d)))]),
        ]),
      ),
    ]);
  }
}

/// A panel with every record of [day], newest first. Records open the editor; coming back
/// returns here, and the panel refreshes if the record changed.
Future<void> showDaySheet(BuildContext context, DateTime day) => showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      builder: (_) => _DaySheet(day: day),
    );

class _DaySheet extends ConsumerWidget {
  const _DaySheet({required this.day});
  final DateTime day;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = AppLocalizations.of(context)!;
    final fmt = ref.watchMoney();
    final mc = Theme.of(context).extension<MoneyColors>()!;
    final locale = Localizations.localeOf(context).toString();
    final txs = ref.watchMonthTransactions().where((t) => dateOnly(t.date) == day).toList();
    final totals = totalsOf(txs);

    return SafeArea(
      child: ConstrainedBox(
        constraints: BoxConstraints(maxHeight: MediaQuery.of(context).size.height * 0.8),
        child: Column(mainAxisSize: MainAxisSize.min, children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 0, 4, 8),
            child: Row(crossAxisAlignment: CrossAxisAlignment.center, children: [
              Text('${day.day}', style: const TextStyle(fontSize: 28, fontWeight: FontWeight.w700)),
              const SizedBox(width: 10),
              Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                WeekdayPill(day),
                const SizedBox(height: 2),
                Text(DateFormat.yMMM(locale).format(day), style: TextStyle(fontSize: 12, color: mc.muted)),
              ]),
              const Spacer(),
              Column(crossAxisAlignment: CrossAxisAlignment.end, children: [
                Text(fmt.withSymbol(totals.income), style: TextStyle(color: mc.income, fontSize: 13)),
                Text(fmt.withSymbol(totals.expense), style: TextStyle(color: mc.expense, fontSize: 13)),
              ]),
              IconButton(tooltip: l.closeLabel, icon: const Icon(Icons.close), onPressed: () => Navigator.pop(context)),
            ]),
          ),
          const Divider(height: 1),
          Flexible(
            child: txs.isEmpty
                ? EmptyNote(l.noTransactionsDay)
                : ListView(shrinkWrap: true, padding: const EdgeInsets.only(bottom: 8), children: [for (final t in txs) TransactionTile(tx: t)]),
          ),
        ]),
      ),
    );
  }
}
