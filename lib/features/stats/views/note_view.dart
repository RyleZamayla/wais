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

/// Transactions grouped by what the note says, with how many and how much. Tap a note to see
/// those transactions.
class NoteView extends ConsumerStatefulWidget {
  const NoteView({super.key, required this.kind});
  final TxType kind;

  @override
  ConsumerState<NoteView> createState() => _NoteViewState();
}

class _NoteViewState extends ConsumerState<NoteView> {
  NoteSort _sort = NoteSort.amount;
  bool _descending = true;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context)!;
    final fmt = ref.watchMoney();
    final mc = Theme.of(context).extension<MoneyColors>()!;
    final range = ref.watchStatsRange();
    final groups = sortNoteGroups(noteGroups(ref.watchTransactionsIn(range), widget.kind), _sort, descending: _descending);
    final color = widget.kind == TxType.income ? mc.income : mc.expense;

    return ListView(padding: const EdgeInsets.only(bottom: 32), children: [
      Padding(
        padding: const EdgeInsets.fromLTRB(16, 0, 8, 8),
        child: Row(children: [
          Expanded(
            child: SegmentedButton<NoteSort>(
              showSelectedIcon: false,
              segments: [
                ButtonSegment(value: NoteSort.amount, label: Text(l.sortAmount)),
                ButtonSegment(value: NoteSort.count, label: Text(l.sortCount)),
                ButtonSegment(value: NoteSort.name, label: Text(l.sortName)),
              ],
              selected: {_sort},
              onSelectionChanged: (s) => setState(() => _sort = s.first),
            ),
          ),
          IconButton(
            tooltip: l.sortReverse,
            icon: Icon(_descending ? Icons.arrow_downward : Icons.arrow_upward),
            onPressed: () => setState(() => _descending = !_descending),
          ),
        ]),
      ),
      if (groups.isEmpty) EmptyNote(l.noTransactionsPeriod),
      for (final g in groups)
        InkWell(
          onTap: () => context.push('/stats/note?type=${widget.kind.name}&text=${Uri.encodeQueryComponent(g.key)}'),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
            child: Row(children: [
              Expanded(
                child: Text(
                  g.display.isEmpty ? l.noNote : g.display,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(fontSize: 16, color: g.display.isEmpty ? mc.muted : null, fontStyle: g.display.isEmpty ? FontStyle.italic : null),
                ),
              ),
              Container(
                constraints: const BoxConstraints(minWidth: 28),
                alignment: Alignment.center,
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                decoration: BoxDecoration(color: AppColors.surfaceHigh, borderRadius: BorderRadius.circular(10)),
                child: Text('${g.count}', style: TextStyle(fontSize: 12, color: mc.muted)),
              ),
              const SizedBox(width: 12),
              Text(fmt.withSymbol(g.total), style: TextStyle(color: color, fontWeight: FontWeight.w600)),
              Icon(Icons.chevron_right, size: 20, color: mc.muted),
            ]),
          ),
        ),
    ]);
  }
}
