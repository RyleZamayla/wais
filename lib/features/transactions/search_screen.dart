import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/db/providers.dart';
import '../../core/db/repositories.dart';
import '../../core/db/tables.dart';
import '../../l10n/app_localizations.dart';
import 'transaction_providers.dart';
import 'transaction_widgets.dart';

/// Search every transaction (all dates, ignoring the Trans filter) by note, description,
/// category, account or amount.
class SearchScreen extends ConsumerStatefulWidget {
  const SearchScreen({super.key});

  @override
  ConsumerState<SearchScreen> createState() => _SearchScreenState();
}

class _SearchScreenState extends ConsumerState<SearchScreen> {
  final _query = TextEditingController();

  @override
  void dispose() {
    _query.dispose();
    super.dispose();
  }

  bool _matches(TxRecord t, String q, TxLookup lookup, String uncategorised) {
    bool has(String? s) => (s ?? '').toLowerCase().contains(q);
    final amountText = (t.amount / 100).toStringAsFixed(2);
    final digits = q.replaceAll(',', '');
    return has(t.note) ||
        has(t.description) ||
        has(lookup.categories[t.categoryId]?.name ?? (t.type == TxType.transfer ? null : uncategorised)) ||
        has(lookup.accountName(t.accountId)) ||
        (t.toAccountId != null && has(lookup.accountName(t.toAccountId))) ||
        (digits.isNotEmpty && amountText.contains(digits));
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context)!;
    final q = _query.text.trim().toLowerCase();
    final lookup = ref.watchTxLookup();
    final all = ref.watch(allTransactionsProvider).value ?? const <TxRecord>[];
    final results = q.isEmpty ? const <TxRecord>[] : all.reversed.where((t) => _matches(t, q, lookup, l.uncategorised.toLowerCase())).toList();

    return Scaffold(
      appBar: AppBar(
        title: TextField(
          controller: _query,
          autofocus: true,
          onChanged: (_) => setState(() {}),
          decoration: InputDecoration(hintText: l.searchHint, border: InputBorder.none, filled: false),
        ),
        actions: [if (q.isNotEmpty) IconButton(tooltip: l.closeLabel, icon: const Icon(Icons.close), onPressed: () => setState(_query.clear))],
      ),
      body: q.isEmpty
          ? EmptyNote(l.searchPrompt)
          : results.isEmpty
              ? EmptyNote(l.noMatches)
              : ListView.builder(
                  keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
                  itemCount: results.length,
                  itemBuilder: (_, i) => TransactionTile(tx: results[i], showDate: true, showDescription: true),
                ),
    );
  }
}
