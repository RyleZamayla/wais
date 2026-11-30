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
/// those transactions. The sort choice comes from [NoteSortBar], which the Stats tab keeps pinned above.
class NoteView extends ConsumerWidget {
  const NoteView({super.key, required this.kind, required this.sort, required this.descending});
  final TxType kind;
  final NoteSort sort;
  final bool descending;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = AppLocalizations.of(context)!;
    final fmt = ref.watchMoney();
    final mc = Theme.of(context).extension<MoneyColors>()!;
    final range = ref.watchStatsRange();
    final groups = sortNoteGroups(noteGroups(ref.watchTransactionsIn(range), kind), sort, descending: descending);
    final color = kind == TxType.income ? mc.income : mc.expense;

    if (groups.isEmpty) {
      return ListView(padding: const EdgeInsets.only(bottom: 32), children: [EmptyNote(l.noTransactionsPeriod)]);
    }
    // Built only as they scroll into view: a long period can hold thousands of different notes.
    return ListView.builder(
      padding: const EdgeInsets.only(bottom: 32),
      itemCount: groups.length,
      itemBuilder: (_, index) {
        final g = groups[index];
        return InkWell(
          onTap: () => context.push('/stats/note?type=${kind.name}&text=${Uri.encodeQueryComponent(g.key)}'),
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
                decoration: BoxDecoration(color: context.mc.surfaceHigh, borderRadius: BorderRadius.circular(10)),
                child: Text('${g.count}', style: TextStyle(fontSize: 12, color: mc.muted)),
              ),
              const SizedBox(width: 12),
              Text(fmt.withSymbol(g.total), style: TextStyle(color: color, fontWeight: FontWeight.w600)),
              Icon(Icons.chevron_right, size: 20, color: mc.muted),
            ]),
          ),
        );
      },
    );
  }
}

/// "Sort by" and the three ways of sorting, as one tinted strip that matches the toggle above it.
/// The chosen one is filled and shows its direction; tapping it again flips it.
class NoteSortBar extends StatelessWidget {
  const NoteSortBar({super.key, required this.sort, required this.descending, required this.onChanged});
  final NoteSort sort;
  final bool descending;
  final void Function(NoteSort sort, bool descending) onChanged;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context)!;
    final scheme = Theme.of(context).colorScheme;
    final mc = Theme.of(context).extension<MoneyColors>()!;

    Widget option(NoteSort value, String label) {
      final active = sort == value;
      final isName = value == NoteSort.name;
      final color = active ? scheme.onPrimaryContainer : mc.muted;
      final tooltip = isName ? null : (descending ? l.sortHighFirst : l.sortLowFirst);
      final segment = Material(
        color: active ? scheme.primaryContainer : Colors.transparent,
        borderRadius: BorderRadius.circular(9),
        child: InkWell(
          borderRadius: BorderRadius.circular(9),
          // Amounts and counts start biggest first, names A to Z.
          onTap: () => active ? onChanged(value, !descending) : onChanged(value, !isName),
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: 8, horizontal: 6),
            child: Row(mainAxisAlignment: MainAxisAlignment.center, mainAxisSize: MainAxisSize.min, children: [
              Flexible(child: Text(label, maxLines: 1, overflow: TextOverflow.ellipsis, style: TextStyle(color: color, fontWeight: active ? FontWeight.w700 : FontWeight.w500, fontSize: 13))),
              // Numbers show an arrow (down: biggest first); names show the alphabet order instead.
              if (active && !isName) ...[const SizedBox(width: 3), Icon(descending ? Icons.arrow_downward : Icons.arrow_upward, size: 15, color: color)],
              if (active && isName) ...[const SizedBox(width: 4), Text(descending ? l.sortZToA : l.sortAToZ, style: TextStyle(color: color, fontSize: 11))],
            ]),
          ),
        ),
      );
      return Expanded(child: Semantics(button: true, selected: active, child: active && tooltip != null ? Tooltip(message: tooltip, child: segment) : segment));
    }

    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 10, 16, 6),
      child: Container(
        padding: const EdgeInsets.all(3),
        decoration: BoxDecoration(color: scheme.surfaceContainer, borderRadius: BorderRadius.circular(12)),
        child: Row(children: [
          Padding(
            padding: const EdgeInsets.only(left: 10, right: 8),
            child: Text(l.sortBy, style: TextStyle(color: mc.muted, fontSize: 12)),
          ),
          option(NoteSort.amount, l.sortAmount),
          option(NoteSort.count, l.sortCount),
          option(NoteSort.name, l.sortName),
        ]),
      ),
    );
  }
}
