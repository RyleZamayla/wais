import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/db/providers.dart';
import '../../core/db/repositories.dart';
import '../../core/theme/app_theme.dart';
import '../../core/utils/event_budget.dart';
import '../../l10n/app_localizations.dart';
import 'event_widgets.dart';

/// More > Event budgets: every planned event, upcoming and ongoing first, then past ones.
class EventsScreen extends ConsumerWidget {
  const EventsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = AppLocalizations.of(context)!;
    final mc = Theme.of(context).extension<MoneyColors>()!;
    final eventsAsync = ref.watch(eventsProvider);
    final progress = eventProgressMap(ref);
    final today = todayOf(ref);
    final events = eventsAsync.value ?? const <EventInfo>[];
    final open = [
      for (final e in events)
        if (!e.finished) e,
    ];
    final upcoming = [
      for (final e in open)
        if (!e.endDate.isBefore(today)) e,
    ];
    final past = [
      for (final e in open)
        if (e.endDate.isBefore(today)) e,
    ].reversed.toList(); // most recent first
    final finished = [
      for (final e in events)
        if (e.finished) e,
    ].reversed.toList();

    Widget section(String title) => Padding(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 4),
      child: Text(title, style: TextStyle(color: mc.muted, fontSize: 12)),
    );
    Widget tile(EventInfo e) => EventTile(
      event: e,
      progress:
          progress[e.id] ??
          computeEventProgress(event: e, items: const [], allTxs: const []),
      onTap: () => context.push('/events/${e.id}'),
    );

    return Scaffold(
      appBar: AppBar(title: Text(l.eventsTitle)),
      floatingActionButton: FloatingActionButton(
        tooltip: l.newEvent,
        onPressed: () => context.push('/events/new'),
        child: const Icon(Icons.add),
      ),
      body: !eventsAsync.hasValue
          ? const Center(child: CircularProgressIndicator())
          : ListView(
              padding: const EdgeInsets.only(bottom: 96),
              children: [
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 8, 16, 0),
                  child: Text(
                    l.eventsHelp,
                    style: TextStyle(color: mc.muted, fontSize: 12),
                  ),
                ),
                if (events.isEmpty)
                  Padding(
                    padding: const EdgeInsets.all(32),
                    child: Center(
                      child: Text(
                        l.eventsEmpty,
                        style: TextStyle(color: mc.muted),
                      ),
                    ),
                  ),
                if (upcoming.isNotEmpty) ...[
                  section(l.eventsUpcoming),
                  for (final e in upcoming) tile(e),
                ],
                if (past.isNotEmpty) ...[
                  section(l.eventsPast),
                  for (final e in past) tile(e),
                ],
                if (finished.isNotEmpty) ...[
                  section(l.eventsFinished),
                  for (final e in finished) tile(e),
                ],
              ],
            ),
    );
  }
}
