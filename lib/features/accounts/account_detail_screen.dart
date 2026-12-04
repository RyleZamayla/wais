import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';

import '../../core/db/providers.dart';
import '../../core/db/repositories.dart';
import '../../core/db/tables.dart';
import '../../core/theme/app_theme.dart';
import '../../core/utils/balance.dart';
import '../../core/utils/card_billing.dart';
import '../../core/utils/plan_accounts.dart';
import '../../l10n/app_localizations.dart';
import 'account_widgets.dart';

class AccountDetailScreen extends ConsumerWidget {
  const AccountDetailScreen({super.key, required this.accountId});
  final int accountId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = AppLocalizations.of(context)!;
    final fmt = ref.watchMoney();
    final mc = Theme.of(context).extension<MoneyColors>()!;
    final accounts = ref.watch(accountsProvider).value ?? const <AccountInfo>[];
    final account = accounts.where((a) => a.id == accountId).firstOrNull;
    if (account == null) return Scaffold(appBar: AppBar(), body: const SizedBox());
    final groups = ref.watch(groupsProvider).value ?? const <AccountGroupInfo>[];
    final planOf = planByAccount(ref.watch(plansProvider).value ?? const <PlanInfo>[]);
    final plan = planOf[accountId];
    final legacy = needsPlanSetup(account, groups, planOf);
    final isCard = groups.where((g) => g.id == account.groupId).firstOrNull?.kind == AccountKind.card;
    final txs = ref.watch(accountTransactionsProvider(accountId)).value ?? const <TxRecord>[];
    final cats = {for (final c in ref.watch(allCategoriesProvider).value ?? const <CategoryInfo>[]) c.id: c.name};
    final nameOf = {for (final a in accounts) a.id: a.name};
    final running = runningBalances(account.openingBalance, txs, accountId);
    final df = DateFormat.MMMd(Localizations.localeOf(context).toString());

    String title(TxRecord t) {
      if (t.type == TxType.transfer) {
        return t.accountId == accountId ? l.transferTo(nameOf[t.toAccountId] ?? '?') : l.transferFrom(nameOf[t.accountId] ?? '?');
      }
      return cats[t.categoryId] ?? l.uncategorised;
    }

    final header = Container(
      margin: const EdgeInsets.fromLTRB(16, 4, 16, 12),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(color: Theme.of(context).colorScheme.surfaceContainer, borderRadius: BorderRadius.circular(16)),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Text(l.currentBalance, style: TextStyle(color: mc.muted, fontSize: 12)),
        const SizedBox(height: 4),
        Text(fmt.withSymbol(account.balance),
            style: TextStyle(fontSize: 28, fontWeight: FontWeight.w700, color: account.balance < 0 ? mc.expense : mc.income)),
        if (isCard) ...[
          const SizedBox(height: 12),
          CardBillingInfo(billing: computeCardBilling(account: account, txs: txs, today: DateTime.now())),
        ],
        if (legacy) ...[
          const SizedBox(height: 8),
          Text(l.accountPlanSetup, key: const Key('account-plan-setup'), style: TextStyle(color: mc.expense, fontWeight: FontWeight.w600)),
          const SizedBox(height: 2),
          Text(l.accountPlanSetupHelp, style: TextStyle(color: mc.muted)),
          TextButton(
            key: const Key('account-adopt'),
            // Money you owe is a negative balance; a positive one is money owed to you.
            onPressed: () => context.push('/plans/new-loan?adopt=${account.id}&kind=${account.balance > 0 ? 'lent' : 'borrowed'}'),
            child: Text(l.accountPlanSetupAction),
          ),
        ],
        if ((account.description ?? '').isNotEmpty) ...[
          const SizedBox(height: 8),
          Text(account.description!, style: TextStyle(color: mc.muted)),
        ],
      ]),
    );
Widget txRow(int i) => ListTile(
        onTap: () => context.push('/transactions/${txs[i].id}'), // open the transaction to edit it
        title: Text(title(txs[i])),
        subtitle: Text([df.format(txs[i].date), if ((txs[i].note ?? '').isNotEmpty) txs[i].note!].join(' · ')),
        trailing: Column(mainAxisAlignment: MainAxisAlignment.center, crossAxisAlignment: CrossAxisAlignment.end, children: [
          Text(
            fmt.withSymbol(txEffect(txs[i], accountId)),
            style: TextStyle(fontWeight: FontWeight.w600, color: txEffect(txs[i], accountId) < 0 ? mc.expense : mc.income),
          ),
          Text(fmt.withSymbol(running[i]), style: TextStyle(fontSize: 12, color: mc.muted)),
        ]),
      );
final openingRow = ListTile(
      title: Text(l.openingBalanceRow, style: TextStyle(color: mc.muted)),
      trailing: Text(fmt.withSymbol(account.openingBalance), style: TextStyle(color: mc.muted)),
    );
final emptyNote = Padding(padding: const EdgeInsets.all(24), child: Center(child: Text(l.noTransactions, style: TextStyle(color: mc.muted))));

    return Scaffold(
      appBar: AppBar(
        title: Text(account.name),
        actions: [
          if (plan != null)
            TextButton(key: const Key('account-open-plan'), onPressed: () => context.push('/plans/${plan.id}'), child: Text(l.plansTitle))
          else ...[
          IconButton(tooltip: l.edit, icon: const Icon(Icons.edit_outlined), onPressed: () => context.push('/accounts/$accountId/edit')),
          IconButton(
            tooltip: l.delete,
            icon: const Icon(Icons.delete_outline),
            onPressed: () async {
              await confirmDeleteAccount(context, ref, account);
              final still = (await ref.read(accountRepoProvider).watchAccounts().first).any((a) => a.id == accountId);
              if (!still && context.mounted) context.pop();
            },
          ),
          ],
        ],
      ),
      // Rows are built only as they scroll into view: a busy account can have tens of thousands.
      body: ListView.builder(
        padding: const EdgeInsets.only(bottom: 24),
        itemCount: txs.length + (txs.isEmpty ? 3 : 2),
        itemBuilder: (_, row) {
          if (row == 0) return header;
          if (row <= txs.length) {
            final i = txs.length - row; // newest first
            return txRow(i);
          }
          if (row == txs.length + 1) return openingRow;
          return emptyNote;
        },
      ),
    );
  }
}
