import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';

import '../../core/db/providers.dart';
import '../../core/db/repositories.dart';
import '../../core/db/tables.dart';
import '../../core/theme/app_theme.dart';
import '../../core/utils/money.dart';
import '../../core/utils/category_icons.dart';
import '../../core/utils/tx_aggregates.dart';
import '../../l10n/app_localizations.dart';
import 'transaction_providers.dart';

/// Net result for whatever period the tab is showing, with income and expense split out and a bar
/// showing how the money in compares with the money out.
class TotalsStrip extends ConsumerWidget {
  const TotalsStrip({super.key, required this.totals});
  final Totals totals;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = AppLocalizations.of(context)!;
    final fmt = ref.watchMoney();
    final mc = Theme.of(context).extension<MoneyColors>()!;
    final scheme = Theme.of(context).colorScheme;
    final flow = totals.income + totals.expense;
    final inShare = flow == 0 ? 0.5 : totals.income / flow;

    Widget side(String label, int v, Color c, IconData icon) => Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(icon, size: 14, color: c),
        const SizedBox(width: 4),
        Text('$label ', style: TextStyle(color: mc.muted, fontSize: 12)),
        Text(
          fmt.plain(v),
          style: TextStyle(color: c, fontSize: 14, fontWeight: FontWeight.w600),
        ),
      ],
    );

    return Container(
      margin: const EdgeInsets.fromLTRB(16, 4, 16, 8),
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 12),
      decoration: BoxDecoration(
        color: scheme.surfaceContainer,
        borderRadius: BorderRadius.circular(20),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.baseline,
            textBaseline: TextBaseline.alphabetic,
            children: [
              Text(l.total, style: TextStyle(color: mc.muted, fontSize: 12)),
              const SizedBox(width: 10),
              Expanded(
                child: FittedBox(
                  alignment: Alignment.centerLeft,
                  fit: BoxFit.scaleDown,
                  child: Text(
                    fmt.plain(totals.net),
                    style: TextStyle(
                      color: scheme.onSurface,
                      fontSize: 24,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          ClipRRect(
            borderRadius: BorderRadius.circular(4),
            child: SizedBox(
              height: 6,
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Expanded(
                    flex: (inShare * 1000).round().clamp(1, 999),
                    child: ColoredBox(
                      color: flow == 0 ? scheme.outlineVariant : mc.income,
                    ),
                  ),
                  const SizedBox(width: 2),
                  Expanded(
                    flex: ((1 - inShare) * 1000).round().clamp(1, 999),
                    child: ColoredBox(
                      color: flow == 0 ? scheme.outlineVariant : mc.expense,
                    ),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 8),
          Wrap(
            spacing: 18,
            runSpacing: 4,
            children: [
              side(l.typeIncome, totals.income, mc.income, Icons.south_west),
              side(l.typeExpense, totals.expense, mc.expense, Icons.north_east),
            ],
          ),
        ],
      ),
    );
  }
}

/// Previous / label / next. Tapping the label returns to the current period.
class PeriodNavigator extends StatelessWidget {
  const PeriodNavigator({
    super.key,
    required this.label,
    required this.onPrevious,
    required this.onNext,
    required this.onToday,
    this.todayTooltip,
  });
  final String label;
  final VoidCallback onPrevious, onNext, onToday;
  final String? todayTooltip;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context)!;
    return Row(
      children: [
        IconButton(
          tooltip: l.previousPeriod,
          icon: const Icon(Icons.chevron_left),
          onPressed: onPrevious,
        ),
        Expanded(
          child: Tooltip(
            message: todayTooltip ?? l.goToThisMonth,
            child: InkWell(
              borderRadius: BorderRadius.circular(8),
              onTap: onToday,
              child: Padding(
                padding: const EdgeInsets.symmetric(vertical: 8),
                child: Text(
                  label,
                  textAlign: TextAlign.center,
                  style: Theme.of(context).textTheme.titleMedium,
                ),
              ),
            ),
          ),
        ),
        IconButton(
          tooltip: l.nextPeriod,
          icon: const Icon(Icons.chevron_right),
          onPressed: onNext,
        ),
      ],
    );
  }
}

/// A coloured weekday label: Sunday rose, Saturday indigo, other days muted.
class WeekdayPill extends StatelessWidget {
  const WeekdayPill(this.date, {super.key});
  final DateTime date;

  @override
  Widget build(BuildContext context) {
    final color = switch (date.weekday) {
      DateTime.sunday => AppColors.sunday,
      DateTime.saturday => AppColors.saturday,
      _ => context.mc.muted,
    };
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.18),
        borderRadius: BorderRadius.circular(20),
      ),
      child: Text(
        DateFormat.E(Localizations.localeOf(context).toString()).format(date),
        style: TextStyle(fontSize: 12, color: color),
      ),
    );
  }
}

