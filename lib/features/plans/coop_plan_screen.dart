import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';

import '../../core/db/providers.dart';
import '../../core/db/repositories.dart';
import '../../core/db/tables.dart';
import '../../core/theme/app_theme.dart';
import '../../core/utils/coop.dart';
import '../../core/utils/money.dart';
import '../../core/widgets/money_text_field.dart';
import '../../l10n/app_localizations.dart';
import '../events/event_widgets.dart' show todayOf;
import '../transactions/transaction_pickers.dart' show showAccountSheet;
import 'plan_detail_screen.dart' show askPayment;
import 'plan_widgets.dart';

enum _MoneyMode { deposit, withdraw, dividend }

typedef _CoopMove = ({int amount, int bucket, int? accountId, DateTime date});

/// One coop membership: what it holds (share capital and savings), the regular contributions, and
/// the buttons to deposit, withdraw or record a dividend.
class CoopPlanScreen extends ConsumerWidget {
  const CoopPlanScreen({super.key, required this.plan});
  final PlanInfo plan;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = AppLocalizations.of(context)!;
    final mc = context.mc;
    final fmt = ref.watchMoney();
    final locale = Localizations.localeOf(context).toString();
    ref.watch(groupsProvider); // the account sheet reads the groups when it opens
    final entries = (ref.watch(planEntriesProvider).value ?? const <PlanEntryInfo>[]).where((e) => e.planId == plan.id).toList();
    final today = todayOf(ref);
    final bal = coopBalances(entries);
    final upcoming = entries.where((e) => e.kind == PlanEntryKind.contribution && !e.paid).toList()
      ..sort((a, b) => a.dueDate.compareTo(b.dueDate));
    final history = entries.where((e) => e.paid).toList()
      ..sort((a, b) {
        final c = (b.paidDate ?? b.dueDate).compareTo(a.paidDate ?? a.dueDate);
        return c != 0 ? c : b.seq.compareTo(a.seq);
      });
    final color = Color(plan.colorValue);

    String bucketName(int b) => b == PlanBucket.savings ? l.bucketSavings : (b == PlanBucket.paidOut ? l.bucketPaidOut : l.bucketShare);

