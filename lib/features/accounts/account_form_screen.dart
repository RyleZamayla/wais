import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/db/providers.dart';
import '../../core/db/repositories.dart';
import '../../core/db/tables.dart';
import '../../core/theme/app_theme.dart';
import '../../core/utils/money.dart';
import '../../core/widgets/money_text_field.dart';
import '../../l10n/app_localizations.dart';
import '../../core/utils/plan_accounts.dart';
import '../plans/plans_screen.dart' show chooseNewPlan;
import 'group_dialog.dart';

/// Add (accountId == null) or edit an account. Card groups get billing-cycle fields.
class AccountFormScreen extends ConsumerStatefulWidget {
  const AccountFormScreen({super.key, this.accountId});
  final int? accountId;

  @override
  ConsumerState<AccountFormScreen> createState() => _AccountFormScreenState();
}

class _AccountFormScreenState extends ConsumerState<AccountFormScreen> {
  final _formKey = GlobalKey<FormState>();
  final _name = TextEditingController();
  final _amount = TextEditingController();
  final _desc = TextEditingController();
  final _limit = TextEditingController();
  int? _groupId;
  int? _statementDay, _dueDay;
  bool _includeInTotals = true;
  bool _loaded = false;

  /// A group created from this form, kept until the groups stream catches up.
  AccountGroupInfo? _createdGroup;

  static const _newGroupValue = -1;

  /// Bumped to force the group field to rebuild (e.g. after cancelling "New group…").
  int _groupFieldVersion = 0;

  @override
  void dispose() {
    for (final c in [_name, _amount, _desc, _limit]) {
      c.dispose();
    }
    super.dispose();
  }

  void _load(AccountInfo a, bool isCard) {
    _loaded = true;
    _groupId = a.groupId;
    _name.text = a.name;
    // Cards store money owed as a negative opening balance but show it as a positive amount.
    final shown = isCard ? -a.openingBalance : a.openingBalance;
    _amount.text = shown == 0 ? '' : MoneyFormatter(AppCurrency.php).plain(shown);
    _desc.text = a.description ?? '';
    _statementDay = a.statementDay;
    _dueDay = a.paymentDueDay;
    _includeInTotals = a.includeInTotals;
    if (a.creditLimit != null) _limit.text = MoneyFormatter(AppCurrency.php).plain(a.creditLimit!);
  }

  Future<void> _save(bool isCard) async {
    if (!_formKey.currentState!.validate()) return;
    final amt = parseMinor(_amount.text) ?? 0;
    final limit = parseMinor(_limit.text);
    final draft = AccountDraft(
      groupId: _groupId!,
      name: _name.text.trim(),
      openingBalance: isCard ? -amt : amt,
      description: _desc.text.trim().isEmpty ? null : _desc.text.trim(),
      includeInTotals: _includeInTotals,
      statementDay: isCard ? _statementDay : null,
      paymentDueDay: isCard ? _dueDay : null,
      creditLimit: isCard ? limit : null,
    );
    final repo = ref.read(accountRepoProvider);
    int? addedId; // handed back so a picker that opened this form can select the new account
    if (widget.accountId == null) {
      addedId = await repo.addAccount(draft);
    } else {
      await repo.updateAccount(widget.accountId!, draft);
    }
    if (mounted) context.pop(addedId);
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context)!;
    final streamed = ref.watch(groupsProvider).value ?? const <AccountGroupInfo>[];
    final created = _createdGroup;
    final groups = [...streamed, if (created != null && !streamed.any((g) => g.id == created.id)) created];
    final accounts = ref.watch(accountsProvider).value;
    if (groups.isEmpty || accounts == null) {
      return Scaffold(appBar: AppBar(), body: const Center(child: CircularProgressIndicator()));
    }
    final existing = widget.accountId == null ? null : accounts.where((a) => a.id == widget.accountId).firstOrNull;
    if (!_loaded) {
      if (existing != null) {
        _load(existing, groups.firstWhere((g) => g.id == existing.groupId).kind == AccountKind.card);
      } else {
        _loaded = true;
        _groupId = groups.first.id;
      }
    }
    final isCard = groups.firstWhere((g) => g.id == _groupId, orElse: () => groups.first).kind == AccountKind.card;
    final days = <DropdownMenuItem<int?>>[
      DropdownMenuItem(value: null, child: Text(l.notSet)),
      for (var d = 1; d <= 31; d++) DropdownMenuItem(value: d, child: Text(l.dayOfMonth(d))),
    ];

