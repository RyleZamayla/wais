import 'package:wais/core/db/drift_repositories.dart';
import 'package:wais/core/db/repositories.dart';
import 'package:wais/core/db/tables.dart';
import 'package:wais/features/transactions/transaction_widgets.dart';
import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/intl.dart';

import 'helpers/app_harness.dart';

final now = DateTime.now();
DateTime day(int d) => DateTime(now.year, now.month, d);
String get monthLabel => DateFormat.yMMM('en').format(DateTime(now.year, now.month));

/// Current month, expenses 1,015.00 in total:
///   Food 600.00 "Lunch" (day 2) + Dining out, a Food subcategory, 200.00 "Lunch" (day 3) -> Food 800.00
///   Bills 150.00 "Internet", no category 50.00 (no note), and a transfer with a 15.00 fee.
/// Income: Salary 35,000.00 "Monthly pay".
Future<Harness> seedStats(WidgetTester tester, {bool budgets = false}) async {
  final h = await bootApp(tester);
  final ids = await seedAccounts(tester, h.db);
  final food = await categoryId(tester, h.db, 'Food');
  final bills = await categoryId(tester, h.db, 'Bills');
  final salary = await categoryId(tester, h.db, 'Salary');
  final dining = await real(tester, () => DriftCategoryRepository(h.db).add(CategoryDraft(name: 'Dining out', type: TxType.expense, parentId: food)));
  final repo = DriftTransactionRepository(h.db, h.files);
  Future<void> add(TxDraft d) => real(tester, () => repo.add(d));
  await add(TxDraft(type: TxType.expense, date: day(2), amount: 60000, accountId: ids.wallet, categoryId: food, note: 'Lunch'));
  await add(TxDraft(type: TxType.expense, date: day(3), amount: 20000, accountId: ids.wallet, categoryId: dining, note: 'Lunch'));
  await add(TxDraft(type: TxType.expense, date: day(3), amount: 15000, accountId: ids.bank, categoryId: bills, note: 'Internet'));
  await add(TxDraft(type: TxType.expense, date: day(4), amount: 5000, accountId: ids.wallet));
  await add(TxDraft(type: TxType.transfer, date: day(4), amount: 200000, accountId: ids.bank, toAccountId: ids.wallet, feeMinor: 1500, note: 'Top up'));
  await add(TxDraft(type: TxType.income, date: day(1), amount: 3500000, accountId: ids.bank, categoryId: salary, note: 'Monthly pay'));
  if (budgets) {
    // Overall 10,000.00; Food 1,000.00; Bills 100.00 (which is over).
    await real(tester, () => DriftBudgetRepository(h.db).replaceAll(overall: 1000000, perCategory: {food: 100000, bills: 10000}));
  }
  await settle(tester);
  await tester.tap(find.text('Insights'));
  await settle(tester);
  return h;
}

Finder segment(String label) => find.descendant(of: find.byWidgetPredicate((w) => w is SegmentedButton), matching: find.text(label));

Rect tabsRect(WidgetTester tester) => tester.getRect(find.byWidgetPredicate((w) => w is SegmentedButton).first);

Future<void> pickPeriod(WidgetTester tester, String name) async {
  await tester.tap(find.widgetWithText(Tab, name));
  await settle(tester);
}

double top(WidgetTester tester, String text) => tester.getTopLeft(find.text(text)).dy;

