import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';

import '../../core/db/providers.dart';
import '../../core/db/repositories.dart';
import '../../core/db/tables.dart';
import '../../core/theme/app_theme.dart';
import '../../core/utils/tx_aggregates.dart';
import '../../l10n/app_localizations.dart';
import 'transaction_providers.dart';

/// Where an account group's expense on the Overview tab comes from: the month's expenses (and
/// transfer fees) in that group's accounts, each opening for editing.
class GroupExpensesScreen extends ConsumerWidget {
  const GroupExpensesScreen({super.key, required this.groupId});
  final int groupId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = AppLocalizations.of(context)!;
    final fmt = ref.watchMoney();
    final mc = Theme.of(context).extension<MoneyColors>()!;
    final locale = Localizations.localeOf(context).toString();
    final groups = ref.watch(groupsProvider).value ?? const <AccountGroupInfo>[];
    final accounts = ref.watch(accountsProvider).value ?? const <AccountInfo>[];
    final group = groups.where((g) => g.id == groupId).firstOrNull;
    if (group == null) return Scaffold(appBar: AppBar(), body: const SizedBox());
    final month = ref.watch(selectedMonthProvider);
    final lookup = ref.watchTxLookup();
    final rows = expensesOfGroup(ref.watchMonthTransactions(), accounts, groupId);
    final total = rows.fold<int>(0, (sum, r) => sum + r.spent);
    final df = DateFormat.MMMd(locale);

    return Scaffold(
      appBar: AppBar(title: Text(group.name)),
      body: ListView(padding: const EdgeInsets.only(bottom: 24), children: [
        Container(
          margin: const EdgeInsets.fromLTRB(16, 4, 16, 12),
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(color: Theme.of(context).colorScheme.surfaceContainer, borderRadius: BorderRadius.circular(16)),
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(DateFormat.yMMMM(locale).format(month), style: TextStyle(color: mc.muted, fontSize: 12)),
            const SizedBox(height: 4),
            Text(fmt.withSymbol(total), style: TextStyle(fontSize: 28, fontWeight: FontWeight.w700, color: mc.expense)),
          ]),
        ),
        for (final r in rows)
          ListTile(
            onTap: () => context.push('/transactions/${r.tx.id}'),
            title: Text(_title(l, lookup, r.tx), maxLines: 2, overflow: TextOverflow.ellipsis),
            subtitle: Text([df.format(r.tx.date), lookup.accountName(r.tx.accountId)].join(' · ')),
            trailing: Text(fmt.withSymbol(r.spent), style: TextStyle(fontWeight: FontWeight.w600, color: mc.expense)),
          ),
        if (rows.isEmpty) Padding(padding: const EdgeInsets.all(24), child: Center(child: Text(l.summaryNoExpenses, style: TextStyle(color: mc.muted)))),
      ]),
    );
  }

  /// The note if there is one, else the category; a transfer counts only for its fee.
  static String _title(AppLocalizations l, TxLookup lookup, TxRecord t) {
    final note = (t.note ?? '').trim();
    if (note.isNotEmpty) return note;
    if (t.type == TxType.transfer) return l.transferFees;
    return lookup.categories[t.categoryId]?.name ?? l.uncategorised;
  }
}
