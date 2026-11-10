import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';

import '../../core/db/providers.dart';
import '../../core/db/repositories.dart';
import '../../core/db/tables.dart';
import '../../core/theme/app_theme.dart';
import '../../core/utils/money.dart';
import '../../core/utils/period.dart';
import '../../core/utils/tx_aggregates.dart';
import '../../core/utils/tx_filter.dart';
import '../../l10n/app_localizations.dart';
import 'transaction_providers.dart';
import 'transaction_widgets.dart';

/// Choose which income categories, expense categories and accounts the Trans views include.
/// Edits are a draft until "Apply".
class FilterScreen extends ConsumerStatefulWidget {
  const FilterScreen({super.key});

  @override
  ConsumerState<FilterScreen> createState() => _FilterScreenState();
}

class _FilterScreenState extends ConsumerState<FilterScreen> with SingleTickerProviderStateMixin {
  late final TabController _tab = TabController(length: 3, vsync: this);
  Set<int> _income = {}, _expense = {}, _accounts = {};
  bool _initialised = false;

  @override
  void dispose() {
    _tab.dispose();
    super.dispose();
  }

  Set<int> _allCategoryIds(TxType type) =>
      {...ref.readCategories(type).map((c) => c.id), kUncategorisedId, if (type == TxType.expense) kTransferFeeId};

  Set<int> _allAccountIds() => {...(ref.read(accountsProvider).value ?? const <AccountInfo>[]).map((a) => a.id)};

  void _selectEverything() {
    _income = _allCategoryIds(TxType.income);
    _expense = _allCategoryIds(TxType.expense);
    _accounts = _allAccountIds();
  }

  void _initFromCurrentFilter() {
    final f = ref.read(txFilterProvider);
    _income = f.incomeCategoryIds == null ? _allCategoryIds(TxType.income) : {...f.incomeCategoryIds!};
    _expense = f.expenseCategoryIds == null ? _allCategoryIds(TxType.expense) : {...f.expenseCategoryIds!};
    _accounts = f.accountIds == null ? _allAccountIds() : {...f.accountIds!};
  }

  Set<int>? _nullIfAll(Set<int> selected, Set<int> all) => selected.containsAll(all) ? null : {...selected};

  void _apply() {
    ref.read(txFilterProvider.notifier).set(TxFilter(
          incomeCategoryIds: _nullIfAll(_income, _allCategoryIds(TxType.income)),
          expenseCategoryIds: _nullIfAll(_expense, _allCategoryIds(TxType.expense)),
          accountIds: _nullIfAll(_accounts, _allAccountIds()),
        ));
    context.pop();
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context)!;
    final fmt = ref.watchMoney();
    final mc = Theme.of(context).extension<MoneyColors>()!;
    final accountsLoaded = ref.watch(accountsProvider).hasValue && ref.watch(allCategoriesProvider).hasValue && ref.watch(groupsProvider).hasValue;
    if (!accountsLoaded) return Scaffold(appBar: AppBar(), body: const Center(child: CircularProgressIndicator()));
    if (!_initialised) {
      _initialised = true;
      _initFromCurrentFilter();
    }

    final month = ref.watch(selectedMonthProvider);
    final range = ref.watchMonthRange();
    final all = ref.watch(allTransactionsProvider).value ?? const <TxRecord>[];
    final monthAll = all.where((t) => range.contains(dateOnly(t.date))).toList();
    final draft = TxFilter(incomeCategoryIds: _income, expenseCategoryIds: _expense, accountIds: _accounts);
    final draftTotals = totalsOf(monthAll.where(draft.matches));
    final allTotals = totalsOf(monthAll);
    double share(int part, int whole) => whole == 0 ? 1 : (part / whole).clamp(0.0, 1.0);

