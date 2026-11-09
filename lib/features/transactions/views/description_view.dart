import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/utils/tx_aggregates.dart';
import '../../../l10n/app_localizations.dart';
import '../transaction_providers.dart';
import '../transaction_widgets.dart';

/// Transactions of the month that have a description, searchable.
class DescriptionView extends ConsumerStatefulWidget {
  const DescriptionView({super.key});

  @override
  ConsumerState<DescriptionView> createState() => _DescriptionViewState();
}

class _DescriptionViewState extends ConsumerState<DescriptionView> {
  final _search = TextEditingController();

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context)!;
    final q = _search.text.trim().toLowerCase();
    final withDesc = ref.watchMonthTransactions().where((t) => (t.description ?? '').trim().isNotEmpty).toList();
    final shown = q.isEmpty
        ? withDesc
        : withDesc.where((t) => t.description!.toLowerCase().contains(q) || (t.note ?? '').toLowerCase().contains(q)).toList();

    return ListView(keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag, padding: const EdgeInsets.only(bottom: 96), children: [
      TotalsStrip(totals: totalsOf(withDesc)),
      Padding(
        padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
        child: TextField(
          controller: _search,
          onChanged: (_) => setState(() {}),
          decoration: InputDecoration(
            hintText: l.descriptionSearchHint,
            prefixIcon: const Icon(Icons.search),
            suffixIcon: q.isEmpty ? null : IconButton(icon: const Icon(Icons.close), onPressed: () => setState(_search.clear)),
          ),
        ),
      ),
      if (withDesc.isEmpty) EmptyNote(l.noDescriptions) else if (shown.isEmpty) EmptyNote(l.noMatches),
      for (final t in shown) TransactionTile(tx: t, showDate: true, showDescription: true),
    ]);
  }
}
