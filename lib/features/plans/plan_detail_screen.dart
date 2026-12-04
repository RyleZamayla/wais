import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';

import '../../core/db/providers.dart';
import '../../core/db/repositories.dart';
import '../../core/db/tables.dart';
import '../../core/theme/app_theme.dart';
import '../../core/utils/money.dart';
import '../../core/utils/plans.dart';
import '../../core/widgets/money_text_field.dart';
import '../../l10n/app_localizations.dart';
import '../events/event_widgets.dart' show todayOf;
import '../transactions/transaction_pickers.dart' show showAccountSheet;
import 'circle_plan_screen.dart';
import 'coop_plan_screen.dart';
import 'pay_ahead_sheet.dart';
import 'plan_widgets.dart';

/// Remembered for the session so paying the next instalment starts from the same account.
int? lastPayAccountId;
void rememberPayAccount(int id) => lastPayAccountId = id;

/// One loan plan: what is owed, what is next, the schedule, and the buttons to pay.
class PlanDetailScreen extends ConsumerWidget {
  const PlanDetailScreen({super.key, required this.planId});
  final int planId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = AppLocalizations.of(context)!;
    final mc = context.mc;
    final fmt = ref.watchMoney();
    final locale = Localizations.localeOf(context).toString();
    final plansAsync = ref.watch(plansProvider);
    final plan = (plansAsync.value ?? const <PlanInfo>[]).where((p) => p.id == planId).firstOrNull;
    if (plan == null) {
      return Scaffold(appBar: AppBar(), body: plansAsync.hasValue ? const SizedBox() : const Center(child: CircularProgressIndicator()));
    }
    if (plan.isCircle) return CirclePlanScreen(plan: plan);
    if (plan.isCoop) return CoopPlanScreen(plan: plan);
    ref.watch(groupsProvider); // the account sheet reads the groups when it opens
    final entries = (ref.watch(planEntriesProvider).value ?? const <PlanEntryInfo>[]).where((e) => e.planId == planId).toList();
    final accounts = ref.watch(accountsProvider).value ?? const <AccountInfo>[];
    final today = todayOf(ref);
    final summary = summarisePlan(plan: plan, entries: entries, accounts: accounts, today: today);
    final borrowed = plan.kind == PlanKind.loanBorrowed;
    final account = accounts.where((a) => a.id == plan.accountId).firstOrNull;
    final color = summary.done ? mc.income : Color(plan.colorValue);
    String d(DateTime x) => DateFormat.yMMMd(locale).format(x);

