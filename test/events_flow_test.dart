import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:wais/core/db/drift_repositories.dart';
import 'package:wais/core/db/repositories.dart';
import 'package:wais/core/db/tables.dart';

import 'helpers/app_harness.dart';

final now = DateTime.now();
DateTime day(int d) => DateTime(now.year, now.month, d);

/// An event over days 5-6 of the current month with a Venue item of 10,000.00, and two linked
/// expenses (one on the item) plus one ordinary expense.
Future<({int event, int wallet})> seedEvent(WidgetTester tester, Harness h, {bool exclude = false}) async {
  final ids = await seedAccounts(tester, h.db);
  final events = DriftEventRepository(h.db, h.files);
  final txs = DriftTransactionRepository(h.db, h.files);
  final id = await real(tester, () => events.add(EventDraft(name: 'Mia wedding', startDate: day(5), endDate: day(6), excludeFromMonthly: exclude)));
  final venue = await real(tester, () => events.saveItem(id, name: 'Venue', amount: 1000000));
  await real(tester, () => txs.add(TxDraft(type: TxType.expense, date: day(5), amount: 400000, accountId: ids.wallet, note: 'Deposit', eventId: id, eventItemId: venue)));
  await real(tester, () => txs.add(TxDraft(type: TxType.expense, date: day(6), amount: 25000, accountId: ids.wallet, note: 'Flowers', eventId: id)));
  await real(tester, () => txs.add(TxDraft(type: TxType.expense, date: day(7), amount: 9900, accountId: ids.wallet, note: 'Coffee')));
  await settle(tester);
  return (event: id, wallet: ids.wallet);
}

Future<void> openCalendar(WidgetTester tester) async {
  await tester.tap(find.widgetWithText(Tab, 'Calendar'));
  await settle(tester);
}

