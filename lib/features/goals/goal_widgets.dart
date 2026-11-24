import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/db/providers.dart';
import '../../core/db/repositories.dart';
import '../../core/theme/app_theme.dart';
import '../../core/utils/goals.dart';
import '../../l10n/app_localizations.dart';
import '../events/event_widgets.dart' show todayOf;

/// Goals store an index into this list. Append only; never reorder existing entries.
const List<IconData> kGoalIcons = [
  Icons.savings,
  Icons.flight,
  Icons.home,
  Icons.directions_car,
  Icons.school,
  Icons.laptop_mac,
  Icons.favorite,
  Icons.beach_access,
  Icons.shield,
  Icons.phone_iphone,
  Icons.card_giftcard,
  Icons.celebration,
];

IconData goalIcon(int index) =>
    index >= 0 && index < kGoalIcons.length ? kGoalIcons[index] : Icons.savings;

class GoalAvatar extends StatelessWidget {
  const GoalAvatar({
    super.key,
    required this.iconIndex,
    required this.colorValue,
    this.radius = 20,
  });
  final int iconIndex, colorValue;
  final double radius;

  @override
  Widget build(BuildContext context) => CircleAvatar(
    radius: radius,
    backgroundColor: Color(colorValue).withValues(alpha: 0.2),
    child: Icon(goalIcon(iconIndex), size: radius, color: Color(colorValue)),
  );
}

/// The progress of every goal, by goal id. A function over the base providers, see providers.dart.
Map<int, GoalProgress> goalProgressMap(WidgetRef ref) {
  final goals = ref.watch(goalsProvider).value ?? const <GoalInfo>[];
  final contributions =
      ref.watch(goalContributionsProvider).value ??
      const <GoalContributionInfo>[];
  final accounts = ref.watch(accountsProvider).value ?? const <AccountInfo>[];
  final today = todayOf(ref);
  return {
    for (final g in goals)
      g.id: computeGoalProgress(
        goal: g,
        contributions: contributions,
        accounts: accounts,
        today: today,
      ),
  };
}

/// One goal in a list: name, a progress bar, and what is saved of the target.
class GoalTile extends ConsumerWidget {
  const GoalTile({
    super.key,
    required this.goal,
    required this.progress,
    this.onTap,
  });
  final GoalInfo goal;
  final GoalProgress progress;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = AppLocalizations.of(context)!;
    final fmt = ref.watchMoney();
    final mc = Theme.of(context).extension<MoneyColors>()!;
    final color = Color(goal.colorValue);
    return InkWell(
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 10, 16, 10),
        child: Row(
          children: [
            GoalAvatar(iconIndex: goal.iconIndex, colorValue: goal.colorValue),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    goal.name,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(fontSize: 16),
                  ),
                  const SizedBox(height: 6),
                  ClipRRect(
                    borderRadius: BorderRadius.circular(4),
                    child: LinearProgressIndicator(
                      value: progress.fraction,
                      minHeight: 7,
                      color: progress.reached ? mc.income : color,
                      backgroundColor: context.mc.divider,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    progress.reached
                        ? l.goalReached
                        : l.goalSavedOf(
                            fmt.withSymbol(progress.saved),
                            fmt.withSymbol(progress.target),
                          ),
                    style: TextStyle(
                      color: progress.reached ? mc.income : mc.muted,
                      fontSize: 12,
                    ),
                  ),
                ],
              ),
            ),
            Icon(Icons.chevron_right, color: mc.muted),
          ],
        ),
      ),
    );
  }
}