    return Scaffold(
      appBar: AppBar(
        title: Text(plan.name),
        actions: [
          if (plan.accountId != null)
            IconButton(key: const Key('plan-transactions'), tooltip: l.planViewTransactions, icon: const Icon(Icons.receipt_long_outlined), onPressed: () => context.push('/accounts/${plan.accountId}')),
          IconButton(tooltip: l.edit, icon: const Icon(Icons.edit_outlined), onPressed: () => context.push('/plans/$planId/edit')),
          IconButton(tooltip: l.planDelete, icon: const Icon(Icons.delete_outline), onPressed: () => _delete(context, ref, plan)),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 16, 16, 32),
        children: [
          Center(
            child: SizedBox(
              width: 168, height: 168,
              child: Stack(alignment: Alignment.center, children: [
                SizedBox.expand(child: CircularProgressIndicator(value: summary.fraction, strokeWidth: 12, color: color, backgroundColor: mc.divider)),
                Column(mainAxisSize: MainAxisSize.min, children: [
                  PlanAvatar(iconIndex: plan.iconIndex, colorValue: plan.colorValue, radius: 18),
                  const SizedBox(height: 6),
                  Text('${(summary.fraction * 100).floor()}%', style: Theme.of(context).textTheme.headlineSmall),
                ]),
              ]),
            ),
          ),
          const SizedBox(height: 16),
          Center(child: Text(borrowed ? l.planOwed : l.planOwedToYou, style: TextStyle(color: mc.muted))),
          Center(child: Text(fmt.withSymbol(summary.outstanding), key: const Key('plan-outstanding'), style: Theme.of(context).textTheme.headlineMedium)),
          const SizedBox(height: 8),
          for (final f in [
            l.planPaidOf(summary.paidCount, summary.totalCount),
            if (summary.next != null) l.planNextDue(d(summary.next!.dueDate), fmt.withSymbol(summary.next!.amount)) else l.planAllPaid,
            if (summary.totalInterest > 0) l.planTotalInterest(fmt.withSymbol(summary.totalInterest)),
            if (plan.counterparty != null) plan.counterparty!,
            if (account != null) l.planAccountIs(account.name),
          ])
            Center(child: Padding(padding: const EdgeInsets.only(top: 2), child: Text(f, style: TextStyle(color: mc.muted)))),
          if (plan.note != null) Padding(padding: const EdgeInsets.only(top: 8), child: Center(child: Text(plan.note!, style: TextStyle(color: mc.muted), textAlign: TextAlign.center))),
          const SizedBox(height: 20),
          if (!summary.done)
            Wrap(alignment: WrapAlignment.center, spacing: 8, runSpacing: 8, children: [
              OutlinedButton.icon(
                key: const Key('plan-ahead'),
                onPressed: () => _ahead(context, ref, plan, entries),
                icon: const Icon(Icons.fast_forward_outlined),
                label: Text(l.planAhead),
              ),
              OutlinedButton.icon(
                key: const Key('plan-extra'),
                onPressed: () => _extra(context, ref, plan, entries),
                icon: const Icon(Icons.add),
                label: Text(l.planExtra),
              ),
            ]),
          const SizedBox(height: 24),
          Text(l.planSchedule, style: Theme.of(context).textTheme.titleMedium),
          const SizedBox(height: 4),
          for (final e in entries.where((e) => e.kind != PlanEntryKind.rebate))
            _EntryRow(
              entry: e, plan: plan, today: today, fmt: fmt, locale: locale, borrowed: borrowed,
              rebate: e.transactionId == null ? 0 : entries.where((r) => r.kind == PlanEntryKind.rebate && r.transactionId == e.transactionId).fold<int>(0, (s, r) => s + r.amount),
              onPay: () => _pay(context, ref, plan, e),
              onUndo: () => _undo(context, ref, e),
            ),
        ],
      ),
    );
  }

  Future<void> _pay(BuildContext context, WidgetRef ref, PlanInfo plan, PlanEntryInfo e) async {
    final result = await askPayment(context, ref, plan, e.dueDate.isAfter(todayOf(ref)) ? todayOf(ref) : e.dueDate, title: AppLocalizations.of(context)!.planPayTitle(e.seq));
    if (result == null) return;
    await ref.read(planRepoProvider).payEntry(e.id, accountId: result.accountId, date: result.date);
  }

  Future<void> _ahead(BuildContext context, WidgetRef ref, PlanInfo plan, List<PlanEntryInfo> entries) async {
    final unpaid = entries.where((e) => !e.paid && e.kind == PlanEntryKind.instalment).toList()..sort((a, b) => a.seq.compareTo(b.seq));
    if (unpaid.isEmpty) return;
    final r = await askPayAhead(context, ref, plan, unpaid);
    if (r == null) return;
    await ref.read(planRepoProvider).payAhead(plan.id, count: r.count, rebate: r.rebate, accountId: r.accountId, date: r.date);
  }

  Future<void> _extra(BuildContext context, WidgetRef ref, PlanInfo plan, List<PlanEntryInfo> entries) async {
    final owed = entries.where((e) => !e.paid && e.kind == PlanEntryKind.instalment).fold<int>(0, (s, e) => s + e.principalPart);
    final result = await askPayment(context, ref, plan, todayOf(ref), title: AppLocalizations.of(context)!.planExtra, maxAmount: owed);
    if (result == null || result.amount == null) return;
    await ref.read(planRepoProvider).payExtra(plan.id, amount: result.amount!, accountId: result.accountId, date: result.date);
  }

  Future<void> _undo(BuildContext context, WidgetRef ref, PlanEntryInfo e) async {
    final l = AppLocalizations.of(context)!;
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
  }

  Future<void> _delete(BuildContext context, WidgetRef ref, PlanInfo plan) async {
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

class _EntryRow extends StatelessWidget {
  const _EntryRow({
    required this.entry, required this.plan, required this.today, required this.fmt,
    required this.locale, required this.borrowed, required this.onPay, required this.onUndo, this.rebate = 0,
  });
  final PlanEntryInfo entry;
  final PlanInfo plan;
  final DateTime today;
  final MoneyFormatter fmt;
  final String locale;
  final bool borrowed;
  final int rebate;
  final VoidCallback onPay, onUndo;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context)!;
    final mc = context.mc;
    final e = entry;
    final overdue = !e.paid && e.dueDate.isBefore(today);
    final isExtra = e.kind == PlanEntryKind.extra;
    final title = isExtra ? l.planExtraEntry : DateFormat.yMMMd(locale).format(e.dueDate);
    final sub = e.paid
        ? rebate > 0
            ? l.planPaidOnRebate(DateFormat.yMMMd(locale).format(e.paidDate ?? e.dueDate), fmt.withSymbol(rebate))
            : l.planPaidOn(DateFormat.yMMMd(locale).format(e.paidDate ?? e.dueDate))
        : e.interestPart > 0
            ? l.planSplit(fmt.withSymbol(e.principalPart), fmt.withSymbol(e.interestPart))
            : null;
    return ListTile(
      key: Key('plan-entry-${e.seq}'),
      contentPadding: EdgeInsets.zero,
      leading: e.paid
          ? Icon(Icons.check_circle, color: mc.income)
          : CircleAvatar(radius: 14, backgroundColor: mc.surfaceHigh, child: Text('${e.seq}', style: TextStyle(fontSize: 12, color: mc.muted))),
      title: Text(title, style: TextStyle(color: e.paid ? mc.muted : null)),
      subtitle: sub == null && !overdue
          ? null
          : Text([if (overdue) l.planOverdue, ?sub].join(' · '), style: TextStyle(color: overdue ? mc.expense : mc.muted)),
      trailing: e.paid
          ? Row(mainAxisSize: MainAxisSize.min, children: [
              Text(fmt.withSymbol(e.amount - rebate), style: TextStyle(color: mc.muted)),
              IconButton(key: Key('plan-undo-${e.seq}'), tooltip: l.planUndo, icon: const Icon(Icons.undo), onPressed: onUndo),
            ])
          : Row(mainAxisSize: MainAxisSize.min, children: [
              Text(fmt.withSymbol(e.amount), style: const TextStyle(fontWeight: FontWeight.w600)),
              const SizedBox(width: 8),
              FilledButton.tonal(key: Key('plan-pay-${e.seq}'), onPressed: onPay, child: Text(borrowed ? l.planPay : l.planReceive)),
            ]),
    );
  }
}

