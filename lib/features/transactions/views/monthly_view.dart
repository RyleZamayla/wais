import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';

import '../../../core/db/providers.dart';
import '../../../core/db/tables.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/utils/period.dart';
import '../../../core/utils/tx_aggregates.dart';
import '../../../l10n/app_localizations.dart';
import '../transaction_providers.dart';
import '../transaction_widgets.dart';

/// A year at a glance, showing only months that have transactions. Each month is a card with
/// its net, an income-vs-expense bar and its top spending category. One month is open at a
/// time; it lists its transactions by week, and every transaction opens for editing.
class MonthlyView extends ConsumerStatefulWidget {
  const MonthlyView({super.key});

  @override
  ConsumerState<MonthlyView> createState() => _MonthlyViewState();
}

class _MonthlyViewState extends ConsumerState<MonthlyView> {
  /// The month (1-12) whose transactions are showing; opening another one closes this one.
  int? _openMonth;
  int? _forYear;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context)!;
    final fmt = ref.watchMoney();
    final mc = Theme.of(context).extension<MoneyColors>()!;
    final year = ref.watch(selectedMonthProvider).year;
    final startDay = ref.watchMonthStartDay();
    final firstWeekday = ref.watchFirstWeekday();
    final txs = ref.watchFilteredTransactions();
    final lookup = ref.watchTxLookup();
    final locale = Localizations.localeOf(context).toString();
    final today = dateOnly(DateTime.now());
    final current = monthOf(today, startDay: startDay);

    final allRows = yearMonths(year, txs, startDay: startDay);
    final rows = allRows.where((r) => r.hasTransactions).toList();
    final yearTotals = allRows.fold<Totals>(Totals.zero, (sum, r) => sum + r.totals);
    final yearCount = rows.fold<int>(0, (sum, r) => sum + r.count);

    // A new year starts with the current month open (if it has transactions), otherwise none.
    if (_forYear != year) {
      _forYear = year;
      _openMonth = (current.year == year && rows.any((r) => r.month == current.month)) ? current.month : null;
    }

    final md = DateFormat.Md(locale);
    String monthName(int m) => DateFormat.MMM(locale).format(DateTime(year, m));
    String signed(int v) => v > 0 ? '+${fmt.withSymbol(v)}' : fmt.withSymbol(v);

    // Year insights
    final spendingMonths = rows.where((r) => r.totals.expense > 0).toList();
    final topMonth = spendingMonths.isEmpty ? null : spendingMonths.reduce((a, b) => b.totals.expense > a.totals.expense ? b : a);
    final savingsPercent = yearTotals.income > 0 ? (yearTotals.net * 100 / yearTotals.income).round() : null;

    Widget chip(String text, {Color? color, IconData? icon}) => Container(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
          decoration: BoxDecoration(
            color: (color ?? Theme.of(context).colorScheme.onSurface).withValues(alpha: 0.10),
            borderRadius: BorderRadius.circular(20),
          ),
          child: Row(mainAxisSize: MainAxisSize.min, children: [
            if (icon != null) ...[Icon(icon, size: 14, color: color ?? mc.muted), const SizedBox(width: 5)],
            Flexible(child: Text(text, overflow: TextOverflow.ellipsis, style: TextStyle(fontSize: 12, color: color ?? Theme.of(context).colorScheme.onSurfaceVariant))),
          ]),
        );

    Widget dot(Color c) => Container(width: 8, height: 8, decoration: BoxDecoration(color: c, shape: BoxShape.circle));

    Widget monthCard(MonthRow r) {
      final open = _openMonth == r.month;
      final t = r.totals;
      final both = t.income + t.expense;
      final weeks = open ? weekRows(r.range, txs, firstWeekday: firstWeekday).where((w) => w.txs.isNotEmpty).toList() : const <WeekRow>[];

      // Top spending category of the month
      final byCategory = amountByCategory(r.txs, TxType.expense);
      MapEntry<int, int>? top;
      for (final e in byCategory.entries) {
        if (top == null || e.value > top.value) top = e;
      }
      final topName = top == null
          ? null
          : top.key == kTransferFeeId
              ? l.transferFees
              : (lookup.categories[top.key]?.name ?? l.uncategorised);

      return Padding(
        padding: const EdgeInsets.fromLTRB(16, 0, 16, 10),
        // The card is its own Material so tap ripples are drawn on it and clipped to its rounded
        // corners (on the page's Material they showed through behind the corners).
        child: Material(
          color: Theme.of(context).colorScheme.surfaceContainer,
          borderRadius: BorderRadius.circular(16),
          clipBehavior: Clip.antiAlias,
          child: Column(children: [
            InkWell(
              onTap: () => setState(() => _openMonth = open ? null : r.month),
              child: Padding(
                padding: const EdgeInsets.fromLTRB(14, 12, 14, 12),
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Row(children: [
                    Icon(open ? Icons.expand_less : Icons.expand_more, color: mc.muted),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                        Text(monthName(r.month), style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w700)),
                        // The month name says it all for a calendar month; show dates only when the month starts on another day.
                        if (r.range.start.day != 1)
                          Text('${md.format(r.range.start)} ~ ${md.format(r.range.end.subtract(const Duration(days: 1)))}', style: TextStyle(color: mc.muted, fontSize: 12)),
                      ]),
                    ),
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                      decoration: BoxDecoration(
                        color: (t.net >= 0 ? mc.income : mc.expense).withValues(alpha: 0.14),
                        borderRadius: BorderRadius.circular(20),
                      ),
                      child: Text(signed(t.net), style: TextStyle(fontWeight: FontWeight.w700, fontSize: 14, color: t.net >= 0 ? mc.income : mc.expense)),
                    ),
                  ]),
                  if (both > 0) ...[
                    const SizedBox(height: 12),
                    // Income vs expense for the month, drawn as one bar split in two.
                    ClipRRect(
                      borderRadius: BorderRadius.circular(4),
                      child: SizedBox(
                        height: 6,
                        child: Row(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                          if (t.income > 0) Expanded(flex: (t.income * 1000 / both).round().clamp(1, 1000), child: ColoredBox(color: mc.income)),
                          if (t.income > 0 && t.expense > 0) const SizedBox(width: 2),
                          if (t.expense > 0) Expanded(flex: (t.expense * 1000 / both).round().clamp(1, 1000), child: ColoredBox(color: mc.expense)),
                        ]),
                      ),
                    ),
                  ],
                  const SizedBox(height: 10),
                  Row(children: [
                    dot(mc.income),
                    const SizedBox(width: 5),
                    Text(fmt.withSymbol(t.income), style: TextStyle(color: mc.income, fontSize: 13)),
                    const SizedBox(width: 14),
                    dot(mc.expense),
                    const SizedBox(width: 5),
                    Text(fmt.withSymbol(t.expense), style: TextStyle(color: mc.expense, fontSize: 13)),
                  ]),
                  const SizedBox(height: 8),
                  Wrap(spacing: 8, runSpacing: 6, children: [
                    chip(l.transactionsCount(r.count), icon: Icons.receipt_long_outlined),
                    if (top != null) chip(l.topCategoryChip(topName!, fmt.withSymbol(top.value)), icon: Icons.local_fire_department_outlined),
                  ]),
                ]),
              ),
            ),
            if (open)
              for (final w in weeks) ...[
                // The current week is tinted. (Only this header is coloured: the rows below sit on
                // the card itself so their tap ripples stay visible.)
                Container(
                  width: double.infinity,
                  color: (!today.isBefore(w.start) && !today.isAfter(w.end) && r.range.contains(today))
                      ? Theme.of(context).colorScheme.primary.withValues(alpha: 0.16)
                      : Theme.of(context).colorScheme.surfaceContainerHigh,
                  padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
                  child: Row(children: [
                    Text('${md.format(w.start)} ~ ${md.format(w.end)}', style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600)),
                    const Spacer(),
                    Text(fmt.plain(w.totals.income), style: TextStyle(color: mc.income, fontSize: 12)),
                    const SizedBox(width: 10),
                    Text(fmt.plain(w.totals.expense), style: TextStyle(color: mc.expense, fontSize: 12)),
                  ]),
                ),
                for (final tx in w.txs) TransactionTile(tx: tx, showDate: true, showChevron: true),
              ],
          ]),
        ),
      );
    }

    return ListView(padding: const EdgeInsets.only(top: 4, bottom: 96), children: [
      if (rows.isNotEmpty)
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 0, 16, 10),
          child: Wrap(spacing: 8, runSpacing: 6, children: [
            chip(l.transactionsCount(yearCount), icon: Icons.receipt_long_outlined),
            if (savingsPercent != null)
              chip(l.savingsRate(savingsPercent), icon: Icons.savings_outlined, color: savingsPercent >= 0 ? mc.income : mc.expense),
            if (topMonth != null) chip(l.highestSpendingMonth(monthName(topMonth.month)), icon: Icons.trending_up),
          ]),
        ),
      if (rows.isEmpty) EmptyNote(l.noTransactionsPeriod),
      for (final r in rows.reversed) monthCard(r),
    ]);
  }
}
