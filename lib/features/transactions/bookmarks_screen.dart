import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/db/providers.dart';
import '../../l10n/app_localizations.dart';
import 'transaction_widgets.dart';

/// Every bookmarked transaction, newest first (not affected by the Trans filter).
class BookmarksScreen extends ConsumerWidget {
  const BookmarksScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = AppLocalizations.of(context)!;
    final marked = (ref.watch(allTransactionsProvider).value ?? const []).where((t) => t.bookmarked).toList().reversed.toList();
    return Scaffold(
      appBar: AppBar(title: Text(l.bookmarksTitle)),
      body: marked.isEmpty
          ? EmptyNote(l.noBookmarks)
          : ListView.builder(
              itemCount: marked.length,
              itemBuilder: (_, i) => TransactionTile(tx: marked[i], showDate: true, showDescription: true),
            ),
    );
  }
}
