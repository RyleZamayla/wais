import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/db/providers.dart';
import '../../core/db/repositories.dart';
import '../../core/db/tables.dart';
import '../../core/theme/app_theme.dart';
import '../../core/utils/account_summary.dart';
import '../../core/utils/card_billing.dart';
import '../../core/utils/list_utils.dart';
import '../../core/utils/plan_accounts.dart';
import '../plans/plan_widgets.dart' show planTagLabel;
import '../../l10n/app_localizations.dart';
import 'account_widgets.dart';
import '../tour/tour_targets.dart';

class AccountsScreen extends ConsumerStatefulWidget {
  const AccountsScreen({super.key});

  @override
  ConsumerState<AccountsScreen> createState() => _AccountsScreenState();
}

class _AccountsScreenState extends ConsumerState<AccountsScreen> {
  bool _editing = false;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context)!;
    final groups = ref.watch(groupsProvider).value ?? const <AccountGroupInfo>[];
    final accounts = ref.watch(accountsProvider).value ?? const <AccountInfo>[];
    final txs = ref.watch(allTransactionsProvider).value ?? const <TxRecord>[];
    final totals = summarise(accounts);

    return Scaffold(
      appBar: AppBar(
        title: Text(l.tabAccounts),
        actions: [
          IconButton(
            key: tourKey(TourTarget.accountsEdit),
            tooltip: _editing ? l.done : l.edit,
            icon: Icon(_editing ? Icons.check : Icons.edit_outlined),
            onPressed: () => setState(() => _editing = !_editing),
          ),
          IconButton(key: tourKey(TourTarget.accountsAdd), tooltip: l.addAccount, icon: const Icon(Icons.add), onPressed: () => context.push('/accounts/add')),
        ],
      ),
      body: Column(children: [
        TotalsHeader(totals: totals),
        Expanded(
          child: accounts.isEmpty && !_editing
              ? Center(child: Text(l.noAccounts, style: TextStyle(color: context.mc.muted)))
              : _editing
                  ? _EditList(groups: groups, accounts: accounts)
                  : _ViewList(groups: groups, accounts: accounts, txs: txs),
        ),
      ]),
    );
  }
}

class TotalsHeader extends ConsumerWidget {
  const TotalsHeader({super.key, required this.totals});
  final AccountTotals totals;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = AppLocalizations.of(context)!;
    final fmt = ref.watchMoney();
    final mc = Theme.of(context).extension<MoneyColors>()!;
    final scheme = Theme.of(context).colorScheme;
    final flow = totals.assets + totals.liabilities;
    final assetShare = flow <= 0 ? 1.0 : totals.assets / flow;
    Widget part(String label, int v, Color c) => Row(mainAxisSize: MainAxisSize.min, children: [
          Container(width: 8, height: 8, decoration: BoxDecoration(color: c, shape: BoxShape.circle)),
          const SizedBox(width: 6),
          Text('$label ', style: TextStyle(color: mc.muted, fontSize: 12)),
          Text(fmt.plain(v), style: TextStyle(color: v == 0 ? mc.muted : c, fontSize: 14, fontWeight: FontWeight.w600)),
        ]);
    return Container(
      margin: const EdgeInsets.fromLTRB(16, 4, 16, 12),
      padding: const EdgeInsets.fromLTRB(20, 16, 20, 16),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(24),
        gradient: LinearGradient(begin: Alignment.topLeft, end: Alignment.bottomRight, colors: [scheme.primary.withValues(alpha: scheme.brightness == Brightness.light ? 0.10 : 0.22), scheme.surfaceContainer]),
      ),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Text(l.netWorth, style: TextStyle(color: mc.muted, fontSize: 12, letterSpacing: 0.4)),
        const SizedBox(height: 2),
        FittedBox(fit: BoxFit.scaleDown, child: Text(fmt.withSymbol(totals.total), style: TextStyle(color: scheme.onSurface, fontSize: 30, fontWeight: FontWeight.w800))),
        const SizedBox(height: 12),
        ClipRRect(
          borderRadius: BorderRadius.circular(4),
          child: SizedBox(
            height: 6,
            child: Row(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
              Expanded(flex: (assetShare * 1000).round().clamp(1, 1000), child: ColoredBox(color: mc.income)),
              if (assetShare < 1) ...[const SizedBox(width: 2), Expanded(flex: ((1 - assetShare) * 1000).round().clamp(1, 999), child: ColoredBox(color: mc.expense))],
            ]),
          ),
        ),
        const SizedBox(height: 10),
        Wrap(spacing: 18, runSpacing: 4, children: [
          part(l.assets, totals.assets, mc.income),
          part(l.liabilities, -totals.liabilities, mc.expense), // shown as the amount owed, without a minus sign
        ]),
      ]),
    );
  }
}

