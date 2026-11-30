import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/db/providers.dart';
import '../../core/db/repositories.dart';
import '../../core/db/tables.dart';
import '../../core/theme/app_theme.dart';
import '../../core/utils/stats.dart';
import '../../l10n/app_localizations.dart';
import '../transactions/transaction_widgets.dart';
import 'stats_providers.dart';
import 'stats_widgets.dart';

/// The transactions behind a category slice or a note, for the period chosen on the Stats tab.
/// Every row opens the transaction for editing.
class StatsDetailScreen extends ConsumerWidget {
  const StatsDetailScreen.category({super.key, required this.type, required int this.categoryId}) : noteKey = null;
  const StatsDetailScreen.note({super.key, required this.type, required String this.noteKey}) : categoryId = null;

  final TxType type;
  final int? categoryId;
  final String? noteKey;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = AppLocalizations.of(context)!;
    final fmt = ref.watchMoney();
    final mc = Theme.of(context).extension<MoneyColors>()!;
    final period = ref.watch(statsPeriodProvider);
    final range = ref.watchStatsRange();
    final startDay = ref.watchMonthStartDay();
    final txs = ref.watchTransactionsIn(range);
    final categories = ref.watchCategoryMap();

    final String title;
    final List<TxRecord> list;
    final int total;
    final Color accent;
    if (categoryId != null) {
      title = shareName(l, categoryId!, categories);
      list = transactionsOfShare(txs, type, categoryId!, categories);
      total = list.fold<int>(0, (s, t) => s + shareAmountOf(t, categoryId!));
      accent = shareColor(categoryId!, categories);
    } else {
      final group = noteGroups(txs, type).where((g) => g.key == noteKey).firstOrNull;
      title = (group?.display ?? '').isEmpty ? l.noNote : group!.display;
      list = group?.txs ?? const [];
      total = group?.total ?? 0;
      accent = type == TxType.income ? mc.income : mc.expense;
    }

    final header = Container(
      margin: const EdgeInsets.fromLTRB(16, 4, 16, 8),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(color: Theme.of(context).colorScheme.surfaceContainer, borderRadius: BorderRadius.circular(16)),
      child: Row(children: [
        Expanded(
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(statsPeriodLabel(context, period.type, period.anchor, startDay: startDay, firstWeekday: ref.watchFirstWeekday(), custom: range), style: TextStyle(color: mc.muted, fontSize: 12)),
            const SizedBox(height: 4),
            Text(fmt.withSymbol(total), style: TextStyle(fontSize: 26, fontWeight: FontWeight.w700, color: accent)),
          ]),
        ),
        Text(l.transactionsCount(list.length), style: TextStyle(color: mc.muted)),
      ]),
    );

    return Scaffold(
      appBar: AppBar(title: Text(title)),
      body: ListView.builder(
        padding: const EdgeInsets.only(bottom: 32),
        // The summary card, then the rows, built only as they scroll into view.
        itemCount: 1 + (list.isEmpty ? 1 : list.length),
        itemBuilder: (_, i) {
          if (i == 0) return header;
          if (list.isEmpty) return EmptyNote(l.noTransactionsPeriod);
          return TransactionTile(tx: list[i - 1], showDate: true, showChevron: true);
        },
      ),
    );
  }
}