void main() {
  regressions();
  testWidgets('the calendar lists the event and the day panel shows it', (tester) async {
    final h = await bootApp(tester);
    await seedEvent(tester, h);
    await openCalendar(tester);
    expect(find.text('Events this month'), findsOneWidget);
    expect(find.text('Mia wedding'), findsOneWidget);
    await tester.tap(find.text('5').first);
    await settle(tester);
    expect(find.byTooltip('Close'), findsOneWidget);
    expect(find.text('Mia wedding'), findsNWidgets(2)); // under the grid and in the panel
    expect(find.text('Deposit'), findsOneWidget);
    await finish(tester);
  });

  testWidgets('the event screen shows progress, items and linked spending', (tester) async {
    final h = await bootApp(tester);
    final s = await seedEvent(tester, h);
    await openCalendar(tester);
    await tester.tap(find.text('Mia wedding'));
    await settle(tester);
    expect(find.text('Budget and spending'), findsOneWidget);
    expect(find.text('Venue'), findsOneWidget);
    expect(find.text('Uncategorized'), findsOneWidget); // Flowers has no category, so it sits outside the groups
    expect(find.text('Deposit'), findsOneWidget);
    expect(find.text('Flowers'), findsOneWidget);
    expect(find.text('Coffee'), findsNothing);
    expect(s.event, isPositive);
    await finish(tester);
  });

  testWidgets('delete event only keeps the transactions', (tester) async {
    final h = await bootApp(tester);
    await seedEvent(tester, h);
    await openCalendar(tester);
    await tester.tap(find.text('Mia wedding'));
    await settle(tester);
    await tester.tap(find.byTooltip('Delete event'));
    await settle(tester);
    await tester.tap(find.byKey(const Key('event-delete-keep')));
    await settle(tester);
    final txs = await real(tester, () => DriftTransactionRepository(h.db, h.files).watchAll().first);
    expect(txs.length, 3);
    expect(txs.every((t) => t.eventId == null), isTrue);
    expect(await real(tester, () => DriftEventRepository(h.db, h.files).watchAll().first), isEmpty);
    await finish(tester);
  });

  testWidgets('delete event and its transactions asks again, then removes both', (tester) async {
    final h = await bootApp(tester);
    await seedEvent(tester, h);
    await openCalendar(tester);
    await tester.tap(find.text('Mia wedding'));
    await settle(tester);
    await tester.tap(find.byTooltip('Delete event'));
    await settle(tester);
    await tester.tap(find.byKey(const Key('event-delete-all')));
    await settle(tester);
    expect(find.text('Delete event and its transactions?'), findsOneWidget);
    expect(find.text('2 transactions will be deleted for good.'), findsOneWidget);
    await tester.tap(find.widgetWithText(TextButton, 'Delete'));
    await settle(tester);
    final txs = await real(tester, () => DriftTransactionRepository(h.db, h.files).watchAll().first);
    expect(txs.map((t) => t.note), ['Coffee']);
    expect(await real(tester, () => DriftEventRepository(h.db, h.files).watchAll().first), isEmpty);
    await finish(tester);
  });

  testWidgets('delete transactions only keeps the event', (tester) async {
    final h = await bootApp(tester);
    await seedEvent(tester, h);
    await openCalendar(tester);
    await tester.tap(find.text('Mia wedding'));
    await settle(tester);
    await tester.tap(find.byTooltip('Delete event'));
    await settle(tester);
    await tester.tap(find.byKey(const Key('event-delete-transactions-only')));
    await settle(tester);
    await tester.tap(find.widgetWithText(TextButton, 'Delete'));
    await settle(tester);
    expect(find.text('Nothing spent on this event yet'), findsOneWidget);
    expect(find.text('Mia wedding'), findsWidgets); // still on its own screen
    final txs = await real(tester, () => DriftTransactionRepository(h.db, h.files).watchAll().first);
    expect(txs.map((t) => t.note), ['Coffee']);
    expect(await real(tester, () => DriftEventRepository(h.db, h.files).watchAllItems().first), hasLength(1));
    await finish(tester);
  });

  testWidgets('More lists the events and the form creates one and opens it', (tester) async {
    final h = await bootApp(tester);
    await seedEvent(tester, h);
    await tester.tap(find.text('More'));
    await settle(tester);
    await tester.tap(find.text('Event budgets'));
    await settle(tester);
    expect(find.text('Mia wedding'), findsOneWidget);
    await tester.tap(find.byTooltip('New event'));
    await settle(tester);
    await tester.enterText(find.byType(TextFormField).first, 'Trip to Cebu');
    await tester.tap(find.widgetWithText(FilledButton, 'Save'));
    await settle(tester);
    expect(find.text('Trip to Cebu'), findsOneWidget); // its own screen, ready for budget items
    expect(find.text('Budget and spending'), findsOneWidget);
    await finish(tester);
  });

  testWidgets('the transaction form links an expense to an event, with no separate item picker', (tester) async {
    final h = await bootApp(tester);
    final s = await seedEvent(tester, h);
    await openCalendar(tester);
    await tester.tap(find.text('Mia wedding'));
    await settle(tester);
    await tester.tap(find.byTooltip('Add'));
    await settle(tester);
    await tester.tap(find.byKey(const Key('event-add-expense')));
    await settle(tester);
    expect(find.text('Mia wedding'), findsWidgets); // pre-selected from the event screen
    expect(find.text('Budget item'), findsNothing); // the category decides, there is no second picker
    await tester.tap(find.text('Select account').first);
    await settle(tester);
    await tester.tap(find.text('Wallet').last);
    await settle(tester);
    await tester.enterText(find.byType(TextFormField).first, '500');
    await tester.tap(find.widgetWithText(FilledButton, 'Save'));
    await settle(tester);
    final txs = await real(tester, () => DriftTransactionRepository(h.db, h.files).watchAll().first);
    final added = txs.firstWhere((t) => t.amount == 50000);
    expect(added.eventId, s.event);
    expect(added.eventItemId, isNull);
    await finish(tester);
  });

  testWidgets('an event set to be left out is not counted in the monthly budget', (tester) async {
    final h = await bootApp(tester);
    await seedEvent(tester, h, exclude: true);
    await real(tester, () => DriftBudgetRepository(h.db).replaceAll(overall: 1000000, perCategory: {}));
    await tester.tap(find.text('Insights'));
    await settle(tester);
    await tester.tap(find.text('Budget'));
    await settle(tester);
    // Only the 99.00 coffee counts: 10,000.00 - 99.00 = 9,901.00 remaining.
    expect(find.textContaining('9,901.00'), findsOneWidget);
    await finish(tester);
  });

  testWidgets('an event that is not left out counts in the monthly budget', (tester) async {
    final h = await bootApp(tester);
    await seedEvent(tester, h);
    await real(tester, () => DriftBudgetRepository(h.db).replaceAll(overall: 1000000, perCategory: {}));
    await tester.tap(find.text('Insights'));
    await settle(tester);
    await tester.tap(find.text('Budget'));
    await settle(tester);
    // 10,000.00 - (4,000.00 + 250.00 + 99.00) = 5,651.00 remaining.
    expect(find.textContaining('5,651.00'), findsOneWidget);
    await finish(tester);
  });
}