    return Scaffold(
      appBar: AppBar(
        title: Text(plan.name),
        actions: [
          IconButton(tooltip: l.edit, icon: const Icon(Icons.edit_outlined), onPressed: () => context.push('/plans/${plan.id}/edit')),
          IconButton(tooltip: l.planDelete, icon: const Icon(Icons.delete_outline), onPressed: () => _delete(context, ref)),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 16, 16, 32),
        children: [
          Center(child: PlanAvatar(iconIndex: plan.iconIndex, colorValue: plan.colorValue, radius: 28)),
          const SizedBox(height: 12),
          Center(child: Text(l.coopTotal, style: TextStyle(color: mc.muted))),
          Center(child: Text(fmt.withSymbol(bal.total), key: const Key('coop-total'), style: Theme.of(context).textTheme.headlineMedium?.copyWith(color: color))),
          const SizedBox(height: 4),
          for (final f in [
            l.coopSplit(fmt.withSymbol(bal.shareCapital), fmt.withSymbol(bal.savings)),
            if (bal.dividendsTotal > 0) l.coopDividendsTotal(fmt.withSymbol(bal.dividendsTotal)),
            ?plan.counterparty,
          ])
            Center(child: Padding(padding: const EdgeInsets.only(top: 2), child: Text(f, style: TextStyle(color: mc.muted), textAlign: TextAlign.center))),
          if (plan.note != null) Padding(padding: const EdgeInsets.only(top: 8), child: Center(child: Text(plan.note!, style: TextStyle(color: mc.muted), textAlign: TextAlign.center))),
          const SizedBox(height: 20),
          Row(children: [
            Expanded(child: FilledButton.icon(key: const Key('coop-deposit'), onPressed: () => _move(context, ref, _MoneyMode.deposit, bal), icon: const Icon(Icons.add), label: Text(l.coopDeposit))),
            const SizedBox(width: 8),
            Expanded(child: OutlinedButton.icon(key: const Key('coop-withdraw'), onPressed: bal.total > 0 ? () => _move(context, ref, _MoneyMode.withdraw, bal) : null, icon: const Icon(Icons.remove), label: Text(l.coopWithdraw))),
          ]),
          const SizedBox(height: 8),
          OutlinedButton.icon(key: const Key('coop-dividend'), onPressed: () => _move(context, ref, _MoneyMode.dividend, bal), icon: const Icon(Icons.card_giftcard), label: Text(l.coopDividend)),
          if (upcoming.isNotEmpty) ...[
            const SizedBox(height: 24),
            Text(l.coopUpcoming, style: Theme.of(context).textTheme.titleMedium),
            const SizedBox(height: 4),
            for (final e in upcoming)
              ListTile(
                key: Key('coop-due-${e.id}'),
                contentPadding: EdgeInsets.zero,
                leading: Icon(e.dueDate.isBefore(today) ? Icons.error_outline : Icons.event_outlined, color: e.dueDate.isBefore(today) ? mc.expense : mc.muted),
                title: Text(DateFormat.yMMMd(locale).format(e.dueDate)),
                subtitle: Text(
                  [if (e.dueDate.isBefore(today)) l.planOverdue, bucketName(e.bucket)].join(' · '),
                  style: TextStyle(color: e.dueDate.isBefore(today) ? mc.expense : mc.muted),
                ),
                trailing: Row(mainAxisSize: MainAxisSize.min, children: [
                  Text(fmt.withSymbol(e.amount), style: const TextStyle(fontWeight: FontWeight.w600)),
                  const SizedBox(width: 8),
                  FilledButton.tonal(
                    key: Key('coop-pay-${e.id}'),
                    onPressed: () async {
                      final r = await askPayment(context, ref, plan, e.dueDate.isAfter(today) ? today : e.dueDate, title: l.coopContribution, outflow: true);
                      if (r != null) await ref.read(planRepoProvider).payEntry(e.id, accountId: r.accountId, date: r.date);
                    },
                    child: Text(l.planPay),
                  ),
                  PopupMenuButton<String>(
                    key: Key('coop-menu-${e.id}'),
                    onSelected: (_) => ref.read(planRepoProvider).skipEntry(e.id),
                    itemBuilder: (_) => [PopupMenuItem(value: 'skip', child: Text(l.coopSkip))],
                  ),
                ]),
              ),
          ],
          const SizedBox(height: 24),
          Text(l.coopHistory, style: Theme.of(context).textTheme.titleMedium),
          const SizedBox(height: 4),
          if (history.isEmpty) Padding(padding: const EdgeInsets.symmetric(vertical: 16), child: Text(l.coopHistoryEmpty, style: TextStyle(color: mc.muted))),
          for (final e in history) _historyRow(context, ref, e, fmt, locale, bucketName),
        ],
      ),
    );
  }

  Widget _historyRow(BuildContext context, WidgetRef ref, PlanEntryInfo e, MoneyFormatter fmt, String locale, String Function(int) bucketName) {
    final l = AppLocalizations.of(context)!;
    final mc = context.mc;
    final title = switch (e.kind) {
      PlanEntryKind.contribution => l.coopContribution,
      PlanEntryKind.withdrawal => l.coopWithdrawalEntry,
      PlanEntryKind.dividend => e.bucket == PlanBucket.paidOut ? l.coopDividendPaidOutEntry : l.coopDividendEntry,
      _ => e.transactionId == null ? l.coopOpeningEntry : l.coopDepositEntry,
    };
    final out = e.kind == PlanEntryKind.withdrawal;
    final kept = !(e.kind == PlanEntryKind.dividend && e.bucket == PlanBucket.paidOut);
    return ListTile(
      key: Key('coop-history-${e.id}'),
      contentPadding: EdgeInsets.zero,
      dense: true,
      title: Text(title),
      subtitle: Text(
        [DateFormat.yMMMd(locale).format(e.paidDate ?? e.dueDate), if (kept) bucketName(e.bucket)].join(' · '),
        style: TextStyle(color: mc.muted),
      ),
      trailing: Row(mainAxisSize: MainAxisSize.min, children: [
        Text('${out ? '-' : '+'}${fmt.withSymbol(e.amount)}', style: TextStyle(color: out ? mc.expense : mc.income)),
        if (e.transactionId != null)
          IconButton(
            key: Key('coop-undo-${e.id}'),
            tooltip: l.planUndo,
            icon: const Icon(Icons.undo),
            onPressed: () async {
              final ok = await showDialog<bool>(
                context: context,
                builder: (c) => AlertDialog(
                  title: Text(l.planUndo),
                  content: Text(l.planUndoBody),
                  actions: [
                    TextButton(onPressed: () => Navigator.pop(c, false), child: Text(l.cancel)),
                    TextButton(onPressed: () => Navigator.pop(c, true), child: Text(l.planUndo, style: TextStyle(color: c.mc.expense))),
                  ],
                ),
              );
              if (ok == true) await ref.read(planRepoProvider).undoEntry(e.id);
            },
          ),
      ]),
    );
  }

  Future<void> _move(BuildContext context, WidgetRef ref, _MoneyMode mode, CoopBalances bal) async {
    final r = await showModalBottomSheet<_CoopMove>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      builder: (_) => _MoneySheet(mode: mode, balances: bal),
    );
    if (r == null) return;
    final repo = ref.read(planRepoProvider);
    switch (mode) {
      case _MoneyMode.deposit:
        await repo.coopDeposit(plan.id, amount: r.amount, bucket: r.bucket, accountId: r.accountId!, date: r.date);
      case _MoneyMode.withdraw:
        await repo.coopWithdraw(plan.id, amount: r.amount, bucket: r.bucket, accountId: r.accountId!, date: r.date);
      case _MoneyMode.dividend:
        await repo.coopDividend(plan.id, amount: r.amount, bucket: r.bucket, accountId: r.accountId, date: r.date);
    }
  }

  Future<void> _delete(BuildContext context, WidgetRef ref) async {
    final l = AppLocalizations.of(context)!;
    final ok = await showDialog<bool>(
      context: context,
      builder: (c) => AlertDialog(
        title: Text(l.planDelete),
        content: Text(l.planDeleteBody(plan.name)),
        actions: [
          TextButton(onPressed: () => Navigator.pop(c, false), child: Text(l.cancel)),
          TextButton(onPressed: () => Navigator.pop(c, true), child: Text(l.delete, style: TextStyle(color: c.mc.expense))),
        ],
      ),
    );
    if (ok != true) return;
    await ref.read(planRepoProvider).delete(plan.id);
    if (context.mounted) context.pop();
  }
}

