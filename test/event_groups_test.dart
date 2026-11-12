import 'package:flutter_test/flutter_test.dart';
import 'package:wais/core/db/repositories.dart';
import 'package:wais/core/db/tables.dart';
import 'package:wais/core/utils/event_budget.dart';

/// The grouping of an event's spending is plain logic, so it is tested without the app.
void main() {
  final event = EventInfo(id: 1, name: 'Party', startDate: DateTime(2026, 12, 5), endDate: DateTime(2026, 12, 5), iconIndex: 0, colorValue: 0, excludeFromMonthly: false);
  CategoryInfo cat(int id, String name, {int? parent}) => CategoryInfo(id: id, name: name, type: TxType.expense, iconIndex: 0, colorValue: 0xFF00AA00, sortOrder: 0, parentId: parent);
  final food = cat(1, 'Food'), groceries = cat(2, 'Groceries', parent: 1), fun = cat(3, 'Fun'), fuel = cat(4, 'Fuel');
  final cats = {for (final c in [food, groceries, fun, fuel]) c.id: c};
  var nextId = 0;
  TxRecord tx(int amount, {int? category, int? item}) => TxRecord(
        id: ++nextId, type: TxType.expense, date: DateTime(2026, 12, 5), amount: amount, accountId: 1,
        categoryId: category, eventId: 1, eventItemId: item,
      );
  EventItemInfo item(int id, int category, int amount) => EventItemInfo(id: id, eventId: 1, name: cats[category]!.name, amount: amount, sortOrder: id, categoryId: category);

  List<EventSpendGroup> groups(List<EventItemInfo> items, List<TxRecord> txs) =>
      groupEventSpending(computeEventProgress(event: event, items: items, allTxs: txs, categories: cats), cats);

  test('spending sits inside the item of its category, subcategories nested under it', () {
    final g = groups([item(1, 1, 5000)], [tx(100, category: 1), tx(200, category: 2), tx(300, category: 2)]);
    expect(g.length, 1);
    expect(g.single.item!.item.id, 1);
    expect(g.single.direct.map((t) => t.amount), [100]);
    expect(g.single.subs.single.category.name, 'Groceries');
    expect(g.single.subs.single.txs.map((t) => t.amount).toSet(), {200, 300});
    expect(g.single.spent, 600);
  });

  test('a category with spending but no item is its own group, with subcategories nested', () {
    final g = groups([], [tx(100, category: 2), tx(50, category: 3)]);
    expect(g.map((x) => x.category!.name), ['Food', 'Fun']); // biggest first
    expect(g.first.direct, isEmpty);
    expect(g.first.subs.single.category.name, 'Groceries');
    expect(g.every((x) => x.item == null), isTrue);
  });

  test('only uncategorized spending sits outside the groups, and it comes last', () {
    final g = groups([item(1, 3, 1000)], [tx(70), tx(40, category: 3), tx(90, category: 4), tx(10)]);
    expect(g.map((x) => x.item?.item.name ?? x.category?.name ?? 'Uncategorized'), ['Fun', 'Fuel', 'Uncategorized']);
    expect(g.last.isUncategorized, isTrue);
    expect(g.last.direct.map((t) => t.amount).toSet(), {70, 10});
  });

  test('an item with nothing spent still shows as a group', () {
    final g = groups([item(1, 1, 5000), item(2, 3, 1000)], [tx(40, category: 3)]);
    expect(g.map((x) => x.item!.item.id), [1, 2]);
    expect(g.first.spent, 0);
    expect(g.last.spent, 40);
  });

  test('an old custom item keeps the spending that was linked to it', () {
    final custom = EventItemInfo(id: 9, eventId: 1, name: 'Cake', amount: 2000, sortOrder: 0);
    final g = groups([custom], [tx(500, category: 3, item: 9)]);
    expect(g.single.item!.item.name, 'Cake');
    expect(g.single.direct.single.amount, 500);
  });
}