    return Scaffold(
      appBar: AppBar(
        title: Text(widget.accountId == null ? l.addAccount : l.editAccount),
      ),
      body: Form(
        key: _formKey,
        child: ListView(
          keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
          padding: const EdgeInsets.all(16),
          children: [
            if (widget.accountId == null) ...[
              Container(
                key: const Key('account-plan-hint'),
                padding: const EdgeInsets.fromLTRB(12, 8, 8, 8),
                decoration: BoxDecoration(color: Theme.of(context).colorScheme.surfaceContainer, borderRadius: BorderRadius.circular(12)),
                child: Row(children: [
                  Expanded(child: Text(l.accountPlanHint, style: TextStyle(color: context.mc.muted, fontSize: 12))),
                  TextButton(key: const Key('account-plan-hint-button'), onPressed: () => chooseNewPlan(context), child: Text(l.newPlan)),
                ]),
              ),
              const SizedBox(height: 12),
            ],
            DropdownButtonFormField<int>(
              key: ValueKey(
                '$_groupId/$_groupFieldVersion',
              ), // rebuild after a new group is chosen or the dialog is cancelled
              initialValue: _groupId,
              decoration: InputDecoration(labelText: l.group),
              items: [
                // Loans and the like are set up as plans now: the retired loan group and the plans group are
                // not offered, except for an account already in one.
                for (final g in groups)
                  if (g.id == _groupId || !(isLegacyLoanGroup(g) || g.name.trim().toLowerCase() == kPlansGroupName.toLowerCase()))
                    DropdownMenuItem(value: g.id, child: Text(g.name)),
                DropdownMenuItem(
                  value: _newGroupValue,
                  child: Row(
                    children: [
                      Icon(
                        Icons.add,
                        size: 18,
                        color: Theme.of(context).colorScheme.primary,
                      ),
                      const SizedBox(width: 8),
                      Text(
                        l.newGroup,
                        style: TextStyle(
                          color: Theme.of(context).colorScheme.primary,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
              onChanged: (v) async {
                if (v == _newGroupValue) {
                  final g = await showGroupDialog(context, ref);
                  if (g != null && mounted) {
                    setState(() {
                      _createdGroup = g;
                      _groupId = g.id;
                    });
                  } else if (mounted) {
                    setState(
                      () => _groupFieldVersion++,
                    ); // snap the field back to the current group
                  }
                } else {
                  setState(() => _groupId = v);
                }
              },
            ),
            const SizedBox(height: 12),
            TextFormField(
              controller: _name,
              textCapitalization: TextCapitalization.words,
              decoration: InputDecoration(labelText: l.name),
              validator: (v) =>
                  (v == null || v.trim().isEmpty) ? l.nameRequired : null,
            ),
            const SizedBox(height: 12),
            MoneyTextField(
              controller: _amount,
              allowNegative: true,
              decoration: InputDecoration(
                labelText: isCard ? l.amountOwed : l.openingBalance,
              ),
              validator: (v) =>
                  (v == null || v.trim().isEmpty || parseMinor(v) != null)
                  ? null
                  : l.invalidAmount,
            ),
            const SizedBox(height: 12),
            TextFormField(
              controller: _desc,
              decoration: InputDecoration(labelText: l.description),
            ),
            if (isCard) ...[
              const SizedBox(height: 12),
              DropdownButtonFormField<int?>(
                initialValue: _statementDay,
                decoration: InputDecoration(labelText: l.statementDay),
                items: days,
                onChanged: (v) => setState(() => _statementDay = v),
              ),
              const SizedBox(height: 12),
              DropdownButtonFormField<int?>(
                initialValue: _dueDay,
                decoration: InputDecoration(labelText: l.paymentDueDay),
                items: days,
                onChanged: (v) => setState(() => _dueDay = v),
              ),
              const SizedBox(height: 12),
              MoneyTextField(
                controller: _limit,
                decoration: InputDecoration(labelText: l.creditLimit),
                validator: (v) =>
                    (v == null || v.trim().isEmpty || parseMinor(v) != null)
                    ? null
                    : l.invalidAmount,
              ),
            ],
            SwitchListTile(
              contentPadding: EdgeInsets.zero,
              title: Text(l.includeInTotals),
              value: _includeInTotals,
              onChanged: (v) => setState(() => _includeInTotals = v),
            ),
            const SizedBox(height: 8),
            FilledButton(
              onPressed: () => _save(isCard),
              child: Padding(
                padding: const EdgeInsets.all(12),
                child: Text(l.save),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
