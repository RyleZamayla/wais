import '../db/repositories.dart';
import '../db/tables.dart';

/// How one budget item of an event is going.
class EventItemProgress {
  const EventItemProgress({required this.item, required this.spent});
  final EventItemInfo item;
  final int spent;
  int get remaining => item.amount - spent;
  bool get isOver => spent > item.amount;
  double get fraction => item.amount <= 0
      ? (spent > 0 ? 1 : 0)
      : (spent / item.amount).clamp(0.0, 1.0);
}

/// How an event is going: the plan (sum of its items) against what has been spent on it.
class EventProgress {
  const EventProgress({
    required this.event,
    required this.items,
    required this.budget,
    required this.spent,
    required this.unassigned,
    required this.itemOfTx,
    required this.txs,
  });
  final EventInfo event;
  final List<EventItemProgress> items;

  /// The sum of the budget items.
  final int budget;

  /// Every expense linked to the event, with or without an item.
  final int spent;

  /// Spent on the event but not tied to any budget item.
  final int unassigned;

  /// The budget item each expense counts towards (by transaction id), or null for none.
  final Map<int, int?> itemOfTx;

  /// The linked transactions, newest first.
  final List<TxRecord> txs;

  int get remaining => budget - spent;
  bool get isOver => spent > budget;
  double get fraction =>
      budget <= 0 ? (spent > 0 ? 1 : 0) : (spent / budget).clamp(0.0, 1.0);
}

/// Expenses count as spent; anything else linked to an event is ignored.
///
/// Each expense lands on one budget item: the item picked on the transaction if there is one,
/// otherwise the item for its category (a category item also covers that category's
/// subcategories, as the monthly category budgets do), otherwise it is "not in an item".
EventProgress computeEventProgress({
  required EventInfo event,
  required Iterable<EventItemInfo> items,
  required Iterable<TxRecord> allTxs,
  Map<int, CategoryInfo> categories = const {},
}) {
  final mine =
      [
        for (final t in allTxs)
          if (t.eventId == event.id && t.type == TxType.expense) t,
      ]..sort((a, b) {
        final c = b.date.compareTo(a.date);
        return c != 0 ? c : b.id.compareTo(a.id);
      });
  final eventItems = [
    for (final i in items)
      if (i.eventId == event.id) i,
  ];
  final itemIds = {for (final i in eventItems) i.id};
  bool covers(int itemCategory, int? txCategory) =>
      txCategory != null &&
      (txCategory == itemCategory ||
          categories[txCategory]?.parentId == itemCategory);

  /// The item an expense counts towards, or null.
  int? itemFor(TxRecord t) {
    if (t.eventItemId != null && itemIds.contains(t.eventItemId)) {
      return t.eventItemId;
    }
    // The most specific item wins: one for the exact category before one for its parent.
    for (final i in eventItems) {
      if (i.categoryId != null && i.categoryId == t.categoryId) return i.id;
    }
    for (final i in eventItems) {
      if (i.categoryId != null && covers(i.categoryId!, t.categoryId)) {
        return i.id;
      }
    }
    return null;
  }

  final spentBy = <int, int>{for (final i in eventItems) i.id: 0};
  final itemOfTx = <int, int?>{};
  var unassigned = 0;
  for (final t in mine) {
    final id = itemFor(t);
    itemOfTx[t.id] = id;
    if (id == null) {
      unassigned += t.amount;
    } else {
      spentBy[id] = spentBy[id]! + t.amount;
    }
  }
  final rows = [
    for (final i in eventItems)
      EventItemProgress(item: i, spent: spentBy[i.id]!),
  ];
  final spent = mine.fold<int>(0, (s, t) => s + t.amount);
  return EventProgress(
    event: event,
    items: rows,
    budget: eventItems.fold<int>(0, (s, i) => s + i.amount),
    spent: spent,
    unassigned: unassigned,
    itemOfTx: itemOfTx,
    txs: mine,
  );
}

/// The transactions that count towards the monthly budget: everything except spending linked
/// to an event that is set to be left out.
List<TxRecord> withoutExcludedEvents(
  Iterable<TxRecord> txs,
  Iterable<EventInfo> events,
) {
  final excluded = {
    for (final e in events)
      if (e.excludeFromMonthly) e.id,
  };
  if (excluded.isEmpty) return txs.toList();
  return [
    for (final t in txs)
      if (t.eventId == null || !excluded.contains(t.eventId)) t,
  ];
}

/// Events that cover [day] (date only), soonest start first.
List<EventInfo> eventsOnDay(Iterable<EventInfo> events, DateTime day) => [
  for (final e in events)
    if (e.covers(day)) e,
];

/// A subcategory inside a [EventSpendGroup], with its expenses.
class EventSpendSub {
  const EventSpendSub(this.category, this.txs);
  final CategoryInfo category;
  final List<TxRecord> txs;
  int get spent => txs.fold<int>(0, (s, t) => s + t.amount);
}

/// One block of an event's spending: a budget item, or a category nobody budgeted for, or
/// everything without a category ([isUncategorized]).
class EventSpendGroup {
  const EventSpendGroup({this.item, this.category, required this.direct, required this.subs});

  /// Set when the group is a budget item of the event.
  final EventItemProgress? item;

  /// The (main) category the group stands for; null for uncategorized spending.
  final CategoryInfo? category;

  /// Expenses in the category itself, and expenses in each of its subcategories.
  final List<TxRecord> direct;
  final List<EventSpendSub> subs;

  bool get isUncategorized => item == null && category == null;
  int get spent => direct.fold<int>(0, (s, t) => s + t.amount) + subs.fold<int>(0, (s, g) => s + g.spent);
}

/// The event's spending arranged by category: one group per budget item (in item order, even
/// with nothing spent), then one per category that has spending but no item (biggest first),
/// then, last, the spending that has no category. Subcategory spending sits under its parent.
List<EventSpendGroup> groupEventSpending(EventProgress p, Map<int, CategoryInfo> categories) {
  final byItem = <int, List<TxRecord>>{};
  final byTop = <int, List<TxRecord>>{};
  final uncategorized = <TxRecord>[];
  for (final t in p.txs) {
    final itemId = p.itemOfTx[t.id];
    if (itemId != null) {
      (byItem[itemId] ??= []).add(t);
      continue;
    }
    final c = categories[t.categoryId];
    if (c == null) {
      uncategorized.add(t);
    } else {
      (byTop[c.parentId != null && categories.containsKey(c.parentId) ? c.parentId! : c.id] ??= []).add(t);
    }
  }

  EventSpendGroup build({EventItemProgress? item, CategoryInfo? category, required List<TxRecord> txs}) {
    final direct = <TxRecord>[];
    final subs = <int, List<TxRecord>>{};
    for (final t in txs) {
      final c = categories[t.categoryId];
      if (category != null && c != null && c.id != category.id && c.parentId == category.id) {
        (subs[c.id] ??= []).add(t);
      } else {
        direct.add(t);
      }
    }
    return EventSpendGroup(
      item: item, category: category, direct: direct,
      subs: [for (final e in subs.entries) EventSpendSub(categories[e.key]!, e.value)]..sort((a, b) => b.spent.compareTo(a.spent)),
    );
  }

  final groups = [
    for (final r in p.items) build(item: r, category: categories[r.item.categoryId], txs: byItem[r.item.id] ?? const []),
    ...(byTop.entries.map((e) => build(category: categories[e.key], txs: e.value)).toList()..sort((a, b) => b.spent.compareTo(a.spent))),
  ];
  if (uncategorized.isNotEmpty) groups.add(build(txs: uncategorized));
  return groups;
}
