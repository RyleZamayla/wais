import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/db/providers.dart';
import '../../core/db/repositories.dart';
import '../../core/theme/app_theme.dart';
import '../../core/utils/milestones.dart';
import '../../core/utils/period.dart';
import '../../core/utils/streak.dart';
import '../../l10n/app_localizations.dart';

/// Every milestone, or null while the data is still loading. A function over the base providers,
/// see providers.dart.
List<Milestone>? milestonesOf(WidgetRef ref) {
  final txs = ref.watch(allTransactionsProvider).value;
  final settings = ref.watch(settingsMapProvider).value;
  final budgets = ref.watch(budgetsProvider).value;
  final goals = ref.watch(goalsProvider).value;
  final contributions = ref.watch(goalContributionsProvider).value;
  if (txs == null || settings == null || budgets == null || goals == null || contributions == null) return null;
  return computeMilestones(
    transactions: txs,
    restDays: parseRestDays(settings[SettingKeys.restDays]),
    budgets: budgets,
    goals: goals,
    contributions: contributions,
    accounts: ref.watch(accountsProvider).value ?? const <AccountInfo>[],
    today: dateOnly(ref.watch(clockProvider)()),
    monthStartDay: monthStartDayOf(settings),
  );
}

String milestoneTitle(AppLocalizations l, MilestoneId id) => switch (id) {
      MilestoneId.firstEntry => l.milestone_firstEntry_title,
      MilestoneId.entries100 => l.milestone_entries100_title,
      MilestoneId.entries500 => l.milestone_entries500_title,
      MilestoneId.entries1000 => l.milestone_entries1000_title,
      MilestoneId.firstIncome => l.milestone_firstIncome_title,
      MilestoneId.firstTransfer => l.milestone_firstTransfer_title,
      MilestoneId.streak7 => l.milestone_streak7_title,
      MilestoneId.streak30 => l.milestone_streak30_title,
      MilestoneId.streak100 => l.milestone_streak100_title,
      MilestoneId.streak365 => l.milestone_streak365_title,
      MilestoneId.fullMonth => l.milestone_fullMonth_title,
      MilestoneId.budgetSet => l.milestone_budgetSet_title,
      MilestoneId.withinBudget => l.milestone_withinBudget_title,
      MilestoneId.goalSet => l.milestone_goalSet_title,
      MilestoneId.goalReached => l.milestone_goalReached_title,
    };

String milestoneBody(AppLocalizations l, MilestoneId id) => switch (id) {
      MilestoneId.firstEntry => l.milestone_firstEntry_body,
      MilestoneId.entries100 => l.milestone_entries100_body,
      MilestoneId.entries500 => l.milestone_entries500_body,
      MilestoneId.entries1000 => l.milestone_entries1000_body,
      MilestoneId.firstIncome => l.milestone_firstIncome_body,
      MilestoneId.firstTransfer => l.milestone_firstTransfer_body,
      MilestoneId.streak7 => l.milestone_streak7_body,
      MilestoneId.streak30 => l.milestone_streak30_body,
      MilestoneId.streak100 => l.milestone_streak100_body,
      MilestoneId.streak365 => l.milestone_streak365_body,
      MilestoneId.fullMonth => l.milestone_fullMonth_body,
      MilestoneId.budgetSet => l.milestone_budgetSet_body,
      MilestoneId.withinBudget => l.milestone_withinBudget_body,
      MilestoneId.goalSet => l.milestone_goalSet_body,
      MilestoneId.goalReached => l.milestone_goalReached_body,
    };

/// How many earned milestones the user has not looked at yet.
int unseenMilestones(List<Milestone>? all, Map<String, String>? settings) {
  if (all == null) return 0;
  final seen = parseSeenMilestones(settings?[SettingKeys.milestonesSeen]);
  return all.where((m) => m.earned && !seen.contains(m.id.name)).length;
}

/// More > Milestones. Opening it counts everything earned so far as seen; what was new when it
/// opened keeps a "New" tag until the screen is closed.
class MilestonesScreen extends ConsumerStatefulWidget {
  const MilestonesScreen({super.key});

  @override
  ConsumerState<MilestonesScreen> createState() => _MilestonesScreenState();
}

class _MilestonesScreenState extends ConsumerState<MilestonesScreen> {
  Set<String>? _seenOnOpen;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context)!;
    final mc = Theme.of(context).extension<MoneyColors>()!;
    final all = milestonesOf(ref);
    final settings = ref.watch(settingsMapProvider).value;
    if (all == null || settings == null) {
      return Scaffold(appBar: AppBar(title: Text(l.milestonesTitle)), body: const Center(child: CircularProgressIndicator()));
    }
    final seen = parseSeenMilestones(settings[SettingKeys.milestonesSeen]);
    _seenOnOpen ??= seen;
    final earnedIds = {for (final m in all) if (m.earned) m.id.name};
    if (!earnedIds.every(seen.contains)) {
      // Count what is on screen as seen (after this frame, so the build itself stays free of writes).
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) ref.putSetting(SettingKeys.milestonesSeen, {...seen, ...earnedIds}.join(','));
      });
    }

    final earned = all.where((m) => m.earned).length;
    return Scaffold(
      appBar: AppBar(title: Text(l.milestonesTitle)),
      body: ListView(padding: const EdgeInsets.only(bottom: 32), children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 4),
          child: Text(l.milestonesHelp, style: TextStyle(color: mc.muted, fontSize: 12)),
        ),
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 8),
          child: Text(l.milestonesCount(earned, all.length), style: Theme.of(context).textTheme.titleMedium),
        ),
        for (final m in all)
          ListTile(
            leading: CircleAvatar(
              backgroundColor: m.earned ? AppColors.wallet.withValues(alpha: 0.2) : context.mc.surfaceHigh,
              child: Icon(m.earned ? Icons.emoji_events : Icons.lock_outline, color: m.earned ? AppColors.wallet : mc.muted),
            ),
            title: Row(children: [
              Flexible(child: Text(milestoneTitle(l, m.id), style: TextStyle(color: m.earned ? null : mc.muted))),
              if (m.earned && !_seenOnOpen!.contains(m.id.name))
                Padding(
                  padding: const EdgeInsets.only(left: 8),
                  child: Text(l.milestoneNewTag, style: const TextStyle(color: AppColors.accent, fontSize: 12, fontWeight: FontWeight.w600)),
                ),
            ]),
            subtitle: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(milestoneBody(l, m.id), style: TextStyle(color: mc.muted, fontSize: 12)),
              if (!m.earned && m.target != null) ...[
                const SizedBox(height: 6),
                ClipRRect(
                  borderRadius: BorderRadius.circular(4),
                  child: LinearProgressIndicator(value: (m.current ?? 0) / m.target!, minHeight: 6, color: AppColors.accent, backgroundColor: context.mc.divider),
                ),
                const SizedBox(height: 2),
                Text(l.milestoneProgress(m.current ?? 0, m.target!), style: TextStyle(color: mc.muted, fontSize: 11)),
              ],
            ]),
          ),
      ]),
    );
  }
}
