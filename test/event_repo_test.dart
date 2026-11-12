import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:wais/core/db/database.dart';
import 'package:wais/core/db/drift_repositories.dart';
import 'package:wais/core/db/repositories.dart';
import 'package:wais/core/db/tables.dart';
import 'package:wais/core/utils/event_budget.dart';

import 'helpers/fake_attachment_files.dart';

void main() {
  late AppDatabase db;
  late DriftEventRepository events;
  late DriftTransactionRepository txs;
  late FakeAttachmentFiles files;
  late int account;

  setUp(() async {
    db = AppDatabase(NativeDatabase.memory());
    files = FakeAttachmentFiles();
    events = DriftEventRepository(db, files);
    txs = DriftTransactionRepository(db, files);
    final group = (await db.select(db.accountGroups).get()).first.id;
    account = await DriftAccountRepository(db).addAccount(AccountDraft(groupId: group, name: 'Cash'));
  });
  tearDown(() => db.close());

  Future<int> spend(int amount, {int? eventId, int? itemId, DateTime? date, List<String> photos = const []}) => txs.add(TxDraft(
        type: TxType.expense, date: date ?? DateTime(2026, 12, 5), amount: amount, accountId: account,
        eventId: eventId, eventItemId: itemId, photoPaths: photos,
      ));

  EventDraft draft({String name = 'Wedding', bool exclude = false}) =>
      EventDraft(name: name, startDate: DateTime(2026, 12, 4), endDate: DateTime(2026, 12, 6), excludeFromMonthly: exclude);

  test('an event stores its date range and an end before the start is fixed', () async {
    final id = await events.add(EventDraft(name: 'Trip', startDate: DateTime(2026, 12, 10, 15), endDate: DateTime(2026, 12, 1)));
    final e = (await events.watchAll().first).single;
    expect(e.id, id);
    expect(e.startDate, DateTime(2026, 12, 10));
    expect(e.endDate, DateTime(2026, 12, 10));
    expect(e.covers(DateTime(2026, 12, 10)), isTrue);
    expect(e.covers(DateTime(2026, 12, 11)), isFalse);
  });

  test('items keep their order and progress adds up per item and overall', () async {
    final id = await events.add(draft());
    final venue = await events.saveItem(id, name: 'Venue', amount: 10000);
    await events.saveItem(id, name: 'Food', amount: 5000);
    await spend(4000, eventId: id, itemId: venue);
    await spend(7000, eventId: id, itemId: venue);
    await spend(1000, eventId: id); // linked to the event, no item
    await spend(999, eventId: null); // not part of the event
    final p = computeEventProgress(
      event: (await events.watchAll().first).single,
      items: await events.watchAllItems().first,
      allTxs: await txs.watchAll().first,
    );
    expect(p.items.map((i) => i.item.name), ['Venue', 'Food']);
    expect(p.budget, 15000);
    expect(p.spent, 12000);
    expect(p.unassigned, 1000);
    expect(p.items.first.spent, 11000);
    expect(p.items.first.isOver, isTrue);
    expect(p.items.last.spent, 0);
    expect(p.isOver, isFalse);
  });

  test('deleting an item keeps its transactions on the event', () async {
    final id = await events.add(draft());
    final item = await events.saveItem(id, name: 'Food', amount: 5000);
    final t = await spend(100, eventId: id, itemId: item);
    await events.deleteItem(item);
    final rec = (await txs.watchAll().first).singleWhere((x) => x.id == t);
    expect(rec.eventId, id);
    expect(rec.eventItemId, isNull);
    expect(await events.watchAllItems().first, isEmpty);
  });

  test('delete event (keep transactions) unlinks them', () async {
    final id = await events.add(draft());
    final item = await events.saveItem(id, name: 'Food', amount: 5000);
    await spend(100, eventId: id, itemId: item);
    await events.delete(id, mode: EventDeleteMode.keepTransactions);
    expect(await events.watchAll().first, isEmpty);
    expect(await events.watchAllItems().first, isEmpty);
    final all = await txs.watchAll().first;
    expect(all.length, 1);
    expect(all.single.eventId, isNull);
    expect(all.single.eventItemId, isNull);
  });

  test('delete event with transactions removes them and their photos, and only theirs', () async {
    final id = await events.add(draft());
    final other = await events.add(draft(name: 'Birthday'));
    await spend(100, eventId: id, photos: ['a.jpg']);
    await spend(200, eventId: other);
    await spend(300);
    await events.delete(id, mode: EventDeleteMode.withTransactions);
    final all = await txs.watchAll().first;
    expect(all.map((t) => t.amount).toSet(), {200, 300});
    expect(files.deleted, ['a.jpg']);
    expect((await events.watchAll().first).single.id, other);
  });

  test('delete all transactions keeps the event and its items', () async {
    final id = await events.add(draft());
    await events.saveItem(id, name: 'Food', amount: 5000);
    await spend(100, eventId: id);
    await spend(200, eventId: id);
    await spend(300);
    expect(await events.deleteTransactions(id), 2);
    expect((await txs.watchAll().first).single.amount, 300);
    expect(await events.watchAll().first, hasLength(1));
    expect(await events.watchAllItems().first, hasLength(1));
  });

  test('events set to be excluded drop out of the monthly figures only', () async {
    final keep = await events.add(draft(name: 'Dinner'));
    final skip = await events.add(draft(name: 'Wedding', exclude: true));
    await spend(100, eventId: keep);
    await spend(200, eventId: skip);
    await spend(300);
    final list = await txs.watchAll().first;
    final counted = withoutExcludedEvents(list, await events.watchAll().first);
    expect(counted.map((t) => t.amount).toSet(), {100, 300});
    expect(list.length, 3); // still in the journal
  });

  group('category items', () {
    late int food, snacks, travel;
    setUp(() async {
      final cats = DriftCategoryRepository(db);
      food = await cats.add(CategoryDraft(name: 'Food2', type: TxType.expense));
      snacks = await cats.add(CategoryDraft(name: 'Snacks', type: TxType.expense, parentId: food));
      travel = await cats.add(CategoryDraft(name: 'Travel2', type: TxType.expense));
    });

    Future<EventProgress> progress(int eventId) async => computeEventProgress(
          event: (await events.watchAll().first).singleWhere((e) => e.id == eventId),
          items: await events.watchAllItems().first,
          allTxs: await txs.watchAll().first,
          categories: {for (final c in await DriftCategoryRepository(db).watchAll().first) c.id: c},
        );

    Future<int> spendIn(int amount, int? category, int eventId, {int? itemId}) => txs.add(TxDraft(
          type: TxType.expense, date: DateTime(2026, 12, 5), amount: amount, accountId: account,
          categoryId: category, eventId: eventId, eventItemId: itemId,
        ));

    test('spending in the category, or a subcategory, counts on the item without picking it', () async {
      final id = await events.add(draft());
      await events.saveItem(id, name: 'Food', amount: 5000, categoryId: food);
      await spendIn(1000, food, id);
      await spendIn(500, snacks, id);
      await spendIn(300, travel, id); // no item for this category
      await spendIn(200, null, id);
      final p = await progress(id);
      expect(p.items.single.spent, 1500);
      expect(p.unassigned, 500);
      expect(p.spent, 2000);
    });

    test('an item picked on the transaction wins over the category', () async {
      final id = await events.add(draft());
      await events.saveItem(id, name: 'Food', amount: 5000, categoryId: food);
      final custom = await events.saveItem(id, name: 'Cake', amount: 2000);
      await spendIn(700, food, id, itemId: custom);
      final p = await progress(id);
      expect(p.items.firstWhere((i) => i.item.id == custom).spent, 700);
      expect(p.items.firstWhere((i) => i.item.categoryId == food).spent, 0);
    });

    test('the most specific item wins when a category and its parent both have one', () async {
      final id = await events.add(draft());
      final parent = await events.saveItem(id, name: 'Food', amount: 5000, categoryId: food);
      final child = await events.saveItem(id, name: 'Snacks', amount: 1000, categoryId: snacks);
      await spendIn(400, snacks, id);
      await spendIn(600, food, id);
      final p = await progress(id);
      expect(p.items.firstWhere((i) => i.item.id == child).spent, 400);
      expect(p.items.firstWhere((i) => i.item.id == parent).spent, 600);
    });

    test('an item can be switched between a category and a custom item', () async {
      final id = await events.add(draft());
      final item = await events.saveItem(id, name: 'Food', amount: 5000, categoryId: food);
      await events.saveItem(id, itemId: item, name: 'Party food', amount: 6000);
      final i = (await events.watchAllItems().first).single;
      expect((i.name, i.amount, i.categoryId), ('Party food', 6000, null));
    });

    test('deleting the category keeps the item, as a custom item with its name', () async {
      final id = await events.add(draft());
      await events.saveItem(id, name: 'Travel2', amount: 5000, categoryId: travel);
      await DriftCategoryRepository(db).delete(travel);
      final i = (await events.watchAllItems().first).single;
      expect((i.name, i.categoryId), ('Travel2', null));
    });
  });
}
