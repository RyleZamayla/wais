import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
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
        backgroundColor: AppColors.divider,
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
                    eventDatesLabel(context, event),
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

Future<EventPick?> showEventSheet(
  BuildContext context,
  WidgetRef ref, {
  int? selectedId,
}) {
  final l = AppLocalizations.of(context)!;
  // Newest first, so the event being planned now is near the top.
  final events = [
    ...(ref.read(eventsProvider).value ?? const <EventInfo>[]),
  ].reversed.toList();
  return showModalBottomSheet<EventPick>(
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
              leading: const Icon(Icons.block, color: AppColors.muted),
              title: Text(l.eventPickNone),
              selected: selectedId == null,
              onTap: () => Navigator.pop(ctx, (id: null)),
            ),
            if (events.isEmpty)
              Padding(
                padding: const EdgeInsets.all(16),
                child: Text(
                  l.eventPickEmpty,
                  style: const TextStyle(color: AppColors.muted),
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
