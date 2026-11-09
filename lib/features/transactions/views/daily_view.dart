import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/utils/tx_aggregates.dart';
import '../../../l10n/app_localizations.dart';
import '../transaction_providers.dart';
import '../transaction_widgets.dart';

/// Transactions of the month grouped by day, newest day first.
class DailyView extends ConsumerWidget {
  const DailyView({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = AppLocalizations.of(context)!;
    final txs = ref.watchMonthTransactions();
    final days = groupByDay(txs);
    return ListView(padding: const EdgeInsets.only(bottom: 96), children: [
      TotalsStrip(totals: totalsOf(txs)),
      if (days.isEmpty) EmptyNote(l.noTransactionsPeriod),
      for (final d in days) ...[
        DayHeader(date: d.date, totals: d.totals),
        for (final t in d.txs) TransactionTile(tx: t),
      ],
    ]);
  }
}
