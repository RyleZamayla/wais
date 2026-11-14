import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/db/providers.dart';
import '../../core/db/repositories.dart';
import '../../core/theme/app_theme.dart';
import '../../l10n/app_localizations.dart';
import 'goal_widgets.dart';

/// More > Savings goals: every goal with its progress. Goals still to reach come first.
class GoalsScreen extends ConsumerWidget {
  const GoalsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = AppLocalizations.of(context)!;
    final mc = Theme.of(context).extension<MoneyColors>()!;
    final goalsAsync = ref.watch(goalsProvider);
    final progress = goalProgressMap(ref);
    final goals = [...(goalsAsync.value ?? const <GoalInfo>[])];
    // Open goals first, reached ones after; each group keeps its creation order.
    goals.sort(
      (a, b) => (progress[a.id]?.reached == true ? 1 : 0).compareTo(
        progress[b.id]?.reached == true ? 1 : 0,
      ),
    );

    return Scaffold(
      appBar: AppBar(title: Text(l.goalsTitle)),
      floatingActionButton: FloatingActionButton(
        tooltip: l.newGoal,
        onPressed: () => context.push('/goals/new'),
        child: const Icon(Icons.add),
      ),
      body: !goalsAsync.hasValue
          ? const Center(child: CircularProgressIndicator())
          : ListView(
              padding: const EdgeInsets.only(bottom: 96),
              children: [
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 8, 16, 8),
                  child: Text(
                    l.goalsHelp,
                    style: TextStyle(color: mc.muted, fontSize: 12),
                  ),
                ),
                if (goals.isEmpty)
                  Padding(
                    padding: const EdgeInsets.all(32),
                    child: Center(
                      child: Text(
                        l.goalsEmpty,
                        style: TextStyle(color: mc.muted),
                      ),
                    ),
                  ),
                for (final g in goals)
                  if (progress[g.id] != null)
                    GoalTile(
                      goal: g,
                      progress: progress[g.id]!,
                      onTap: () => context.push('/goals/${g.id}'),
                    ),
              ],
            ),
    );
  }
}