/// Amount, which bucket, which account and what date, for a deposit, a withdrawal or a dividend.
class _MoneySheet extends ConsumerStatefulWidget {
  const _MoneySheet({required this.mode, required this.balances});
  final _MoneyMode mode;
  final CoopBalances balances;

  @override
  ConsumerState<_MoneySheet> createState() => _MoneySheetState();
}

class _MoneySheetState extends ConsumerState<_MoneySheet> {
  final _formKey = GlobalKey<FormState>();
  final _amount = TextEditingController();
  int _bucket = PlanBucket.shareCapital;
  int? _accountId;
  String? _accountName;
  bool _missing = false;
  DateTime? _date;

  @override
  void initState() {
    super.initState();
    // A withdrawal starts on the bucket that has something in it.
    if (widget.mode == _MoneyMode.withdraw && widget.balances.shareCapital == 0 && widget.balances.savings > 0) _bucket = PlanBucket.savings;
  }

  @override
  void dispose() {
    _amount.dispose();
    super.dispose();
  }

  bool get _needsAccount => widget.mode != _MoneyMode.dividend || _bucket == PlanBucket.paidOut;

  void _submit() {
    final ok = _formKey.currentState!.validate();
    if (_needsAccount && _accountId == null) setState(() => _missing = true);
    if (!ok || (_needsAccount && _accountId == null)) return;
    Navigator.pop<_CoopMove>(context, (amount: parseMinor(_amount.text)!, bucket: _bucket, accountId: _needsAccount ? _accountId : null, date: _date ?? todayOf(ref)));
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context)!;
    final fmt = ref.watchMoney();
    final symbol = ref.watchCurrency().symbol;
    final locale = Localizations.localeOf(context).toString();
    final today = todayOf(ref);
    final date = _date ?? today;
    final title = switch (widget.mode) { _MoneyMode.deposit => l.coopDeposit, _MoneyMode.withdraw => l.coopWithdraw, _MoneyMode.dividend => l.coopDividend };
    final accountLabel = switch (widget.mode) { _MoneyMode.deposit => l.coopDepositFrom, _MoneyMode.withdraw => l.coopWithdrawInto, _MoneyMode.dividend => l.coopDividendInto };

