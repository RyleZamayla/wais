import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';

import '../../core/db/providers.dart';
import '../../core/db/repositories.dart';
import '../../core/theme/app_theme.dart';
import '../../core/utils/money.dart';
import '../../core/utils/period.dart';
import '../../core/widgets/money_text_field.dart';
import '../../l10n/app_localizations.dart';
import '../events/event_widgets.dart' show todayOf;
import '../transactions/transaction_pickers.dart' show showAccountSheet;
import 'goal_widgets.dart';

/// Create a goal, or edit one ([goalId]). A new goal opens its detail screen afterwards.
class GoalFormScreen extends ConsumerStatefulWidget {
  const GoalFormScreen({super.key, this.goalId});
  final int? goalId;

  @override
  ConsumerState<GoalFormScreen> createState() => _GoalFormScreenState();
}

class _GoalFormScreenState extends ConsumerState<GoalFormScreen> {
  final _formKey = GlobalKey<FormState>();
  final _name = TextEditingController();
  final _target = TextEditingController();
  DateTime? _date;
  int? _accountId; // the account the goal follows, if any
  int _icon = 0;
  int _color = AppColors.chart.first.toARGB32();
  bool _loaded = false;
  bool _saving = false;

  bool get _isEdit => widget.goalId != null;

  @override
  void dispose() {
    _name.dispose();
    _target.dispose();
    super.dispose();
  }

  void _load(GoalInfo g) {
    _loaded = true;
    _name.text = g.name;
    _target.text = (g.target / 100).toStringAsFixed(2);
    _date = g.targetDate;
    _accountId = g.accountId;
    _icon = g.iconIndex;
    _color = g.colorValue;
  }

  Future<void> _pickDate() async {
    final today = todayOf(ref);
    final picked = await showDatePicker(
      context: context,
      initialDate: _date != null && !_date!.isBefore(today)
          ? _date!
          : today.add(const Duration(days: 30)),
      firstDate: today,
      lastDate: DateTime(today.year + 30),
    );
    if (picked != null) setState(() => _date = dateOnly(picked));
  }

  Future<void> _save() async {
    if (!_formKey.currentState!.validate() || _saving) return;
    _saving = true;
    try {
      final draft = GoalDraft(
        name: _name.text.trim(),
        target: parseMinor(_target.text)!,
        targetDate: _date,
        accountId: _accountId,
        iconIndex: _icon,
        colorValue: _color,
      );
      final repo = ref.read(goalRepoProvider);
      if (_isEdit) {
        await repo.update(widget.goalId!, draft);
        if (mounted) context.pop();
      } else {
        final id = await repo.add(draft);
        if (mounted) context.pushReplacement('/goals/$id');
      }
    } finally {
      _saving = false;
    }
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context)!;
    final mc = Theme.of(context).extension<MoneyColors>()!;
    final locale = Localizations.localeOf(context).toString();
    final symbol = ref.watchCurrency().symbol;
    ref.watch(groupsProvider); // keeps the groups loaded: the account sheet reads them when it opens
    final linked = (ref.watch(accountsProvider).value ?? const <AccountInfo>[]).where((a) => a.id == _accountId).firstOrNull;
    if (_isEdit && !_loaded) {
      final g = (ref.watch(goalsProvider).value ?? const <GoalInfo>[])
          .where((g) => g.id == widget.goalId)
          .firstOrNull;
      if (g == null) {
        return Scaffold(
          appBar: AppBar(title: Text(l.editGoal)),
          body: const Center(child: CircularProgressIndicator()),
        );
      }
      _load(g);
    }