void regressions() {
  testWidgets('spending is grouped under its category, and only uncategorized spending sits outside', (tester) async {
    final h = await bootApp(tester);
    final ids = await seedAccounts(tester, h.db);
    final food = await categoryId(tester, h.db, 'Food');
    final cats = DriftCategoryRepository(h.db);
    final snacks = await real(tester, () => cats.add(CategoryDraft(name: 'Snacks', type: TxType.expense, parentId: food)));
    final events = DriftEventRepository(h.db, h.files);
    final txs = DriftTransactionRepository(h.db, h.files);
    final id = await real(tester, () => events.add(EventDraft(name: 'Party', startDate: day(5), endDate: day(5))));
    await real(tester, () => txs.add(TxDraft(type: TxType.expense, date: day(5), amount: 30000, accountId: ids.wallet, categoryId: food, note: 'Cake', eventId: id)));
    await real(tester, () => txs.add(TxDraft(type: TxType.expense, date: day(5), amount: 5000, accountId: ids.wallet, categoryId: snacks, note: 'Chips', eventId: id)));
    await real(tester, () => txs.add(TxDraft(type: TxType.expense, date: day(5), amount: 2000, accountId: ids.wallet, note: 'Mystery', eventId: id)));
    await openCalendar(tester);
    await tester.tap(find.text('Party'));
    await settle(tester);
    expect(find.text('Food'), findsOneWidget); // a header for the category, even with no budget item for it
    expect(find.text('No budget set'), findsOneWidget);
    expect(find.text('Snacks'), findsOneWidget); // nested under Food
    expect(find.byIcon(Icons.subdirectory_arrow_right), findsOneWidget);
    expect(find.text('Uncategorized'), findsOneWidget); // only the uncategorized one is outside
    // Order on screen: Food, its Cake, Snacks, its Chips, then Uncategorized and Mystery.
    double y(String text) => tester.getTopLeft(find.text(text)).dy;
    expect(y('Food') < y('Cake') && y('Cake') < y('Snacks') && y('Snacks') < y('Chips') && y('Chips') < y('Uncategorized') && y('Uncategorized') < y('Mystery'), isTrue);
    await finish(tester);
  });


  testWidgets('the Budget view slides between Monthly and Events, and the period chips are gone there', (tester) async {
    final h = await bootApp(tester);
    await seedEvent(tester, h);
    await real(tester, () => DriftBudgetRepository(h.db).replaceAll(overall: 1000000, perCategory: {}));
    await tester.tap(find.text('Insights'));
    await settle(tester);
    expect(find.widgetWithText(Tab, 'Quarter'), findsOneWidget); // Week / Month / Quarter / Year on the chart view
    await tester.tap(find.text('Budget'));
    await settle(tester);
    expect(find.widgetWithText(Tab, 'Quarter'), findsNothing); // the period tabs give way to the budget kinds
    expect(find.widgetWithText(Tab, 'Monthly'), findsOneWidget);
    expect(find.text('Mia wedding'), findsNothing);
    await tester.fling(find.byType(TabBarView), const Offset(-400, 0), 1000); // swipe to the next page
    await settle(tester);
    expect(find.text('Mia wedding'), findsOneWidget);
    expect(find.text('Planned events this month'), findsOneWidget);
    expect(find.textContaining('₱4,250.00 spent of ₱10,000.00 planned'), findsOneWidget);
    await tester.fling(find.byType(TabBarView), const Offset(400, 0), 1000); // and back
    await settle(tester);
    expect(find.text('Mia wedding'), findsNothing);
    expect(find.textContaining('5,651.00'), findsOneWidget);
    await finish(tester);
  });

  testWidgets('the Events page invites you to plan one when the month has none', (tester) async {
    final h = await bootApp(tester);
    await seedAccounts(tester, h.db);
    await tester.tap(find.text('Insights'));
    await settle(tester);
    await tester.tap(find.text('Budget'));
    await settle(tester);
    await tester.tap(find.widgetWithText(Tab, 'Events'));
    await settle(tester);
    expect(find.textContaining('No events this month'), findsOneWidget);
    await tester.tap(find.text('New event')); // the button in the empty state
    await settle(tester);
    expect(find.text('Event name'), findsOneWidget);
    await finish(tester);
  });


  testWidgets('toggling Leave out of monthly budget in the edit form changes the Insights budget', (tester) async {
    final h = await bootApp(tester);
    await seedEvent(tester, h);
    await real(tester, () => DriftBudgetRepository(h.db).replaceAll(overall: 1000000, perCategory: {}));
    Future<void> showBudget() async {
      await tester.tap(find.text('Insights'));
      await settle(tester);
      await tester.tap(find.text('Budget'));
      await settle(tester);
    }

    await showBudget();
    expect(find.textContaining('5,651.00'), findsOneWidget); // event spending counts: 10,000 - 4,349
    expect(find.textContaining('is left out of this month'), findsNothing);
    expect(find.text('Mia wedding'), findsNothing); // events have their own page, not the monthly one
    await tester.tap(find.widgetWithText(Tab, 'Events'));
    await settle(tester);
    expect(find.text('Mia wedding'), findsOneWidget);
    expect(find.text('Counts in monthly budget'), findsOneWidget);
    await tester.tap(find.text('Journal'));
    await settle(tester);
    await openCalendar(tester);
    await tester.tap(find.text('Mia wedding'));
    await settle(tester);
    await tester.tap(find.byTooltip('Edit event'));
    await settle(tester);
    await tester.tap(find.byType(SwitchListTile));
    await settle(tester);
    await tester.tap(find.widgetWithText(FilledButton, 'Save'));
    await settle(tester);
    expect(tester.takeException(), isNull);
    await tester.tap(find.byType(BackButton)); // back from the event screen to the tabs
    await settle(tester);
    await showBudget();
    await tester.tap(find.widgetWithText(Tab, 'Monthly')); // Insights remembers the Events page from before
    await settle(tester);
    expect(find.textContaining('9,901.00'), findsOneWidget); // left out: only the 99.00 coffee counts
    expect(find.text('₱4,250.00 on events is left out of this month'), findsOneWidget);
    await tester.tap(find.widgetWithText(Tab, 'Events'));
    await settle(tester);
    expect(find.text('Not in monthly budget'), findsOneWidget);
    await finish(tester);
  });


  testWidgets('a category can only have one budget item in an event', (tester) async {
    final h = await bootApp(tester);
    await seedAccounts(tester, h.db);
    final food = await categoryId(tester, h.db, 'Food');
    final events = DriftEventRepository(h.db, h.files);
    final id = await real(tester, () => events.add(EventDraft(name: 'Party', startDate: day(5), endDate: day(5))));
    await real(tester, () => events.saveItem(id, name: 'Food', amount: 100000, categoryId: food));
    await openCalendar(tester);
    await tester.tap(find.text('Party'));
    await settle(tester);
    await tester.tap(find.byTooltip('Add'));
    await settle(tester);
    await tester.tap(find.byKey(const Key('event-add-item')));
    await settle(tester);
    await tester.tap(find.byKey(const Key('event-item-category')));
    await settle(tester);
    await tester.tap(find.text('Food').last);
    await settle(tester);
    await tester.enterText(find.byType(TextFormField).last, '500');
    await tester.tap(find.widgetWithText(FilledButton, 'Save'));
    await settle(tester);
    expect(find.text('This category already has a budget item'), findsOneWidget);
    expect(await real(tester, () => events.watchAllItems().first), hasLength(1));
    await finish(tester);
  });


  testWidgets('a budget item can be a category, and spending in it counts without picking an item', (tester) async {
    final h = await bootApp(tester);
    final ids = await seedAccounts(tester, h.db);
    final food = await categoryId(tester, h.db, 'Food');
    final events = DriftEventRepository(h.db, h.files);
    final id = await real(tester, () => events.add(EventDraft(name: 'Party', startDate: day(5), endDate: day(5))));
    await openCalendar(tester);
    await tester.tap(find.text('Party'));
    await settle(tester);
    await tester.tap(find.byTooltip('Add'));
    await settle(tester);
    await tester.tap(find.byKey(const Key('event-add-item')));
    await settle(tester);
    await tester.tap(find.byKey(const Key('event-item-category')));
    await settle(tester);
    await tester.tap(find.text('Food').last);
    await settle(tester);
    expect(find.text('Spending in this category on the event counts here automatically.'), findsOneWidget);
    await tester.enterText(find.byType(TextFormField).last, '2000');
    await tester.tap(find.widgetWithText(FilledButton, 'Save'));
    await settle(tester);
    expect(tester.takeException(), isNull);
    final item = (await real(tester, () => events.watchAllItems().first)).single;
    expect((item.name, item.categoryId, item.amount), ('Food', food, 200000)); // name came from the category
    await real(tester, () => DriftTransactionRepository(h.db, h.files).add(TxDraft(
          type: TxType.expense, date: day(5), amount: 50000, accountId: ids.wallet, categoryId: food, eventId: id)));
    await settle(tester);
    expect(find.text('₱500.00 of ₱2,000.00'), findsNWidgets(2)); // the event total and the Food item
    expect(find.text('Not in a budget item'), findsNothing);
    await finish(tester);
  });

  testWidgets('the floating button adds an event on Calendar and a transaction elsewhere', (tester) async {
    final h = await bootApp(tester);
    await seedAccounts(tester, h.db);
    expect(find.byTooltip('New transaction'), findsOneWidget);
    expect(find.byTooltip('New event'), findsNothing);
    await openCalendar(tester);
    expect(find.byTooltip('New event'), findsOneWidget);
    expect(find.byTooltip('New transaction'), findsNothing);
    expect(find.text('New event'), findsNothing); // no second, in-page button
    await tester.tap(find.widgetWithText(Tab, 'Days'));
    await settle(tester);
    expect(find.byTooltip('New transaction'), findsOneWidget);
    await finish(tester);
  });

  testWidgets('the + button on an event adds a budget item, and there is no in-page Add', (tester) async {
    final h = await bootApp(tester);
    await seedEvent(tester, h);
    await openCalendar(tester);
    await tester.tap(find.text('Mia wedding'));
    await settle(tester);
    expect(find.widgetWithText(TextButton, 'Add'), findsNothing);
    await tester.tap(find.byTooltip('Add'));
    await settle(tester);
    await tester.tap(find.byKey(const Key('event-add-item')));
    await settle(tester);
    expect(find.widgetWithText(TextFormField, 'Item (e.g. Venue)'), findsNothing); // no typed names
    await tester.enterText(find.byType(TextFormField).last, '3000');
    await tester.tap(find.widgetWithText(FilledButton, 'Save')); // no category yet
    await settle(tester);
    expect(find.text('Choose a category'), findsWidgets);
    await tester.tap(find.byKey(const Key('event-item-category')));
    await settle(tester);
    await tester.tap(find.text('Food').last);
    await settle(tester);
    await tester.tap(find.widgetWithText(FilledButton, 'Save'));
    await settle(tester);
    expect(tester.takeException(), isNull);
    expect(find.text('Food'), findsOneWidget);
    await finish(tester);
    expect(tester.takeException(), isNull);
  });

  testWidgets('a new event takes an expense with no budget items, and going back is clean', (tester) async {
    final h = await bootApp(tester);
    await seedAccounts(tester, h.db);
    await openCalendar(tester);
    await tester.tap(find.byTooltip('New event')); // the floating button on the Calendar tab
    await settle(tester);
    await tester.enterText(find.byType(TextFormField).first, 'Birthday');
    await tester.tap(find.widgetWithText(FilledButton, 'Save'));
    await settle(tester);
    await tester.tap(find.byTooltip('Add'));
    await settle(tester);
    await tester.tap(find.byKey(const Key('event-add-expense')));
    await settle(tester);
    await tester.tap(find.text('Select account').first);
    await settle(tester);
    await tester.tap(find.text('Wallet').last);
    await settle(tester);
    await tester.enterText(find.byType(TextFormField).first, '250');
    await tester.tap(find.widgetWithText(FilledButton, 'Save'));
    await settle(tester);
    expect(tester.takeException(), isNull);
    expect(find.text('Budget and spending'), findsOneWidget);
    await tester.tap(find.byType(BackButton));
    await settle(tester);
    expect(tester.takeException(), isNull);
    await finish(tester);
    expect(tester.takeException(), isNull);
  });

  testWidgets('a linked transaction can be re-linked and deleted from the event screen', (tester) async {
    final h = await bootApp(tester);
    await seedEvent(tester, h);
    await openCalendar(tester);
    await tester.tap(find.text('Mia wedding'));
    await settle(tester);
    await tester.tap(find.text('Deposit'));
    await settle(tester);
    expect(tester.takeException(), isNull);
    await tester.tap(find.text('Mia wedding')); // the Event field
    await settle(tester);
    await tester.tap(find.text('No event'));
    await settle(tester);
    await tester.tap(find.widgetWithText(FilledButton, 'Save'));
    await settle(tester);
    expect(tester.takeException(), isNull);
    await tester.tap(find.text('Flowers'));
    await settle(tester);
    await tester.tap(find.byTooltip('Delete'));
    await settle(tester);
    await tester.tap(find.widgetWithText(TextButton, 'Delete'));
    await settle(tester);
    expect(tester.takeException(), isNull);
    await finish(tester);
    expect(tester.takeException(), isNull);
  });

  testWidgets('tapping an event inside the day panel opens it without errors', (tester) async {
    final h = await bootApp(tester);
    await seedEvent(tester, h);
    await openCalendar(tester);
    await tester.tap(find.text('5').first);
    await settle(tester);
    await tester.tap(find.text('Mia wedding').last); // the one inside the panel
    await settle(tester);
    expect(tester.takeException(), isNull);
    expect(find.text('Budget and spending'), findsOneWidget);
    await finish(tester);
  });
}