void main() {
  group('Stats chart', () {
    testWidgets('a donut and the categories ranked, with subcategories rolled up and fees as their own slice', (tester) async {
      await seedStats(tester);
      expect(find.text('₱1,015.00'), findsWidgets); // the Expense tab total, and the donut centre
      expect(find.text('₱35,000.00'), findsOneWidget); // the Income tab total

      final pie = tester.widget<PieChart>(find.byType(PieChart));
      expect(pie.data.sections.map((s) => s.value), [80000, 15000, 5000, 1500]);

      // Ranked list: share, name and amount, biggest first
      for (final name in ['Food', 'Bills', 'Uncategorised', 'Transfer fees']) {
        expect(find.text(name), findsOneWidget);
      }
      expect(top(tester, 'Food'), lessThan(top(tester, 'Bills')));
      expect(top(tester, 'Bills'), lessThan(top(tester, 'Uncategorised')));
      expect(top(tester, 'Uncategorised'), lessThan(top(tester, 'Transfer fees')));
      for (final badge in ['79%', '15%', '5%', '1%']) {
        expect(find.text(badge), findsOneWidget);
      }
      expect(find.text('₱800.00'), findsOneWidget); // Food = 600.00 + the 200.00 in its subcategory
      expect(find.text('Dining out'), findsNothing); // rolled up into Food
      await finish(tester);
    });

    testWidgets('swiping the chart moves between Expense and Income', (tester) async {
      await seedStats(tester);
      expect(find.text('Food'), findsOneWidget);
      await tester.fling(find.text('Food'), const Offset(500, 0), 1500); // swipe right: Income is on the left
      await settle(tester);
      expect(find.text('Salary'), findsOneWidget);
      expect(find.text('Food'), findsNothing);
      await tester.fling(find.text('Salary'), const Offset(-500, 0), 1500);
      await settle(tester);
      expect(find.text('Food'), findsOneWidget);
      await finish(tester);
    });

    testWidgets('tapping a slice of the donut opens that category', (tester) async {
      await seedStats(tester);
      final pie = tester.getRect(find.byType(PieChart));
      // The first slice (Food, 79%) starts at 3 o'clock and runs clockwise, so the bottom of the ring is inside it.
      await tester.tapAt(Offset(pie.center.dx, pie.center.dy + 97));
      await settle(tester);
      expect(find.text('2 transactions'), findsOneWidget);
      expect(find.text('₱800.00'), findsOneWidget);
      await finish(tester);
    });

    testWidgets('the Income tab shows income categories', (tester) async {
      await seedStats(tester);
      await tester.tap(find.text('₱35,000.00'));
      await settle(tester);
      final pie = tester.widget<PieChart>(find.byType(PieChart));
      expect(pie.data.sections.map((s) => s.value), [3500000]);
      expect(find.text('Salary'), findsOneWidget);
      expect(find.text('100%'), findsOneWidget);
      expect(find.text('Food'), findsNothing);
      await finish(tester);
    });

    testWidgets('tapping a category lists its transactions, and each one opens for editing', (tester) async {
      await seedStats(tester);
      await tester.tap(find.text('Food'));
      await settle(tester);

      expect(find.text('₱800.00'), findsOneWidget); // the category total
      expect(find.text('2 transactions'), findsOneWidget);
      expect(find.text('Lunch'), findsNWidgets(2)); // the Food one and the Dining out one
      expect(find.text('Internet'), findsNothing);

      await tester.tap(find.text('Lunch').first);
      await settle(tester);
      expect(find.text('Edit transaction'), findsOneWidget);
      await tester.tap(find.byTooltip('Back'));
      await settle(tester);
      expect(find.text('2 transactions'), findsOneWidget);
      await finish(tester);
    });

    testWidgets('the Transfer fees slice lists the transfer and counts only its fee', (tester) async {
      await seedStats(tester);
      await tester.tap(find.text('Transfer fees'));
      await settle(tester);
      expect(find.text('₱15.00'), findsOneWidget); // the total is the fee, not the 2,000.00 moved
      expect(find.text('1 transaction'), findsOneWidget);
      expect(find.text('Top up'), findsOneWidget);
      await finish(tester);
    });

    testWidgets('an empty period says so', (tester) async {
      await seedStats(tester);
      await tester.tap(find.byTooltip('Previous'));
      await settle(tester);
      expect(find.text('No transactions in this period.'), findsOneWidget);
      expect(find.byType(PieChart), findsNothing);
      await finish(tester);
    });

    testWidgets('Stats ignore the Trans filter', (tester) async {
      await seedStats(tester);
      await tester.tap(find.descendant(of: find.byType(NavigationBar), matching: find.text('Journal'))); // the Journal tab
      await settle(tester);
      await tester.tap(find.byTooltip('Filter'));
      await settle(tester);
      await tester.tap(find.widgetWithText(Tab, 'Expense'));
      await settle(tester);
      await tester.tap(find.widgetWithText(CheckboxListTile, 'Bills'));
      await settle(tester);
      await tester.tap(find.text('Apply'));
      await settle(tester);
      await tester.tap(find.text('Insights'));
      await settle(tester);
      expect(find.text('Bills'), findsOneWidget); // still counted
      expect(find.text('₱1,015.00'), findsWidgets);
      await finish(tester);
    });
  });

  group('periods', () {
    testWidgets('month, quarter, year and week labels, and moving between them', (tester) async {
      await seedStats(tester);
      expect(find.text(monthLabel), findsOneWidget);

      await pickPeriod(tester, 'Quarter');
      expect(find.text('Q${(now.month - 1) ~/ 3 + 1} ${now.year}'), findsOneWidget);
      expect(find.text('₱1,015.00'), findsWidgets); // the whole quarter includes this month

      await pickPeriod(tester, 'Year');
      expect(find.text('${now.year}'), findsOneWidget);
      await tester.tap(find.byTooltip('Previous'));
      await settle(tester);
      expect(find.text('${now.year - 1}'), findsOneWidget);
      expect(find.text('No transactions in this period.'), findsOneWidget);
      await tester.tap(find.byTooltip('Next'));
      await settle(tester);
      expect(find.text('${now.year}'), findsOneWidget);

      await tester.tap(find.byTooltip('Go to this month')); // back to today, then the week it falls in
      await settle(tester);
      await pickPeriod(tester, 'Week');
      final start = now.subtract(Duration(days: now.weekday % 7));
      final end = start.add(const Duration(days: 6));
      final md = DateFormat.MMMd('en');
      expect(find.text('${md.format(start)} – ${md.format(end)}, ${end.year}'), findsOneWidget);
      await finish(tester);
    });

    testWidgets('tapping the label comes back to the present', (tester) async {
      await seedStats(tester);
      await tester.tap(find.byTooltip('Previous'));
      await tester.tap(find.byTooltip('Previous'));
      await settle(tester);
      expect(find.text(monthLabel), findsNothing);
      await tester.tap(find.byTooltip('Go to this month'));
      await settle(tester);
      expect(find.text(monthLabel), findsOneWidget);
      await finish(tester);
    });
  });

  group('Budget', () {
    testWidgets('without a budget it says so and offers Budget Setting', (tester) async {
      await seedStats(tester);
      await tester.tap(find.text('Budget'));
      await settle(tester);
      expect(find.text('No budget set'), findsOneWidget);
      await tester.tap(find.text('Budgets'));
      await settle(tester);
      expect(find.text('Overall monthly budget'), findsOneWidget);
      await finish(tester);
    });

    testWidgets('remaining budget, a Today marker, and each category against its budget', (tester) async {
      await seedStats(tester, budgets: true);
      await tester.tap(find.text('Budget'));
      await settle(tester);

      expect(find.text('Remaining (monthly)'), findsOneWidget);
      expect(find.text('₱8,985.00'), findsOneWidget); // 10,000.00 - 1,015.00 (the fee counts)
      expect(find.text('Spent ₱1,015.00'), findsOneWidget);
      expect(find.text('Total budget ₱10,000.00'), findsOneWidget);
      expect(find.text('Today'), findsOneWidget);

      expect(find.text('₱800.00 of ₱1,000.00'), findsOneWidget); // Food includes its subcategory
      expect(find.text('Remaining ₱200.00'), findsOneWidget);
      expect(find.text('₱150.00 of ₱100.00'), findsOneWidget); // Bills
      expect(find.text('Over budget ₱50.00'), findsOneWidget);
      expect(find.text('Not budgeted'), findsOneWidget);
      expect(find.text('₱65.00'), findsOneWidget); // uncategorised 50.00 + transfer fee 15.00
      // Budgeting is monthly, so the period chips give way to the two kinds of budget.
      expect(find.widgetWithText(Tab, 'Week'), findsNothing);
      expect(find.widgetWithText(Tab, 'Monthly'), findsOneWidget);
      expect(find.widgetWithText(Tab, 'Events'), findsOneWidget);
      await finish(tester);
    });

    testWidgets('it always shows a month, even if the Stats period is a year', (tester) async {
      await seedStats(tester, budgets: true);
      await pickPeriod(tester, 'Year');
      expect(find.text('${now.year}'), findsOneWidget);
      await tester.tap(find.text('Budget'));
      await settle(tester);
      expect(find.text(monthLabel), findsOneWidget);
      expect(find.text('₱8,985.00'), findsOneWidget);
      await tester.tap(find.byTooltip('Previous')); // moves by a month
      await settle(tester);
      expect(find.text('₱10,000.00'), findsWidgets); // nothing spent last month: the whole budget remains
      await finish(tester);
    });

    testWidgets('a month without a Today marker is not the current one', (tester) async {
      await seedStats(tester, budgets: true);
      await tester.tap(find.text('Budget'));
      await settle(tester);
      await tester.tap(find.byTooltip('Previous'));
      await settle(tester);
      expect(find.text('Today'), findsNothing);
      await finish(tester);
    });
  });

  group('Note', () {
    testWidgets('transactions grouped by note with count and total, biggest first', (tester) async {
      await seedStats(tester);
      await tester.tap(find.text('Notes'));
      await settle(tester);

      expect(find.text('Lunch'), findsOneWidget);
      expect(find.text('₱800.00'), findsOneWidget); // two "Lunch" transactions
      expect(find.text('2'), findsOneWidget); // their count
      expect(find.text('Internet'), findsOneWidget);
      expect(find.text('(no note)'), findsOneWidget);
      expect(find.text('Top up'), findsNothing); // transfers are not expenses
      expect(top(tester, 'Lunch'), lessThan(top(tester, 'Internet')));
      expect(top(tester, 'Internet'), lessThan(top(tester, '(no note)')));
      await finish(tester);
    });

    testWidgets('sorting by amount, count and name, and reversing', (tester) async {
      await seedStats(tester);
      await tester.tap(find.text('Notes'));
      await settle(tester);

      expect(find.text('Sort by'), findsOneWidget);
      expect(find.byIcon(Icons.arrow_downward), findsOneWidget); // amount starts with the biggest first
      await tester.tap(find.text('Amount')); // tapping the chosen one flips it: smallest first
      await settle(tester);
      expect(find.byIcon(Icons.arrow_upward), findsOneWidget);
      expect(top(tester, '(no note)'), lessThan(top(tester, 'Internet')));
      expect(top(tester, 'Internet'), lessThan(top(tester, 'Lunch')));

      await tester.tap(find.text('Name')); // ascending by name now: "(no note)" has an empty name
      await settle(tester);
      expect(top(tester, '(no note)'), lessThan(top(tester, 'Internet')));
      expect(top(tester, 'Internet'), lessThan(top(tester, 'Lunch')));

      expect(find.text('A–Z'), findsOneWidget); // names start A to Z, and say so
      await tester.tap(find.text('Name')); // flip: Z to A
      await settle(tester);
      expect(find.text('Z–A'), findsOneWidget);
      expect(top(tester, 'Lunch'), lessThan(top(tester, 'Internet')));

      await tester.tap(find.text('Count'));
      await settle(tester);
      expect(find.byIcon(Icons.arrow_downward), findsOneWidget); // switching to a number goes back to biggest first
      expect(top(tester, 'Lunch'), lessThan(top(tester, 'Internet'))); // 2 beats 1
      await finish(tester);
    });

    testWidgets('swiping the notes moves between Expense and Income, and the sort choice stays', (tester) async {
      await seedStats(tester);
      await tester.tap(find.text('Notes'));
      await settle(tester);
      await tester.tap(find.text('Count'));
      await settle(tester);
      await tester.fling(find.text('Lunch'), const Offset(500, 0), 1500);
      await settle(tester);
      expect(find.text('Monthly pay'), findsOneWidget);
      expect(find.text('Lunch'), findsNothing);
      expect(find.byIcon(Icons.arrow_downward), findsOneWidget); // still sorting by Count
      await finish(tester);
    });

    testWidgets('the sort bar stays on screen while the notes scroll', (tester) async {
      await seedStats(tester);
      await tester.tap(find.text('Notes'));
      await settle(tester);
      final before = tester.getTopLeft(find.text('Sort by'));
      await tester.drag(find.text('Lunch'), const Offset(0, -300));
      await settle(tester);
      expect(tester.getTopLeft(find.text('Sort by')), before);
      await finish(tester);
    });

    testWidgets('tapping a note lists its transactions', (tester) async {
      await seedStats(tester);
      await tester.tap(find.text('Notes'));
      await settle(tester);
      await tester.tap(find.text('Lunch'));
      await settle(tester);
      expect(find.text('₱800.00'), findsOneWidget);
      expect(find.text('2 transactions'), findsOneWidget);
      await tester.tap(find.descendant(of: find.byType(TransactionTile), matching: find.text('Lunch')).first);
      await settle(tester);
      expect(find.text('Edit transaction'), findsOneWidget);
      await finish(tester);
    });

    testWidgets('the Income tab groups income notes', (tester) async {
      await seedStats(tester);
      await tester.tap(find.text('Notes'));
      await settle(tester);
      await tester.tap(find.text('₱35,000.00').first);
      await settle(tester);
      expect(find.text('Monthly pay'), findsOneWidget);
      expect(find.text('Lunch'), findsNothing);
      await finish(tester);
    });

    testWidgets('switching between Stats, Budget and Note keeps the chosen period', (tester) async {
      await seedStats(tester);
      await tester.tap(find.byTooltip('Previous'));
      await settle(tester);
      final label = DateFormat.yMMM('en').format(DateTime(now.year, now.month - 1));
      expect(find.text(label), findsOneWidget);
      await tester.tap(find.text('Notes'));
      await settle(tester);
      expect(find.text(label), findsOneWidget);
      await tester.tap(segment('Chart'));
      await settle(tester);
      expect(find.text(label), findsOneWidget);
      await finish(tester);
    });
  });

  group('Budgets', () {
    Future<void> open(WidgetTester tester) async {
      await tester.tap(find.text('Budget'));
      await settle(tester);
      await tester.tap(find.text('Budgets'));
      await settle(tester);
    }

    testWidgets('shows the current budgets and lists the top-level expense categories', (tester) async {
      await seedStats(tester, budgets: true);
      await open(tester);
      expect(tester.widget<TextFormField>(find.widgetWithText(TextFormField, 'Overall monthly budget')).controller!.text, '10,000.00');
      expect(tester.widget<TextFormField>(find.widgetWithText(TextFormField, 'Food')).controller!.text, '1,000.00');
      expect(tester.widget<TextFormField>(find.widgetWithText(TextFormField, 'Bills')).controller!.text, '100.00');
      expect(find.widgetWithText(TextFormField, 'Transport'), findsOneWidget);
      expect(tester.widget<TextFormField>(find.widgetWithText(TextFormField, 'Transport')).controller!.text, '');
      expect(find.widgetWithText(TextFormField, 'Dining out'), findsNothing); // a subcategory: covered by Food
      expect(find.widgetWithText(TextFormField, 'Salary'), findsNothing); // an income category
      await finish(tester);
    });

    testWidgets('amounts get thousands separators as they are typed, and save as the plain number', (tester) async {
      final h = await seedStats(tester, budgets: true);
      await open(tester);
      final overall = find.widgetWithText(TextFormField, 'Overall monthly budget');
      await tester.enterText(overall, '45000');
      expect(tester.widget<TextFormField>(overall).controller!.text, '45,000');
      await tester.scrollUntilVisible(find.text('Save'), 200, scrollable: find.byType(Scrollable).first);
      await tester.tap(find.text('Save'));
      await settle(tester);
      final saved = await real(tester, () => DriftBudgetRepository(h.db).watchAll().first);
      expect(saved.any((b) => b.categoryId == null && b.amount == 4500000), isTrue);
      await finish(tester);
    });

    testWidgets('saving updates the Budget view; emptying a field removes that budget', (tester) async {
      final h = await seedStats(tester, budgets: true);
      await open(tester);
      await tester.enterText(find.widgetWithText(TextFormField, 'Overall monthly budget'), '20000');
      await tester.enterText(find.widgetWithText(TextFormField, 'Bills'), '');
      await tester.enterText(find.widgetWithText(TextFormField, 'Transport'), '500.5');
      await tester.scrollUntilVisible(find.text('Save'), 200, scrollable: find.byType(Scrollable).first);
      await tester.tap(find.text('Save'));
      await settle(tester);

      expect(find.text('Budget saved'), findsOneWidget);
      expect(find.text('₱18,985.00'), findsOneWidget); // 20,000.00 - 1,015.00
      expect(find.text('₱150.00 of ₱100.00'), findsNothing); // Bills no longer has a budget
      expect(find.text('₱0.00 of ₱500.50'), findsOneWidget); // Transport is new
      final stored = await real(tester, () => DriftBudgetRepository(h.db).watchAll().first);
      expect(stored.length, 3); // overall, Food, Transport
      await finish(tester);
    });

    testWidgets('a lone decimal point is rejected and nothing is saved', (tester) async {
      final h = await seedStats(tester, budgets: true);
      await open(tester);
      await tester.enterText(find.widgetWithText(TextFormField, 'Overall monthly budget'), '.');
      await tester.scrollUntilVisible(find.text('Save'), 200, scrollable: find.byType(Scrollable).first);
      await tester.tap(find.text('Save'));
      await settle(tester);
      expect(find.text('Enter a valid amount'), findsOneWidget);
      final stored = await real(tester, () => DriftBudgetRepository(h.db).watchAll().first);
      expect(stored.firstWhere((b) => b.categoryId == null).amount, 1000000);
      await finish(tester);
    });

    testWidgets('it can also be reached from More, and category budgets alone make up the total', (tester) async {
      final h = await bootApp(tester);
      final food = await categoryId(tester, h.db, 'Food');
      await tester.tap(find.text('More'));
      await settle(tester);
      await tester.tap(find.text('Budgets'));
      await settle(tester);
      await tester.enterText(find.widgetWithText(TextFormField, 'Food'), '300');
      await tester.scrollUntilVisible(find.text('Save'), 200, scrollable: find.byType(Scrollable).first);
      await tester.tap(find.text('Save'));
      await settle(tester);
      final stored = await real(tester, () => DriftBudgetRepository(h.db).watchAll().first);
      expect(stored.map((b) => (b.categoryId, b.amount)), [(food, 30000)]);
      await finish(tester);
    });
  });

  testWidgets('the Chart / Budget / Notes tabs stay exactly where they are on every view', (tester) async {
    await seedStats(tester, budgets: true);
    final chart = tabsRect(tester);
    await tester.tap(find.text('Budget'));
    await settle(tester);
    expect(tabsRect(tester), chart);
    await tester.tap(find.text('Notes'));
    await settle(tester);
    expect(tabsRect(tester), chart);
    await pickPeriod(tester, 'Year');
    expect(tabsRect(tester), chart);
    await finish(tester);
  });
}
