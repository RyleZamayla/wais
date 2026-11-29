import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';

import '../../core/db/providers.dart';
import '../../core/db/repositories.dart';
import '../../core/theme/app_theme.dart';
import '../../core/utils/event_budget.dart';
import '../../core/utils/period.dart';
import '../../l10n/app_localizations.dart';

/// Events store an index into this list. Append only; never reorder existing entries.
const List<IconData> kEventIcons = [
  Icons.celebration,
  Icons.cake,
  Icons.favorite,
  Icons.flight,
  Icons.card_giftcard,
  Icons.beach_access,
  Icons.restaurant,
  Icons.school,
  Icons.home,
  Icons.local_activity,
  Icons.church,
  Icons.groups,
];

IconData eventIcon(int index) => index >= 0 && index < kEventIcons.length
    ? kEventIcons[index]
    : Icons.celebration;

/// "4 Dec – 6 Dec 2026", or a single date for a one-day event.
String eventDatesLabel(BuildContext context, EventInfo e) {
  final l = AppLocalizations.of(context)!;
  final locale = Localizations.localeOf(context).toString();
  if (e.startDate == e.endDate) {
    return DateFormat.yMMMEd(locale).format(e.startDate);
  }
  final sameYear = e.startDate.year == e.endDate.year;
  final start = sameYear
      ? DateFormat.MMMd(locale).format(e.startDate)
      : DateFormat.yMMMd(locale).format(e.startDate);
  return l.eventDateRange(start, DateFormat.yMMMd(locale).format(e.endDate));
}

class EventAvatar extends StatelessWidget {
  const EventAvatar({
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
    child: Icon(eventIcon(iconIndex), size: radius, color: Color(colorValue)),
  );
}

/// A slim progress bar that turns red when over.
class EventBar extends StatelessWidget {
  const EventBar({
    super.key,
    required this.fraction,
    required this.over,
    required this.color,
  });
  final double fraction;
  final bool over;
  final Color color;

  @override
  Widget build(BuildContext context) {
    final mc = Theme.of(context).extension<MoneyColors>()!;
    return ClipRRect(
      borderRadius: BorderRadius.circular(4),
      child: LinearProgressIndicator(
        value: fraction,
        minHeight: 7,
        color: over ? mc.expense : color,
        backgroundColor: context.mc.divider,
      ),
    );
  }
}

/// One event in a list: name, dates and, when it has a budget, how much of it is spent.
class EventTile extends ConsumerWidget {
  const EventTile({
    super.key,
    required this.event,
    required this.progress,
    this.onTap,
  });
  final EventInfo event;
  final EventProgress progress;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = AppLocalizations.of(context)!;
    final fmt = ref.watchMoney();
    final mc = Theme.of(context).extension<MoneyColors>()!;
    final hasMoney = progress.budget > 0 || progress.spent > 0;
    return InkWell(
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 10, 16, 10),
        child: Row(
          children: [
            EventAvatar(
              iconIndex: event.iconIndex,
              colorValue: event.colorValue,
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(event.name, style: const TextStyle(fontSize: 16)),
                  Text(
                    event.finished
                        ? '${eventDatesLabel(context, event)} · ${l.eventFinishedBadge}'
                        : eventDatesLabel(context, event),
                    style: TextStyle(color: mc.muted, fontSize: 12),
                  ),
                  if (hasMoney) ...[
                    const SizedBox(height: 6),
                    EventBar(
                      fraction: progress.fraction,
                      over: progress.isOver,
                      color: Color(event.colorValue),
                    ),
                    const SizedBox(height: 3),
                    Text(
                      l.eventSpentOfBudget(
                        fmt.withSymbol(progress.spent),
                        fmt.withSymbol(progress.budget),
                      ),
                      style: TextStyle(
                        fontSize: 12,
                        color: progress.isOver ? mc.expense : mc.muted,
                      ),
                    ),
                  ],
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

/// The result of a pick: [id] is null when "no event" / "no item" was chosen.
typedef EventPick = ({int? id});

class _CreateEvent {
  const _CreateEvent();
}

/// Lets the user pick an event (or none), or plan a new one on the spot.
Future<EventPick?> showEventSheet(
  BuildContext context,
  WidgetRef ref, {
  int? selectedId,
}) async {
  final l = AppLocalizations.of(context)!;
  // Newest first, so the event being planned now is near the top.
  // Finished events are left out so the list stays short, unless one is already chosen.
  final events = [
    for (final e in ref.read(eventsProvider).value ?? const <EventInfo>[])
      if (!e.finished || e.id == selectedId) e,
  ].reversed.toList();
  final picked = await showModalBottomSheet<Object>(
    context: context,
    isScrollControlled: true,
    showDragHandle: true,
    builder: (ctx) => SafeArea(
      child: ConstrainedBox(
        constraints: BoxConstraints(
          maxHeight: MediaQuery.of(ctx).size.height * 0.7,
        ),
        child: ListView(
          shrinkWrap: true,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
              child: Text(
                l.eventPickTitle,
                style: Theme.of(ctx).textTheme.titleMedium,
              ),
            ),
            ListTile(
              key: const Key('new-event'),
              leading: Icon(Icons.add_circle_outline, color: Theme.of(ctx).colorScheme.primary),
              title: Text(l.newEvent, style: TextStyle(color: Theme.of(ctx).colorScheme.primary, fontWeight: FontWeight.w600)),
              onTap: () => Navigator.pop(ctx, const _CreateEvent()),
            ),
            ListTile(
              leading: Icon(Icons.block, color: context.mc.muted),
              title: Text(l.eventPickNone),
              selected: selectedId == null,
              onTap: () => Navigator.pop(ctx, (id: null)),
            ),
            if (events.isEmpty)
              Padding(
                padding: const EdgeInsets.all(16),
                child: Text(
                  l.eventPickEmpty,
                  style: TextStyle(color: context.mc.muted),
                ),
              ),
            for (final e in events)
              ListTile(
                leading: EventAvatar(
                  iconIndex: e.iconIndex,
                  colorValue: e.colorValue,
                  radius: 18,
                ),
                title: Text(e.name),
                subtitle: Text(eventDatesLabel(ctx, e)),
                selected: e.id == selectedId,
                onTap: () => Navigator.pop(ctx, (id: e.id)),
              ),
          ],
        ),
      ),
    ),
  );
  if (picked is EventPick) return picked;
  if (picked is! _CreateEvent || !context.mounted) return null;
  // The full event form (name, dates, icon, colour, monthly budget) opens on top and hands back the id.
  final id = await GoRouter.of(context).push<int>('/events/new?pick=1');
  if (id == null) return null;
  await ref.read(eventRepoProvider).watchAll().firstWhere((list) => list.any((e) => e.id == id));
  return (id: id);
}

/// Progress for every event, computed from the three watched lists.
Map<int, EventProgress> eventProgressMap(WidgetRef ref) {
  final events = ref.watch(eventsProvider).value ?? const <EventInfo>[];
  final items = ref.watch(eventItemsProvider).value ?? const <EventItemInfo>[];
  final txs = ref.watch(allTransactionsProvider).value ?? const <TxRecord>[];
  final cats = {for (final c in ref.watch(allCategoriesProvider).value ?? const <CategoryInfo>[]) c.id: c};
  return {
    for (final e in events)
      e.id: computeEventProgress(event: e, items: items, allTxs: txs, categories: cats),
  };
}

/// Today as a date, from the app clock (tests move it).
DateTime todayOf(WidgetRef ref) => dateOnly(ref.read(clockProvider)());
