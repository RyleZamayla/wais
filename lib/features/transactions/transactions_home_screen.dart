import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';

import '../../core/db/providers.dart';
import '../../core/db/repositories.dart';
import '../../core/db/tables.dart';
import '../../core/theme/app_theme.dart';
import '../../core/utils/category_icons.dart';
import '../../l10n/app_localizations.dart';

/// TEMPORARY Trans tab: a plain newest-first list so transactions can be added and edited.
/// Phase 4 replaces this with the Daily / Calendar / Monthly / Summary / Description views.
class TransactionsHomeScreen extends ConsumerWidget {
  const TransactionsHomeScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = AppLocalizations.of(context)!;
    final fmt = ref.watch(moneyFormatterProvider);
    final mc = Theme.of(context).extension<MoneyColors>()!;
    final txs = (ref.watch(allTransactionsProvider).value ?? const <TxRecord>[]).reversed.toList();
    final cats = {for (final c in ref.watch(allCategoriesProvider).value ?? const <CategoryInfo>[]) c.id: c};
    final names = {for (final a in ref.watch(accountsProvider).value ?? const <AccountInfo>[]) a.id: a.name};
    final df = DateFormat.MMMd(Localizations.localeOf(context).toString());

    return Scaffold(
      appBar: AppBar(title: Text(l.transTitle)),
      floatingActionButton: FloatingActionButton(
        tooltip: l.newTransaction,
        onPressed: () => context.push('/transactions/new'),
        child: const Icon(Icons.add),
      ),
      body: txs.isEmpty
          ? Center(child: Text(l.noTransactionsHint, style: const TextStyle(color: AppColors.muted)))
          : ListView.separated(
              padding: const EdgeInsets.only(bottom: 96),
              itemCount: txs.length,
              separatorBuilder: (_, _) => const Divider(height: 1),
              itemBuilder: (context, i) {
                final t = txs[i];
                final cat = cats[t.categoryId];
                final isTransfer = t.type == TxType.transfer;
                final color = switch (t.type) { TxType.income => mc.income, TxType.expense => mc.expense, TxType.transfer => mc.muted };
                final title = isTransfer ? l.transferLabel : (cat?.name ?? l.uncategorised);
                final where = isTransfer ? '${names[t.accountId] ?? '?'} → ${names[t.toAccountId] ?? '?'}' : (names[t.accountId] ?? '?');
                return ListTile(
                  leading: CircleAvatar(
                    backgroundColor: (cat == null ? AppColors.muted : Color(cat.colorValue)).withValues(alpha: 0.2),
                    child: Icon(isTransfer ? Icons.swap_horiz : categoryIcon(cat?.iconIndex ?? 21), color: cat == null ? AppColors.muted : Color(cat.colorValue)),
                  ),
                  title: Text(title),
                  subtitle: Text([df.format(t.date), where, if ((t.note ?? '').isNotEmpty) t.note!].join(' · ')),
                  trailing: Row(mainAxisSize: MainAxisSize.min, children: [
                    if (t.bookmarked) const Padding(padding: EdgeInsets.only(right: 6), child: Icon(Icons.star, size: 16, color: Color(0xFFFFB454))),
                    Text(fmt.withSymbol(t.amount), style: TextStyle(color: color, fontWeight: FontWeight.w600)),
                  ]),
                  onTap: () => context.push('/transactions/${t.id}'),
                );
              },
            ),
    );
  }
}
