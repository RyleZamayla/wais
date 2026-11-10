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
        padding: const EdgeInsets.fromLTRB(16, 4, 16, 8),
        child: Wrap(spacing: 8, runSpacing: 6, crossAxisAlignment: WrapCrossAlignment.center, children: [
          Text(l.sortBy, style: TextStyle(color: mc.muted, fontSize: 13)),
          for (final option in NoteSort.values)
            _SortOption(
              label: switch (option) {
                NoteSort.amount => l.sortAmount,
                NoteSort.count => l.sortCount,
                NoteSort.name => l.sortName,
              },
              active: _sort == option,
              // Numbers show an arrow (down: biggest first); names show the alphabet order instead.
              direction: option == NoteSort.name ? (_descending ? l.sortZToA : l.sortAToZ) : null,
              icon: option == NoteSort.name ? null : (_descending ? Icons.arrow_downward : Icons.arrow_upward),
              tooltip: option == NoteSort.name ? null : (_descending ? l.sortHighFirst : l.sortLowFirst),
              onTap: () => setState(() {
                if (_sort == option) {
                  _descending = !_descending; // tapping the chosen one flips its direction
                } else {
                  _sort = option;
                  _descending = option != NoteSort.name; // amounts and counts start biggest first, names A to Z
                }
              }),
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

/// One way of sorting. The chosen one is highlighted and shows its direction; tapping it again flips it.
class _SortOption extends StatelessWidget {
  const _SortOption({required this.label, required this.active, required this.onTap, this.icon, this.direction, this.tooltip});
  final String label;
  final bool active;
  final VoidCallback onTap;
  final IconData? icon;
  final String? direction, tooltip;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final color = active ? scheme.primary : Theme.of(context).extension<MoneyColors>()!.muted;
    final pill = Material(
      color: active ? scheme.primary.withValues(alpha: 0.16) : Colors.transparent,
      shape: StadiumBorder(side: BorderSide(color: active ? scheme.primary : scheme.outlineVariant)),
      child: InkWell(
        customBorder: const StadiumBorder(),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
          child: Row(mainAxisSize: MainAxisSize.min, children: [
            Text(label, style: TextStyle(color: color, fontWeight: active ? FontWeight.w600 : FontWeight.w500, fontSize: 14)),
            if (active && icon != null) ...[const SizedBox(width: 4), Icon(icon, size: 16, color: color)],
            if (active && direction != null) ...[const SizedBox(width: 6), Text(direction!, style: TextStyle(color: color, fontSize: 12))],
          ]),
        ),
      ),
    );
    return Semantics(button: true, selected: active, child: active && tooltip != null ? Tooltip(message: tooltip!, child: pill) : pill);
  }
}
