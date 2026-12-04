import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';

import '../../core/db/providers.dart';
import '../../core/db/repositories.dart';
import '../../core/db/tables.dart';
import '../../core/utils/money.dart';
import '../../core/utils/plans.dart';
import '../../core/widgets/money_text_field.dart';
import '../../l10n/app_localizations.dart';
import '../events/event_widgets.dart' show todayOf;
import '../transactions/transaction_pickers.dart' show showAccountSheet;
import 'plan_detail_screen.dart' show lastPayAccountId, rememberPayAccount;
import 'plan_widgets.dart';

typedef AheadPayment = ({int count, int rebate, int accountId, DateTime date});

/// Asks how many of the next instalments to pay now, the rebate the lender gives for it, the account
/// and the date. [unpaid] are the instalments still to pay, earliest first.
Future<AheadPayment?> askPayAhead(BuildContext context, WidgetRef ref, PlanInfo plan, List<PlanEntryInfo> unpaid) {
  return showModalBottomSheet<AheadPayment>(
    context: context,
    isScrollControlled: true,
    showDragHandle: true,
    builder: (ctx) => _PayAheadSheet(plan: plan, unpaid: unpaid),
  );
}

class _PayAheadSheet extends ConsumerStatefulWidget {
  const _PayAheadSheet({required this.plan, required this.unpaid});
  final PlanInfo plan;
  final List<PlanEntryInfo> unpaid;

  @override
  ConsumerState<_PayAheadSheet> createState() => _PayAheadSheetState();
}

class _PayAheadSheetState extends ConsumerState<_PayAheadSheet> {
  final _formKey = GlobalKey<FormState>();
  final _rebate = TextEditingController();
  late DateTime _date = todayOf(ref);
  late int _count = widget.unpaid.length > 1 ? 2 : 1;
  int? _accountId;
  String? _accountName;
  bool _missing = false;

  @override
  void initState() {
    super.initState();
    _rebate.addListener(() => setState(() {}));
    final a = (ref.read(accountsProvider).value ?? const <AccountInfo>[]).where((a) => a.id == lastPayAccountId && a.id != widget.plan.accountId).firstOrNull;
    if (a != null) {
      _accountId = a.id;
      _accountName = a.name;
    }
  }

  @override
  void dispose() {
    _rebate.dispose();
    super.dispose();
  }

  AheadQuote get _quote => quoteAhead(widget.unpaid, _count, _date);

  void _submit() {
    final ok = _formKey.currentState!.validate();
    if (_accountId == null) setState(() => _missing = true);
    if (!ok || _accountId == null) return;
    rememberPayAccount(_accountId!);
    Navigator.pop<AheadPayment>(context, (count: _count, rebate: parseMinor(_rebate.text) ?? 0, accountId: _accountId!, date: _date));
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context)!;
    final locale = Localizations.localeOf(context).toString();
    final fmt = ref.watchMoney();
    final symbol = ref.watchCurrency().symbol;
    final today = todayOf(ref);
    final borrowed = widget.plan.kind == PlanKind.loanBorrowed;
    final total = widget.unpaid.length;
    final q = _quote;
    final rebate = (parseMinor(_rebate.text) ?? 0).clamp(0, q.interest);
    final line = Theme.of(context).textTheme.bodyMedium;
    Widget row(String a, String b, {bool bold = false, Key? key}) => Padding(
          padding: const EdgeInsets.only(top: 4),
          child: Row(children: [
            Expanded(child: Text(a, style: bold ? line?.copyWith(fontWeight: FontWeight.w700) : line)),
            Text(b, key: key, style: bold ? line?.copyWith(fontWeight: FontWeight.w700) : line),
          ]),
        );
    return SingleChildScrollView(
      padding: EdgeInsets.fromLTRB(16, 0, 16, 16 + MediaQuery.of(context).viewInsets.bottom),
      child: Form(
        key: _formKey,
        child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text(l.planAheadTitle, style: Theme.of(context).textTheme.titleMedium),
          const SizedBox(height: 12),
          Text(l.planAheadHow),
          Row(children: [
            IconButton(key: const Key('ahead-less'), onPressed: _count > 1 ? () => setState(() => _count--) : null, icon: const Icon(Icons.remove_circle_outline)),
            Expanded(child: Center(child: Text(l.planAheadCount(_count), key: const Key('ahead-count'), style: Theme.of(context).textTheme.titleSmall))),
            IconButton(key: const Key('ahead-more'), onPressed: _count < total ? () => setState(() => _count++) : null, icon: const Icon(Icons.add_circle_outline)),
          ]),
          if (total > 1)
            Align(
              alignment: Alignment.centerLeft,
              child: ChoiceChip(
                key: const Key('ahead-all'),
                label: Text(l.planAheadAll),
                selected: _count == total,
                onSelected: (_) => setState(() => _count = total),
              ),
            ),
          const SizedBox(height: 12),
          MoneyTextField(
            key: const Key('ahead-rebate'),
            controller: _rebate,
            decoration: InputDecoration(labelText: l.planAheadRebate, prefixText: '$symbol ', helperText: l.planAheadRebateHelp, helperMaxLines: 4),
            validator: (v) {
              final m = parseMinor(v ?? '');
              if ((v ?? '').trim().isNotEmpty && (m == null || m < 0)) return l.loanAmountRequired;
              if (m != null && m > q.interest) return l.planAheadRebateTooMuch;
              return null;
            },
          ),
          if (q.unearned > 0)
            Align(
              alignment: Alignment.centerLeft,
              child: ActionChip(
                key: const Key('ahead-suggest'),
                label: Text(l.planAheadSuggest(fmt.withSymbol(q.unearned))),
                onPressed: () => _rebate.text = (q.unearned / 100).toStringAsFixed(2),
              ),
            ),
          const SizedBox(height: 12),
          PickerTile(
            key: const Key('pay-account'),
            icon: Icons.account_balance_wallet_outlined,
            label: borrowed ? l.planPayFrom : l.planReceiveInto,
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
          const SizedBox(height: 12),
          row(l.planAheadScheduled, fmt.withSymbol(q.scheduled)),
          if (rebate > 0) row(l.planAheadRebate, '-${fmt.withSymbol(rebate)}'),
          row(borrowed ? l.planAheadPay : l.planAheadReceive, fmt.withSymbol(q.scheduled - rebate), bold: true, key: const Key('ahead-total')),
          if (_count == total) Padding(padding: const EdgeInsets.only(top: 6), child: Text(l.planAheadSettles, style: line?.copyWith(fontStyle: FontStyle.italic))),
          const SizedBox(height: 16),
          SizedBox(width: double.infinity, child: FilledButton(key: const Key('ahead-confirm'), onPressed: _submit, child: Padding(padding: const EdgeInsets.all(12), child: Text(l.save)))),
        ]),
      ),
    );
  }
}