typedef PlanPayment = ({int accountId, DateTime date, int? amount});

/// Asks which account the money moves through and on what date (and, for [maxAmount], how much).
Future<PlanPayment?> askPayment(BuildContext context, WidgetRef ref, PlanInfo plan, DateTime date,
    {required String title, int? maxAmount, bool? outflow, String? label}) {
  return showModalBottomSheet<PlanPayment>(
    context: context,
    isScrollControlled: true,
    showDragHandle: true,
    builder: (ctx) => _PaymentSheet(plan: plan, initialDate: date, title: title, maxAmount: maxAmount, outflow: outflow ?? plan.kind == PlanKind.loanBorrowed, label: label),
  );
}

class _PaymentSheet extends ConsumerStatefulWidget {
  const _PaymentSheet({required this.plan, required this.initialDate, required this.title, required this.outflow, this.maxAmount, this.label});
  final PlanInfo plan;
  final DateTime initialDate;
  final String title;
  final int? maxAmount;

  /// True when the money leaves your account (you pay), false when it comes in.
  final bool outflow;
  final String? label;

  @override
  ConsumerState<_PaymentSheet> createState() => _PaymentSheetState();
}

class _PaymentSheetState extends ConsumerState<_PaymentSheet> {
  final _formKey = GlobalKey<FormState>();
  final _amount = TextEditingController();
  late DateTime _date = widget.initialDate;
  int? _accountId;
  String? _accountName;
  bool _missing = false;