    return Padding(
      padding: EdgeInsets.fromLTRB(16, 0, 16, 16 + MediaQuery.of(context).viewInsets.bottom),
      child: SingleChildScrollView(
        child: Form(
          key: _formKey,
          child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(title, style: Theme.of(context).textTheme.titleMedium),
            const SizedBox(height: 12),
            MoneyTextField(
              key: const Key('coop-amount'),
              controller: _amount,
              autofocus: true,
              decoration: InputDecoration(labelText: l.amount, prefixText: '$symbol '),
              validator: (v) {
                final m = parseMinor(v ?? '');
                if (m == null || m <= 0) return l.loanAmountRequired;
                if (widget.mode == _MoneyMode.withdraw) {
                  final held = widget.balances.of(_bucket);
                  if (m > held) return l.coopTooMuch(_bucket == PlanBucket.savings ? l.bucketSavings : l.bucketShare, fmt.withSymbol(held));
                }
                return null;
              },
            ),
            const SizedBox(height: 12),
            Text(l.coopWhich, style: TextStyle(color: context.mc.muted, fontSize: 12)),
            const SizedBox(height: 6),
            SegmentedButton<int>(
              segments: [
                ButtonSegment(value: PlanBucket.shareCapital, label: Text(l.bucketShare)),
                ButtonSegment(value: PlanBucket.savings, label: Text(l.bucketSavings)),
                if (widget.mode == _MoneyMode.dividend) ButtonSegment(value: PlanBucket.paidOut, label: Text(l.bucketPaidOut)),
              ],
              selected: {_bucket},
              onSelectionChanged: (s) => setState(() => _bucket = s.first),
            ),
            if (_needsAccount) ...[
              const SizedBox(height: 12),
              PickerTile(
                key: const Key('coop-account'),
                icon: Icons.account_balance_wallet_outlined,
                label: accountLabel,
                value: _accountName ?? l.loanChooseAccount,
                errorText: _missing && _accountId == null ? l.loanAccountRequired : null,
                onTap: () async {
                  final a = await showAccountSheet(context, ref, selectedId: _accountId);
                  if (a != null) setState(() { _accountId = a.id; _accountName = a.name; _missing = false; });
                },
              ),
            ],
            const SizedBox(height: 12),
            PickerTile(
              icon: Icons.event_outlined,
              label: l.loanReleaseDate,
              value: DateFormat.yMMMEd(locale).format(date),
              onTap: () async {
                final d = await showDatePicker(context: context, initialDate: date, firstDate: DateTime(today.year - 30), lastDate: DateTime(today.year + 5));
                if (d != null) setState(() => _date = DateTime(d.year, d.month, d.day));
              },
            ),
            const SizedBox(height: 16),
            SizedBox(width: double.infinity, child: FilledButton(key: const Key('coop-confirm'), onPressed: _submit, child: Padding(padding: const EdgeInsets.all(12), child: Text(l.save)))),
          ]),
        ),
      ),
    );
  }
}