class _ViewList extends ConsumerWidget {
  const _ViewList({required this.groups, required this.accounts, required this.txs});
  final List<AccountGroupInfo> groups;
  final List<AccountInfo> accounts;
  final List<TxRecord> txs;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = AppLocalizations.of(context)!;
    final fmt = ref.watchMoney();
    final mc = Theme.of(context).extension<MoneyColors>()!;
    final today = DateTime.now();
    final planOf = planByAccount(ref.watch(plansProvider).value ?? const <PlanInfo>[]);
    // Plan accounts are shown together under "Plans", whichever group they were saved in, and open the plan.
    final regular = [for (final a in accounts) if (!a.hidden && !planOf.containsKey(a.id)) a];
    final planAccounts = [for (final a in accounts) if (!a.hidden && planOf.containsKey(a.id)) a];
    final shown = groups.where((g) => regular.any((a) => a.groupId == g.id)).toList();
    Widget total(Iterable<AccountInfo> list) => Text(
          fmt.withSymbol(list.where((a) => a.includeInTotals).fold<int>(0, (s, a) => s + a.balance)),
          style: TextStyle(color: mc.muted, fontWeight: FontWeight.w600),
        );
    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 0, 16, 24),
      children: [
        for (final g in shown)
          GroupCard(
            title: g.name,
            trailing: total(regular.where((a) => a.groupId == g.id)),
            children: [
              for (final a in regular.where((a) => a.groupId == g.id))
                AccountRow(
                  account: a,
                  isCard: g.kind == AccountKind.card,
                  billing: g.kind == AccountKind.card ? computeCardBilling(account: a, txs: txs, today: today) : null,
                  tag: needsPlanSetup(a, groups, planOf) ? l.accountPlanSetup : null,
                  warn: true,
                  onTap: () => context.push('/accounts/${a.id}'),
                ),
            ],
          ),
        if (planAccounts.isNotEmpty)
          GroupCard(
            key: const Key('accounts-plans'),
            title: l.plansGroup,
            trailing: total(planAccounts),
            children: [
              for (final a in planAccounts)
                AccountRow(
                  account: a,
                  isCard: false,
                  tag: planTagLabel(l, planOf[a.id]!.kind),
                  onTap: () => context.push('/plans/${planOf[a.id]!.id}'),
                ),
            ],
          ),
      ],
    );
  }
}

class _EditList extends ConsumerWidget {
  const _EditList({required this.groups, required this.accounts});
  final List<AccountGroupInfo> groups;
  final List<AccountInfo> accounts;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final repo = ref.read(accountRepoProvider);
    return ReorderableListView(
      buildDefaultDragHandles: false,
      padding: const EdgeInsets.fromLTRB(16, 0, 16, 24),
      onReorder: (o, n) => repo.reorderGroups([for (final g in reordered(groups, o, n)) g.id]),
      children: [
        for (var i = 0; i < groups.length; i++)
          Container(
            key: ValueKey('g${groups[i].id}'),
            margin: const EdgeInsets.only(bottom: 12),
            decoration: BoxDecoration(color: Theme.of(context).colorScheme.surfaceContainer, borderRadius: BorderRadius.circular(16)),
            child: Column(children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 8, 8, 0),
                child: Row(children: [
                  Expanded(child: Text(groups[i].name, style: TextStyle(color: context.mc.muted, fontWeight: FontWeight.w600))),
                  ReorderableDragStartListener(index: i, child: const Padding(padding: EdgeInsets.all(8), child: Icon(Icons.drag_handle))),
                ]),
              ),
              _EditAccounts(group: groups[i], accounts: accounts.where((a) => a.groupId == groups[i].id).toList()),
            ]),
          ),
      ],
    );
  }
}

class _EditAccounts extends ConsumerWidget {
  const _EditAccounts({required this.group, required this.accounts});
  final AccountGroupInfo group;
  final List<AccountInfo> accounts;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = AppLocalizations.of(context)!;
    final repo = ref.read(accountRepoProvider);
    final planOf = planByAccount(ref.watch(plansProvider).value ?? const <PlanInfo>[]);
    return ReorderableListView(
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      buildDefaultDragHandles: false,
      onReorder: (o, n) => repo.reorderAccounts([for (final a in reordered(accounts, o, n)) a.id]),
      children: [
        for (var i = 0; i < accounts.length; i++)
          ListTile(
            key: ValueKey('a${accounts[i].id}'),
            leading: planOf.containsKey(accounts[i].id)
                ? IconButton(
                    tooltip: l.accountPlanManaged,
                    icon: Icon(Icons.lock_outline, color: context.mc.muted),
                    onPressed: () => ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(l.accountPlanManaged))),
                  )
                : IconButton(
                    tooltip: l.delete,
                    icon: Icon(Icons.remove_circle, color: context.mc.expense),
                    onPressed: () => confirmDeleteAccount(context, ref, accounts[i]),
                  ),
            title: Text(accounts[i].name, style: TextStyle(color: accounts[i].hidden ? context.mc.muted : null)),
            onTap: () => context.push(planOf.containsKey(accounts[i].id) ? '/plans/${planOf[accounts[i].id]!.id}' : '/accounts/${accounts[i].id}/edit'),
            trailing: Row(mainAxisSize: MainAxisSize.min, children: [
              IconButton(
                tooltip: accounts[i].hidden ? l.showAccount : l.hideAccount,
                icon: Icon(accounts[i].hidden ? Icons.visibility_off_outlined : Icons.visibility_outlined),
                onPressed: () => repo.setHidden(accounts[i].id, !accounts[i].hidden),
              ),
              ReorderableDragStartListener(index: i, child: const Padding(padding: EdgeInsets.all(8), child: Icon(Icons.drag_handle))),
            ]),
          ),
      ],
    );
  }
}