  @override
  void initState() {
    super.initState();
    final last = lastPayAccountId;
    final a = (ref.read(accountsProvider).value ?? const <AccountInfo>[]).where((a) => a.id == last && a.id != widget.plan.accountId).firstOrNull;
    if (a != null) {
      _accountId = a.id;
      _accountName = a.name;
    }
  }

  @override
  void dispose() {
    _amount.dispose();
    super.dispose();
  }

  void _submit() {
    final ok = _formKey.currentState!.validate();
    if (_accountId == null) setState(() => _missing = true);
    if (!ok || _accountId == null) return;
    lastPayAccountId = _accountId;
    Navigator.pop<PlanPayment>(context, (accountId: _accountId!, date: _date, amount: widget.maxAmount == null ? null : parseMinor(_amount.text)));
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context)!;
    final locale = Localizations.localeOf(context).toString();
    final symbol = ref.watchCurrency().symbol;
    final today = todayOf(ref);
    return Padding(
      padding: EdgeInsets.fromLTRB(16, 0, 16, 16 + MediaQuery.of(context).viewInsets.bottom),
      child: Form(
        key: _formKey,
        child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text(widget.title, style: Theme.of(context).textTheme.titleMedium),
          const SizedBox(height: 12),
          if (widget.maxAmount != null) ...[
            MoneyTextField(
              key: const Key('extra-amount'),
              controller: _amount,
              autofocus: true,
              decoration: InputDecoration(labelText: l.amount, prefixText: '$symbol ', helperText: l.planExtraHelp, helperMaxLines: 2),
              validator: (v) {
                final m = parseMinor(v ?? '');
                if (m == null || m <= 0) return l.loanAmountRequired;
                if (m > widget.maxAmount!) return l.planExtraTooMuch;
                return null;
              },
            ),
            const SizedBox(height: 12),
          ],
          PickerTile(
            key: const Key('pay-account'),
            icon: Icons.account_balance_wallet_outlined,
            label: widget.label ?? (widget.outflow ? l.planPayFrom : l.planReceiveInto),
            value: _accountName ?? l.loanChooseAccount,
            errorText: _missing && _accountId == null ? l.loanAccountRequired : null,
            onTap: () async {
              final a = await showAccountSheet(context, ref, selectedId: _accountId, excludeId: widget.plan.accountId);
              if (a != null) setState(() { _accountId = a.id; _accountName = a.name; _missing = false; });
            },
          ),
          const SizedBox(height: 12),
          PickerTile(
            icon: Icons.event_outlined,
            label: l.loanReleaseDate,
            value: DateFormat.yMMMEd(locale).format(_date),
            onTap: () async {
              final d = await showDatePicker(context: context, initialDate: _date, firstDate: DateTime(today.year - 30), lastDate: DateTime(today.year + 40));
              if (d != null) setState(() => _date = DateTime(d.year, d.month, d.day));
            },
          ),
          const SizedBox(height: 16),
          SizedBox(width: double.infinity, child: FilledButton(key: const Key('pay-confirm'), onPressed: _submit, child: Padding(padding: const EdgeInsets.all(12), child: Text(l.save)))),
        ]),
      ),
    );
  }
}
