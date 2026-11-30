import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/db/repositories.dart';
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
    if (days.isEmpty) {
      return ListView(padding: const EdgeInsets.only(top: 4, bottom: 96), children: [EmptyNote(l.noTransactionsPeriod)]);
    }
    // Day headers and their rows as one flat list, built only as they scroll into view.
    final rows = <Object>[
      for (final d in days) ...[d, ...d.txs],
    ];
    return ListView.builder(
      padding: const EdgeInsets.only(top: 4, bottom: 96),
      itemCount: rows.length,
      itemBuilder: (_, i) {
        final row = rows[i];
        return row is DayGroup ? DayHeader(date: row.date, totals: row.totals) : TransactionTile(tx: row as TxRecord);
      },
    );
  }
}