    Widget ring(String label, double fraction, int amount, Color color) => Expanded(
          child: Column(children: [
            Text(label, style: TextStyle(color: mc.muted, fontSize: 12)),
            const SizedBox(height: 6),
            SizedBox(
              width: 76,
              height: 76,
              child: Stack(alignment: Alignment.center, children: [
                SizedBox.expand(child: CircularProgressIndicator(value: fraction, strokeWidth: 8, color: color, backgroundColor: color.withValues(alpha: 0.18))),
                Text('${(fraction * 100).round()}%', style: const TextStyle(fontWeight: FontWeight.w600)),
              ]),
            ),
            const SizedBox(height: 6),
            Text(fmt.withSymbol(amount), style: TextStyle(color: color, fontSize: 13)),
          ]),
        );

    return Scaffold(
      appBar: AppBar(
        leading: IconButton(tooltip: l.closeLabel, icon: const Icon(Icons.close), onPressed: () => context.pop()),
        title: Text(l.filterTitle),
        actions: [TextButton(onPressed: () => setState(_selectEverything), child: Text(l.filterReset))],
        bottom: TabBar(controller: _tab, tabs: [Tab(text: l.typeIncome), Tab(text: l.typeExpense), Tab(text: l.filterAccount)]),
      ),
      bottomNavigationBar: SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 12),
          child: FilledButton(onPressed: _apply, child: Padding(padding: const EdgeInsets.all(12), child: Text(l.filterApply))),
        ),
      ),
      body: Column(children: [
        PeriodNavigator(
          label: DateFormat.yMMM(Localizations.localeOf(context).toString()).format(month),
          onPrevious: () => ref.read(selectedMonthProvider.notifier).shiftMonths(-1),
          onNext: () => ref.read(selectedMonthProvider.notifier).shiftMonths(1),
          onToday: () => ref.read(selectedMonthProvider.notifier).goToToday(),
        ),
        Padding(padding: const EdgeInsets.fromLTRB(16, 0, 16, 8), child: Text(l.filterHint, style: TextStyle(color: mc.muted, fontSize: 12))),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16),
          child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
            ring(l.typeIncome, share(draftTotals.income, allTotals.income), draftTotals.income, mc.income),
            ring(l.typeExpense, share(draftTotals.expense, allTotals.expense), draftTotals.expense, mc.expense),
            Expanded(
              child: Column(children: [
                Text(l.total, style: TextStyle(color: mc.muted, fontSize: 12)),
                const SizedBox(height: 30),
                FittedBox(child: Text(fmt.withSymbol(draftTotals.net), style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w600))),
              ]),
            ),
          ]),
        ),
        const SizedBox(height: 8),
        Expanded(
          child: TabBarView(controller: _tab, children: [
            _CategoryList(type: TxType.income, selected: _income, amounts: amountByCategory(monthAll, TxType.income), onChanged: (s) => setState(() => _income = s)),
            _CategoryList(type: TxType.expense, selected: _expense, amounts: amountByCategory(monthAll, TxType.expense), onChanged: (s) => setState(() => _expense = s)),
            _AccountList(selected: _accounts, flows: flowByAccount(monthAll), onChanged: (s) => setState(() => _accounts = s)),
          ]),
        ),
      ]),
    );
  }
}

/// "All" row with a tri-state checkbox.
class _AllRow extends StatelessWidget {
  const _AllRow({required this.selected, required this.all, required this.onChanged});
  final Set<int> selected, all;
  final ValueChanged<Set<int>> onChanged;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context)!;
    final everything = selected.containsAll(all);
    return CheckboxListTile(
      tristate: true,
      value: everything ? true : (selected.isEmpty ? false : null),
      onChanged: (_) => onChanged(everything ? <int>{} : {...all}),
      controlAffinity: ListTileControlAffinity.leading,
      title: Text(l.filterAll, style: const TextStyle(fontWeight: FontWeight.w600)),
    );
  }
}

class _CategoryList extends ConsumerWidget {
  const _CategoryList({required this.type, required this.selected, required this.amounts, required this.onChanged});
  final TxType type;
  final Set<int> selected;
  final Map<int, int> amounts;
  final ValueChanged<Set<int>> onChanged;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = AppLocalizations.of(context)!;
    final fmt = ref.watchMoney();
    final mc = Theme.of(context).extension<MoneyColors>()!;
    final cats = ref.watchCategories(type);
    final top = cats.where((c) => c.parentId == null).toList();
    final all = {...cats.map((c) => c.id), kUncategorisedId, if (type == TxType.expense) kTransferFeeId};
    final color = type == TxType.income ? mc.income : mc.expense;