/// Day number, weekday and that day's income / expense.
class DayHeader extends ConsumerWidget {
  const DayHeader({super.key, required this.date, required this.totals});
  final DateTime date;
  final Totals totals;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final fmt = ref.watchMoney();
    final mc = Theme.of(context).extension<MoneyColors>()!;
    return Container(
      color: mc.header,
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 8),
      child: Row(
        children: [
          Text(
            '${date.day}',
            style: const TextStyle(fontSize: 22, fontWeight: FontWeight.w700),
          ),
          const SizedBox(width: 8),
          WeekdayPill(date),
          const Spacer(),
          Text(
            fmt.withSymbol(totals.income),
            style: TextStyle(color: mc.income, fontSize: 13),
          ),
          const SizedBox(width: 14),
          Text(
            fmt.withSymbol(totals.expense),
            style: TextStyle(color: mc.expense, fontSize: 13),
          ),
        ],
      ),
    );
  }
}

/// One transaction row. Tapping opens the editor.
class TransactionTile extends ConsumerWidget {
  const TransactionTile({
    super.key,
    required this.tx,
    this.showDate = false,
    this.showDescription = false,
    this.showChevron = false,
  });
  final TxRecord tx;
  final bool showDate, showDescription;

  /// A small arrow on the right, hinting that the row opens the transaction.
  final bool showChevron;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = AppLocalizations.of(context)!;
    final fmt = ref.watchMoney();
    final mc = Theme.of(context).extension<MoneyColors>()!;
    final lookup = ref.watchTxLookup();
    final cat = lookup.categories[tx.categoryId];
    final isTransfer = tx.type == TxType.transfer;
    final note = (tx.note ?? '').trim();
    final color = switch (tx.type) {
      TxType.income => mc.income,
      TxType.expense => mc.expense,
      TxType.transfer => mc.muted,
    };
    final categoryName = isTransfer
        ? l.transferLabel
        : (cat?.name ?? l.uncategorised);
    final account = isTransfer
        ? '${lookup.accountName(tx.accountId)} → ${lookup.accountName(tx.toAccountId)}'
        : lookup.accountName(tx.accountId);
    final accent = cat == null ? context.mc.muted : Color(cat.colorValue);
    final desc = (tx.description ?? '').trim();

    final subtitleParts = <String>[
      if (showDate)
        DateFormat.MMMd(
          Localizations.localeOf(context).toString(),
        ).format(tx.date),
      if (note.isNotEmpty) categoryName,
      account,
      if (isTransfer && tx.feeMinor > 0) l.feeNote(fmt.withSymbol(tx.feeMinor)),
      // Made in another currency: what was actually paid, and the rate it was converted at.
      if (tx.foreignAmount != null &&
          tx.fxRate != null &&
          AppCurrency.tryFromCode(tx.foreignCurrency) != null)
        l.fxTileNote(
          MoneyFormatter(
            AppCurrency.tryFromCode(tx.foreignCurrency)!,
          ).withSymbol(tx.foreignAmount!),
          formatRate(tx.fxRate!),
        ),
    ];

    return Material(
      color: mc.row,
      child: InkWell(
        onTap: () => context.push('/transactions/${tx.id}'),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              CircleAvatar(
                radius: 18,
                backgroundColor: accent.withValues(alpha: 0.18),
                child: Icon(
                  isTransfer
                      ? Icons.swap_horiz
                      : categoryIcon(cat?.iconIndex ?? 21),
                  size: 18,
                  color: accent,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      note.isNotEmpty ? note : categoryName,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(fontSize: 16),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      subtitleParts.join(' · '),
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(fontSize: 12, color: mc.muted),
                    ),
                    if (showDescription && desc.isNotEmpty)
                      Padding(
                        padding: const EdgeInsets.only(top: 4),
                        child: Text(
                          desc,
                          maxLines: 3,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            fontSize: 13,
                            color: Theme.of(
                              context,
                            ).colorScheme.onSurfaceVariant,
                          ),
                        ),
                      ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              if (tx.bookmarked)
                Padding(
                  padding: EdgeInsets.only(right: 6, top: 2),
                  child: Icon(Icons.star, size: 14, color: context.mc.warn),
                ),
              Text(
                fmt.withSymbol(tx.amount),
                style: TextStyle(
                  color: color,
                  fontWeight: FontWeight.w600,
                  fontSize: 15,
                ),
              ),
              if (showChevron)
                Padding(
                  padding: const EdgeInsets.only(left: 2),
                  child: Icon(Icons.chevron_right, size: 20, color: mc.muted),
                ),
            ],
          ),
        ),
      ),
    );
  }
}

class EmptyNote extends StatelessWidget {
  const EmptyNote(this.text, {super.key});
  final String text;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.all(32),
    child: Center(
      child: Text(
        text,
        textAlign: TextAlign.center,
        style: TextStyle(color: context.mc.muted),
      ),
    ),
  );
}
