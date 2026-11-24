import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';

import '../../core/db/providers.dart';
import '../../core/db/repositories.dart';
import '../../core/theme/app_theme.dart';
import '../../core/utils/goals.dart';
import '../../core/utils/money.dart';
import '../../core/widgets/money_text_field.dart';
import '../../l10n/app_localizations.dart';
import '../events/event_widgets.dart' show todayOf;
import 'goal_widgets.dart';

/// One goal: how far along it is, a forecast, buttons to add or take out money, and the history.
class GoalDetailScreen extends ConsumerWidget {
  const GoalDetailScreen({super.key, required this.goalId});
  final int goalId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = AppLocalizations.of(context)!;
    final mc = Theme.of(context).extension<MoneyColors>()!;
    final fmt = ref.watchMoney();
    final locale = Localizations.localeOf(context).toString();
    final goalsAsync = ref.watch(goalsProvider);
    final contributions =
        ref.watch(goalContributionsProvider).value ??
        const <GoalContributionInfo>[];
    final goal = (goalsAsync.value ?? const <GoalInfo>[])
        .where((g) => g.id == goalId)
        .firstOrNull;
    if (goal == null) {
      return Scaffold(
        appBar: AppBar(),
        body: goalsAsync.hasValue
            ? const SizedBox()
            : const Center(child: CircularProgressIndicator()),
      );
    }
    final accounts = ref.watch(accountsProvider).value ?? const <AccountInfo>[];
    final linked = linkedAccountOf(goal, accounts);
    final progress = computeGoalProgress(
      goal: goal,
      contributions: contributions,
      accounts: accounts,
      today: todayOf(ref),
    );
    final history = contributions
        .where((c) => c.goalId == goalId)
        .toList(); // newest first
    final color = progress.reached ? mc.income : Color(goal.colorValue);

    final facts = <String>[
      if (progress.reached)
        l.goalReached
      else ...[
        l.goalRemaining(fmt.withSymbol(progress.remaining)),
        if (progress.neededPerMonth != null)
          l.goalNeededPerMonth(fmt.withSymbol(progress.neededPerMonth!)),
        if (progress.estimatedFinish != null)
          l.goalEstimate(
            DateFormat.yMMMd(locale).format(progress.estimatedFinish!),
          ),
      ],
      if (progress.daysLeft != null && !progress.reached)
        (progress.daysLeft! < 0
            ? l.goalPastDue
            : l.goalDaysLeft(progress.daysLeft!)),
    ];

