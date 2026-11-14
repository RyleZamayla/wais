import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/db/providers.dart';
import '../../core/theme/app_theme.dart';
import '../../core/utils/budget.dart';
import '../../core/utils/setup_steps.dart';
import '../../l10n/app_localizations.dart';
import '../tour/tour_controller.dart';

/// The checklist worked out from what the app holds, or null while that is still loading.
/// A function over the base providers, see providers.dart.
({List<SetupStep> steps, int totalTransactions})? setupOf(WidgetRef ref) {
  final settings = ref.watch(settingsMapProvider).value;
  final accounts = ref.watch(accountsProvider).value;
  final txs = ref.watch(allTransactionsProvider).value;
  final budgets = ref.watch(budgetsProvider).value;
  final goals = ref.watch(goalsProvider).value;
  if (settings == null || accounts == null || txs == null || budgets == null || goals == null) return null;
  return (
    steps: computeSetupSteps(
      tourDone: settings[SettingKeys.tourDone] == '1',
      accounts: accounts.length,
      manualTransactions: txs.where((t) => t.recurringRuleId == null).length,
      hasBudget: totalBudget(budgets) > 0,
      backedUp: (settings[SettingKeys.lastBackup] ?? '').isNotEmpty,
      reminderOn: flagOfOptIn(settings, SettingKeys.reminderEnabled),
      passcodeOn: flagOfOptIn(settings, SettingKeys.lockEnabled),
      goals: goals.length,
    ),
    totalTransactions: txs.length,
  );
}

String setupTitle(AppLocalizations l, SetupStepId id) => switch (id) {
      SetupStepId.tour => l.setup_tour,
      SetupStepId.account => l.setup_account,
      SetupStepId.transaction => l.setup_transaction,
      SetupStepId.budget => l.setup_budget,
      SetupStepId.backup => l.setup_backup,
      SetupStepId.reminder => l.setup_reminder,
      SetupStepId.passcode => l.setup_passcode,
      SetupStepId.goal => l.setup_goal,
    };

IconData setupIcon(SetupStepId id) => switch (id) {
      SetupStepId.tour => Icons.play_circle_outline,
      SetupStepId.account => Icons.account_balance_wallet_outlined,
      SetupStepId.transaction => Icons.add_circle_outline,
      SetupStepId.budget => Icons.price_check_outlined,
      SetupStepId.backup => Icons.settings_backup_restore,
      SetupStepId.reminder => Icons.notifications_none,
      SetupStepId.passcode => Icons.lock_outline,
      SetupStepId.goal => Icons.savings_outlined,
    };

/// Opens whatever the step is about. The tour closes the checklist screen and starts itself.
void openSetupStep(BuildContext context, WidgetRef ref, SetupStepId id) {
  switch (id) {
    case SetupStepId.tour:
      ref.read(tourProvider.notifier).start();
    case SetupStepId.account:
      context.push('/accounts/add');
    case SetupStepId.transaction:
      context.push('/transactions/new');
    case SetupStepId.budget:
      context.push('/more/budget');
    case SetupStepId.backup:
      context.push('/more/backup');
    case SetupStepId.reminder:
      context.push('/more/alarm');
    case SetupStepId.passcode:
      context.push('/more/passcode');
    case SetupStepId.goal:
      context.push('/goals/new');
  }
}

/// A slim card at the top of the Journal tab for people who are still getting started: how far
/// along they are and what to do next. It opens the full checklist, and can be hidden.
class SetupCard extends ConsumerWidget {
  const SetupCard({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = AppLocalizations.of(context)!;
    final mc = Theme.of(context).extension<MoneyColors>()!;
    final setup = setupOf(ref);
    final settings = ref.watch(settingsMapProvider).value;
    if (setup == null || settings == null) return const SizedBox.shrink();
    final hidden = settings[SettingKeys.setupHidden] == '1';
    if (!setupCardVisible(steps: setup.steps, hidden: hidden, totalTransactions: setup.totalTransactions)) return const SizedBox.shrink();

    final done = setup.steps.where((s) => s.done).length;
    final next = setup.steps.firstWhere((s) => !s.done);
    return Padding(
      padding: const EdgeInsets.fromLTRB(12, 4, 12, 4),
      child: Material(
        color: Theme.of(context).colorScheme.surfaceContainer,
        borderRadius: BorderRadius.circular(14),
        child: InkWell(
          borderRadius: BorderRadius.circular(14),
          onTap: () => context.push('/more/getting-started'),
          child: Padding(
            padding: const EdgeInsets.fromLTRB(12, 8, 4, 8),
            child: Row(children: [
              const Icon(Icons.checklist, color: AppColors.accent),
              const SizedBox(width: 10),
              Expanded(
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text('${l.gettingStartedTitle} · ${l.setupProgress(done, setup.steps.length)}', style: const TextStyle(fontWeight: FontWeight.w600)),
                  Text(l.setupNext(setupTitle(l, next.id)), style: TextStyle(color: mc.muted, fontSize: 12)),
                  const SizedBox(height: 6),
                  ClipRRect(
                    borderRadius: BorderRadius.circular(4),
                    child: LinearProgressIndicator(value: done / setup.steps.length, minHeight: 5, color: AppColors.accent, backgroundColor: context.mc.divider),
                  ),
                ]),
              ),
              IconButton(tooltip: l.setupHide, icon: const Icon(Icons.close, size: 20), onPressed: () => ref.putSetting(SettingKeys.setupHidden, '1')),
            ]),
          ),
        ),
      ),
    );
  }
}

/// More > Getting started: the tour and the checklist, always available.
class GettingStartedScreen extends ConsumerWidget {
  const GettingStartedScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = AppLocalizations.of(context)!;
    final mc = Theme.of(context).extension<MoneyColors>()!;
    final setup = setupOf(ref);
    final settings = ref.watch(settingsMapProvider).value;
    if (setup == null || settings == null) {
      return Scaffold(appBar: AppBar(title: Text(l.gettingStartedTitle)), body: const Center(child: CircularProgressIndicator()));
    }
    final done = setup.steps.where((s) => s.done).length;
    return Scaffold(
      appBar: AppBar(title: Text(l.gettingStartedTitle)),
      body: ListView(padding: const EdgeInsets.only(bottom: 32), children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 4),
          child: Text(l.gettingStartedHelp, style: TextStyle(color: mc.muted, fontSize: 12)),
        ),
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 8),
          child: Text(done == setup.steps.length ? l.setupAllDone : l.setupProgress(done, setup.steps.length), style: Theme.of(context).textTheme.titleMedium),
        ),
        for (final s in setup.steps)
          ListTile(
            leading: Icon(s.done ? Icons.check_circle : Icons.radio_button_unchecked, color: s.done ? mc.income : mc.muted),
            title: Text(setupTitle(l, s.id), style: TextStyle(color: s.done ? mc.muted : null)),
            trailing: Icon(setupIcon(s.id), color: mc.muted),
            onTap: () => openSetupStep(context, ref, s.id),
          ),
        const Divider(),
        SwitchListTile(
          title: Text(l.setupShowCard),
          value: settings[SettingKeys.setupHidden] != '1',
          onChanged: (on) => ref.putSetting(SettingKeys.setupHidden, on ? '0' : '1'),
        ),
      ]),
    );
  }
}
