import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/db/providers.dart';
import '../../../core/db/repositories.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/utils/event_budget.dart';
import '../../../core/utils/stats.dart';
import '../../../l10n/app_localizations.dart';
import '../../events/event_widgets.dart';
import '../stats_providers.dart';

/// The events planned for the month being viewed, each with its own budget. Separate from the
/// monthly budget, which is the other page of the Budget view.
class EventBudgetsView extends ConsumerWidget {
  const EventBudgetsView({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = AppLocalizations.of(context)!;
    final fmt = ref.watchMoney();
    final mc = Theme.of(context).extension<MoneyColors>()!;
    final scheme = Theme.of(context).colorScheme;
    final range = ref.watchStatsRange(asType: StatsPeriodType.month);
    final events = [
      for (final e in ref.watch(eventsProvider).value ?? const <EventInfo>[])
        if (!e.startDate.isAfter(range.end.subtract(const Duration(days: 1))) &&
            !e.endDate.isBefore(range.start))
          e,
    ];
    final progress = events.isEmpty
        ? const <int, EventProgress>{}
        : eventProgressMap(ref);
    final budget = events.fold<int>(
      0,
      (s, e) => s + (progress[e.id]?.budget ?? 0),
    );
    final spent = events.fold<int>(
      0,
      (s, e) => s + (progress[e.id]?.spent ?? 0),
    );
    final over = budget > 0 && spent > budget;

    if (events.isEmpty) {
      return ListView(
        padding: const EdgeInsets.fromLTRB(16, 24, 16, 32),
        children: [
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: scheme.surfaceContainer,
              borderRadius: BorderRadius.circular(16),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(l.budgetEventsEmpty, style: TextStyle(color: mc.muted)),
                const SizedBox(height: 12),
                FilledButton.icon(
                  onPressed: () => context.push('/events/new'),
                  icon: const Icon(Icons.celebration_outlined, size: 18),
                  label: Text(l.newEvent),
                ),
              ],
            ),
          ),
        ],
      );
    }

    return ListView(
      padding: const EdgeInsets.only(bottom: 32),
      children: [
        Container(
          margin: const EdgeInsets.fromLTRB(16, 4, 16, 8),
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: scheme.surfaceContainer,
            borderRadius: BorderRadius.circular(16),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                l.budgetEventsSummary,
                style: TextStyle(color: mc.muted, fontSize: 12),
              ),
              const SizedBox(height: 4),
              Text(
                fmt.withSymbol(spent),
                style: TextStyle(
                  fontSize: 28,
                  fontWeight: FontWeight.w700,
                  color: over ? mc.expense : null,
                ),
              ),
              const SizedBox(height: 10),
              EventBar(
                fraction: budget <= 0
                    ? (spent > 0 ? 1 : 0)
                    : (spent / budget).clamp(0.0, 1.0),
                over: over,
                color: scheme.primary,
              ),
              const SizedBox(height: 6),
              Text(
                l.budgetEventsTotal(
                  fmt.withSymbol(spent),
                  fmt.withSymbol(budget),
                ),
                style: TextStyle(
                  color: over ? mc.expense : mc.muted,
                  fontSize: 13,
                ),
              ),
            ],
          ),
        ),
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 4, 16, 4),
          child: Text(
            l.budgetEventsHint,
            style: TextStyle(color: mc.muted, fontSize: 12),
          ),
        ),
        for (final e in events) ...[
          EventTile(
            event: e,
            progress:
                progress[e.id] ??
                computeEventProgress(
                  event: e,
                  items: const [],
                  allTxs: const [],
                ),
            onTap: () => context.push('/events/${e.id}'),
          ),
          // Whether this event's spending is part of the monthly budget.
          Padding(
            padding: const EdgeInsets.only(left: 68, right: 16, bottom: 4),
            child: Row(
              children: [
                Icon(
                  e.excludeFromMonthly
                      ? Icons.visibility_off_outlined
                      : Icons.visibility_outlined,
                  size: 14,
                  color: mc.muted,
                ),
                const SizedBox(width: 6),
                Text(
                  e.excludeFromMonthly
                      ? l.eventExcludedBadge
                      : l.eventCountedBadge,
                  style: TextStyle(color: mc.muted, fontSize: 12),
                ),
              ],
            ),
          ),
        ],
      ],
    );
  }
}