    return Scaffold(
      appBar: AppBar(title: Text(_isEdit ? l.editGoal : l.newGoal)),
      body: Form(
        key: _formKey,
        child: ListView(
          keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 32),
          children: [
            TextFormField(
              controller: _name,
              autofocus: !_isEdit,
              textCapitalization: TextCapitalization.sentences,
              decoration: InputDecoration(
                labelText: l.goalName,
                prefixIcon: const Icon(Icons.flag_outlined),
              ),
              validator: (v) =>
                  (v == null || v.trim().isEmpty) ? l.goalNameRequired : null,
            ),
            const SizedBox(height: 12),
            MoneyTextField(
              controller: _target,
              decoration: InputDecoration(
                labelText: l.goalTarget,
                prefixText: '$symbol ',
                prefixIcon: const Icon(Icons.savings_outlined),
              ),
              validator: (v) {
                final minor = parseMinor(v ?? '');
                return (minor == null || minor <= 0)
                    ? l.goalTargetRequired
                    : null;
              },
            ),
            const SizedBox(height: 12),
            Material(
              color: Theme.of(context).colorScheme.surfaceContainer,
              borderRadius: BorderRadius.circular(14),
              child: InkWell(
                borderRadius: BorderRadius.circular(14),
                onTap: _pickDate,
                child: Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 14,
                    vertical: 12,
                  ),
                  child: Row(
                    children: [
                      Icon(Icons.event_outlined, color: mc.muted),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              l.goalTargetDate,
                              style: TextStyle(color: mc.muted, fontSize: 12),
                            ),
                            const SizedBox(height: 2),
                            Text(
                              _date == null
                                  ? l.goalNoDate
                                  : DateFormat.yMMMEd(locale).format(_date!),
                              style: const TextStyle(fontSize: 16),
                            ),
                          ],
                        ),
                      ),
                      if (_date != null)
                        IconButton(
                          tooltip: l.goalRemoveDate,
                          icon: const Icon(Icons.close),
                          onPressed: () => setState(() => _date = null),
                        )
                      else
                        Icon(Icons.chevron_right, color: mc.muted),
                    ],
                  ),
                ),
              ),
            ),
            const SizedBox(height: 12),
            Material(
              color: Theme.of(context).colorScheme.surfaceContainer,
              borderRadius: BorderRadius.circular(14),
              child: InkWell(
                key: const Key('goalAccountTile'),
                borderRadius: BorderRadius.circular(14),
                onTap: () async {
                  final a = await showAccountSheet(context, ref, selectedId: _accountId);
                  if (a != null) setState(() => _accountId = a.id);
                },
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                  child: Row(
                    children: [
                      Icon(Icons.account_balance_wallet_outlined, color: mc.muted),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(l.goalLinkedAccount, style: TextStyle(color: mc.muted, fontSize: 12)),
                            const SizedBox(height: 2),
                            Text(linked?.name ?? l.goalNoAccount, style: const TextStyle(fontSize: 16)),
                            if (linked != null)
                              Padding(
                                padding: const EdgeInsets.only(top: 4),
                                child: Text(l.goalLinkHelp, style: TextStyle(color: mc.muted, fontSize: 12)),
                              ),
                          ],
                        ),
                      ),
                      if (linked != null)
                        IconButton(
                          tooltip: l.goalRemoveAccount,
                          icon: const Icon(Icons.close),
                          onPressed: () => setState(() => _accountId = null),
                        )
                      else
                        Icon(Icons.chevron_right, color: mc.muted),
                    ],
                  ),
                ),
              ),
            ),
            const SizedBox(height: 20),
            Wrap(
              spacing: 10,
              runSpacing: 10,
              children: [
                for (var i = 0; i < kGoalIcons.length; i++)
                  InkResponse(
                    onTap: () => setState(() => _icon = i),
                    child: Container(
                      width: 44,
                      height: 44,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        color: i == _icon
                            ? Color(_color).withValues(alpha: 0.25)
                            : context.mc.surfaceHigh,
                        border: i == _icon
                            ? Border.all(color: Color(_color), width: 2)
                            : null,
                      ),
                      child: Icon(
                        kGoalIcons[i],
                        color: i == _icon ? Color(_color) : mc.muted,
                      ),
                    ),
                  ),
              ],
            ),
            const SizedBox(height: 16),
            Wrap(
              spacing: 10,
              runSpacing: 10,
              children: [
                for (final c in AppColors.chart)
                  InkResponse(
                    onTap: () => setState(() => _color = c.toARGB32()),
                    child: Container(
                      width: 34,
                      height: 34,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        color: c,
                        border: c.toARGB32() == _color
                            ? Border.all(
                                color: Theme.of(
                                  context,
                                ).colorScheme.onSurface,
                                width: 2.5,
                              )
                            : null,
                      ),
                    ),
                  ),
              ],
            ),
            const SizedBox(height: 24),
            FilledButton(
              onPressed: _save,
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