    void set(Iterable<int> ids, bool on) {
      final next = {...selected};
      on ? next.addAll(ids) : next.removeAll(ids);
      onChanged(next);
    }

    Widget row(String name, int id, {double indent = 0, Iterable<int>? alsoToggle}) => CheckboxListTile(
          value: selected.contains(id),
          onChanged: (on) => set([id, ...?alsoToggle], on ?? false),
          controlAffinity: ListTileControlAffinity.leading,
          contentPadding: EdgeInsets.only(left: 16 + indent, right: 16),
          title: Text(name),
          secondary: amounts[id] == null ? null : Text(fmt.withSymbol(amounts[id]!), style: TextStyle(color: color, fontSize: 13)),
        );

    return ListView(children: [
      _AllRow(selected: selected, all: all, onChanged: onChanged),
      for (final c in top) ...[
        row(c.name, c.id, alsoToggle: cats.where((s) => s.parentId == c.id).map((s) => s.id)),
        for (final s in cats.where((x) => x.parentId == c.id)) row(s.name, s.id, indent: 32),
      ],
      row(l.uncategorised, kUncategorisedId),
      if (type == TxType.expense) row(l.transferFees, kTransferFeeId),
      Divider(height: 1, color: mc.muted.withValues(alpha: 0.2)),
    ]);
  }
}

class _AccountList extends ConsumerWidget {
  const _AccountList({required this.selected, required this.flows, required this.onChanged});
  final Set<int> selected;
  final Map<int, AccountFlow> flows;
  final ValueChanged<Set<int>> onChanged;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = AppLocalizations.of(context)!;
    final fmt = ref.watchMoney();
    final mc = Theme.of(context).extension<MoneyColors>()!;
    final accounts = ref.watch(accountsProvider).value ?? const <AccountInfo>[];
    final groups = ref.watch(groupsProvider).value ?? const <AccountGroupInfo>[];
    final all = {...accounts.map((a) => a.id)};

    return ListView(children: [
      _AllRow(selected: selected, all: all, onChanged: onChanged),
      for (final g in groups)
        if (accounts.any((a) => a.groupId == g.id)) ...[
          Padding(padding: const EdgeInsets.fromLTRB(16, 12, 16, 2), child: Text(g.name, style: TextStyle(color: mc.muted, fontSize: 12))),
          for (final a in accounts.where((a) => a.groupId == g.id))
            CheckboxListTile(
              value: selected.contains(a.id),
              onChanged: (on) {
                final next = {...selected};
                (on ?? false) ? next.add(a.id) : next.remove(a.id);
                onChanged(next);
              },
              controlAffinity: ListTileControlAffinity.leading,
              title: Text(a.name),
              subtitle: _flowColumn(l, fmt, mc, flows[a.id]), // under the name, so long amounts wrap instead of squeezing the row
            ),
        ],
    ]);
  }

  Widget? _flowColumn(AppLocalizations l, MoneyFormatter fmt, MoneyColors mc, AccountFlow? f) {
    if (f == null) return null;
    Widget line(String text, Color c) => Text(text, style: TextStyle(color: c, fontSize: 12));
    return Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.start, children: [
      Wrap(spacing: 12, children: [
        line(fmt.withSymbol(f.income), mc.income),
        line(fmt.withSymbol(f.expense), mc.expense),
      ]),
      if (f.transferIn > 0 || f.transferOut > 0)
        Wrap(spacing: 12, children: [
          line('${l.transferInLabel} ${fmt.withSymbol(f.transferIn)}', mc.muted),
          line('${l.transferOutLabel} ${fmt.withSymbol(f.transferOut)}', mc.muted),
        ]),
    ]);
  }
}