    return Scaffold(
      appBar: AppBar(
        title: Text(goal.name),
        actions: [
          IconButton(
            tooltip: l.edit,
            icon: const Icon(Icons.edit_outlined),
            onPressed: () => context.push('/goals/$goalId/edit'),
          ),
          IconButton(
            tooltip: l.deleteGoal,
            icon: const Icon(Icons.delete_outline),
            onPressed: () => _delete(context, ref, goal),
          ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 16, 16, 32),
        children: [
          Center(
            child: SizedBox(
              width: 168,
              height: 168,
              child: Stack(
                alignment: Alignment.center,
                children: [
                  SizedBox.expand(
                    child: CircularProgressIndicator(
                      value: progress.fraction,
                      strokeWidth: 12,
                      color: color,
                      backgroundColor: context.mc.divider,
                    ),
                  ),
                  Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      GoalAvatar(
                        iconIndex: goal.iconIndex,
                        colorValue: goal.colorValue,
                        radius: 18,
                      ),
                      const SizedBox(height: 6),
                      Text(
                        '${(progress.fraction * 100).floor()}%',
                        style: Theme.of(context).textTheme.headlineSmall,
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 16),
          Center(
            child: Text(
              l.goalSavedOf(
                fmt.withSymbol(progress.saved),
                fmt.withSymbol(progress.target),
              ),
              style: Theme.of(context).textTheme.titleMedium,
            ),
          ),
          const SizedBox(height: 8),
          for (final f in facts)
            Center(
              child: Padding(
                padding: const EdgeInsets.only(top: 2),
                child: Text(f, style: TextStyle(color: mc.muted)),
              ),
            ),
          if (linked != null)
            Center(
              child: Padding(
                padding: const EdgeInsets.only(top: 2),
                child: Text(
                  l.goalLinkedTo(linked.name),
                  style: TextStyle(color: mc.muted),
                ),
              ),
            ),
          const SizedBox(height: 20),
          // A goal that follows an account moves with that account: nothing to add or take out by hand.
          if (linked == null) ...[
            Row(
              children: [
                Expanded(
                  child: FilledButton.icon(
                    onPressed: () => _contribute(
                      context,
                      ref,
                      goal,
                      progress,
                      takeOut: false,
                    ),
                    icon: const Icon(Icons.add),
                    label: Text(l.goalAddMoney),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: OutlinedButton.icon(
                    onPressed: progress.saved > 0
                        ? () => _contribute(
                            context,
                            ref,
                            goal,
                            progress,
                            takeOut: true,
                          )
                        : null,
                    icon: const Icon(Icons.remove),
                    label: Text(l.goalTakeOut),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 24),
          ],
          if (linked == null) ...[
            Text(l.goalHistory, style: Theme.of(context).textTheme.titleMedium),
            const SizedBox(height: 4),
            if (history.isEmpty)
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 16),
                child: Text(
                  l.goalHistoryEmpty,
                  style: TextStyle(color: mc.muted),
                ),
              ),
            for (final c in history)
              Dismissible(
                key: ValueKey('goal-contribution-${c.id}'),
                direction: DismissDirection.endToStart,
                background: Container(
                  color: mc.expense,
                  alignment: Alignment.centerRight,
                  padding: const EdgeInsets.only(right: 16),
                  child: const Icon(Icons.delete_outline, color: Colors.white),
                ),
                onDismissed: (_) =>
                    ref.read(goalRepoProvider).deleteContribution(c.id),
                child: ListTile(
                  contentPadding: EdgeInsets.zero,
                  title: Text(
                    '${c.amount >= 0 ? '+' : '-'}${fmt.withSymbol(c.amount.abs())}',
                    style: TextStyle(
                      color: c.amount >= 0 ? mc.income : mc.expense,
                    ),
                  ),
                  subtitle: Text(
                    [
                      DateFormat.yMMMd(locale).format(c.date),
                      if (c.note != null) c.note!,
                    ].join(' · '),
                  ),
                ),
              ),
          ],
        ],
      ),
    );
  }

  Future<void> _contribute(
    BuildContext context,
    WidgetRef ref,
    GoalInfo goal,
    GoalProgress progress, {
    required bool takeOut,
  }) async {
    final result = await showDialog<({int amount, String note})>(
      context: context,
      builder: (_) => _AmountDialog(takeOut: takeOut, saved: progress.saved),
    );
    if (result == null) return;
    await ref
        .read(goalRepoProvider)
        .contribute(
          goal.id,
          amount: takeOut ? -result.amount : result.amount,
          date: todayOf(ref),
          note: result.note,
        );
  }

  Future<void> _delete(
    BuildContext context,
    WidgetRef ref,
    GoalInfo goal,
  ) async {
    final l = AppLocalizations.of(context)!;
    final ok = await showDialog<bool>(
      context: context,
      builder: (c) => AlertDialog(
        title: Text(l.deleteGoal),
        content: Text(l.deleteGoalBody(goal.name)),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(c, false),
            child: Text(l.cancel),
          ),
          TextButton(
            onPressed: () => Navigator.pop(c, true),
            child: Text(l.delete, style: TextStyle(color: context.mc.expense)),
          ),
        ],
      ),
    );
    if (ok != true) return;
    await ref.read(goalRepoProvider).delete(goal.id);
    if (context.mounted) context.pop();
  }
}

/// Asks how much to add or take out, and an optional note. Owns its fields so they are disposed
/// only after the dialog has closed.
class _AmountDialog extends ConsumerStatefulWidget {
  const _AmountDialog({required this.takeOut, required this.saved});
  final bool takeOut;
  final int saved;

  @override
  ConsumerState<_AmountDialog> createState() => _AmountDialogState();
}

class _AmountDialogState extends ConsumerState<_AmountDialog> {
  final _formKey = GlobalKey<FormState>();
  final _amount = TextEditingController();
  final _note = TextEditingController();

  @override
  void dispose() {
    _amount.dispose();
    _note.dispose();
    super.dispose();
  }

  void _submit() {
    if (!_formKey.currentState!.validate()) return;
    Navigator.pop(context, (
      amount: parseMinor(_amount.text)!,
      note: _note.text.trim(),
    ));
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context)!;
    final symbol = ref.watchCurrency().symbol;
    return AlertDialog(
      title: Text(widget.takeOut ? l.goalTakeOut : l.goalAddMoney),
      content: Form(
        key: _formKey,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            MoneyTextField(
              controller: _amount,
              autofocus: true,
              decoration: InputDecoration(
                labelText: l.amount,
                prefixText: '$symbol ',
              ),
              validator: (v) {
                final minor = parseMinor(v ?? '');
                if (minor == null || minor <= 0) return l.goalTargetRequired;
                if (widget.takeOut && minor > widget.saved) {
                  return l.goalTakeOutTooMuch;
                }
                return null;
              },
            ),
            const SizedBox(height: 8),
            TextFormField(
              controller: _note,
              textCapitalization: TextCapitalization.sentences,
              decoration: InputDecoration(labelText: l.goalNote),
              onFieldSubmitted: (_) => _submit(),
            ),
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: Text(l.cancel),
        ),
        TextButton(onPressed: _submit, child: Text(l.save)),
      ],
    );
  }
}
