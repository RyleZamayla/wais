import 'package:wais/core/db/database.dart';
import 'package:wais/core/db/drift_repositories.dart';
import 'package:wais/core/db/repositories.dart';
import 'package:wais/core/db/tables.dart';
import 'package:wais/core/utils/period.dart';
import 'package:wais/features/transactions/transaction_widgets.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/intl.dart';

import 'helpers/app_harness.dart';

/// The month the app opens on: the current calendar month.
final now = DateTime.now();
DateTime day(int d) => DateTime(now.year, now.month, d);

/// Two accounts and four transactions in the current month:
///   day 2: income  35,000.00 "Monthly pay" (Bank, Salary)    day 2: expense 350.00 "Lunch" (Wallet, Food)
///   day 3: expense 1,200.00 "Internet" (Bank, Bills, with a description)
///   day 3: transfer 2,000.00 "Top up" Bank -> Wallet, fee 15.00
/// Month totals: income 35,000.00, expense 1,565.00 (1,550.00 plus the 15.00 transfer fee), net 33,435.00.
Future<({int wallet, int bank})> seedMonth(WidgetTester tester, Harness h) async {
  final ids = await seedAccounts(tester, h.db);
  final salary = await categoryId(tester, h.db, 'Salary');
  final food = await categoryId(tester, h.db, 'Food');
  final bills = await categoryId(tester, h.db, 'Bills');
  final repo = DriftTransactionRepository(h.db, h.files);
  await real(tester, () => repo.add(TxDraft(type: TxType.income, date: day(2), amount: 3500000, accountId: ids.bank, categoryId: salary, note: 'Monthly pay')));
  await real(tester, () => repo.add(TxDraft(type: TxType.expense, date: day(2), amount: 35000, accountId: ids.wallet, categoryId: food, note: 'Lunch')));
  await real(tester, () => repo.add(TxDraft(
      type: TxType.expense, date: day(3), amount: 120000, accountId: ids.bank, categoryId: bills, note: 'Internet', description: 'Fibre plan, paid early')));
  await real(tester, () => repo.add(TxDraft(
      type: TxType.transfer, date: day(3), amount: 200000, accountId: ids.bank, toAccountId: ids.wallet, feeMinor: 1500, note: 'Top up')));
  await settle(tester);
  return ids;
}

/// A month of the same year other than the current one (January, or February in January).
int get otherMonth => now.month == 1 ? 2 : 1;

/// One extra expense (777.00, "Old bill") on day 5 of [otherMonth].
Future<void> seedOtherMonth(WidgetTester tester, Harness h, int accountId) async {
  final repo = DriftTransactionRepository(h.db, h.files);
  await real(tester, () => repo.add(TxDraft(
      type: TxType.expense, date: DateTime(now.year, otherMonth, 5), amount: 77700, accountId: accountId, note: 'Old bill')));
  await settle(tester);
}

Future<void> openTab(WidgetTester tester, String name) async {
  await tester.tap(find.widgetWithText(Tab, name));
  await settle(tester);
}

String monthLabel(DateTime d) => DateFormat.yMMM('en').format(d);

void main() {
  group('Daily', () {
    testWidgets('groups the month by day, with totals and a row per transaction', (tester) async {
      final h = await bootApp(tester);
      await seedMonth(tester, h);

      // No period totals card on this tab: the days carry their own totals
      expect(find.text('35,000.00'), findsNothing);
      expect(find.text('33,435.00'), findsNothing);

      // Day headers: day number and that day's income / expense
      expect(find.text('2'), findsOneWidget);
      expect(find.text('3'), findsOneWidget);
      expect(find.text('₱35,000.00'), findsWidgets);
      expect(find.text('₱1,215.00'), findsOneWidget); // day 3 expense: Internet 1,200.00 + transfer fee 15.00

      // One row per transaction; the note is the title, the transfer shows its fee
      for (final note in ['Monthly pay', 'Lunch', 'Internet', 'Top up']) {
        expect(find.text(note), findsOneWidget);
      }
      expect(find.textContaining('Fee ₱15.00'), findsOneWidget);
      expect(find.textContaining('Bank → Wallet'), findsOneWidget);
      await finish(tester);
    });

    testWidgets('tapping a row opens it for editing', (tester) async {
      final h = await bootApp(tester);
      await seedMonth(tester, h);
      await tester.tap(find.text('Lunch'));
      await settle(tester);
      expect(find.text('Edit transaction'), findsOneWidget);
      await finish(tester);
    });

    testWidgets('an empty month says so', (tester) async {
      await bootApp(tester);
      expect(find.text('No transactions in this period.'), findsOneWidget);
      await finish(tester);
    });
  });

  group('period navigation', () {
    testWidgets('previous, next and tapping the label to come back', (tester) async {
      final h = await bootApp(tester);
      await seedMonth(tester, h);
      final thisMonth = DateTime(now.year, now.month);
      expect(find.text(monthLabel(thisMonth)), findsOneWidget);

      await tester.tap(find.byTooltip('Previous'));
      await settle(tester);
      expect(find.text(monthLabel(DateTime(now.year, now.month - 1))), findsOneWidget);
      expect(find.text('Lunch'), findsNothing);
      expect(find.text('No transactions in this period.'), findsOneWidget);

      await tester.tap(find.byTooltip('Next'));
      await tester.tap(find.byTooltip('Next'));
      await settle(tester);
      expect(find.text(monthLabel(DateTime(now.year, now.month + 1))), findsOneWidget);

      await tester.tap(find.text(monthLabel(DateTime(now.year, now.month + 1))));
      await settle(tester);
      expect(find.text(monthLabel(thisMonth)), findsOneWidget);
      expect(find.text('Lunch'), findsOneWidget);
      await finish(tester);
    });
  });

  group('Calendar', () {
    testWidgets('cells show income and expense', (tester) async {
      final h = await bootApp(tester);
      await seedMonth(tester, h);
      await openTab(tester, 'Calendar');
      expect(find.text('35k'), findsOneWidget); // day 2 income, compact
      expect(find.text('350'), findsOneWidget); // day 2 expense
      expect(find.text('1,215'), findsOneWidget); // day 3 expense, including the transfer fee
      expect(find.byTooltip('Close'), findsNothing); // nothing is open until a day is tapped
      await finish(tester);
    });

    testWidgets('tapping a day with records opens a panel with all of them', (tester) async {
      final h = await bootApp(tester);
      await seedMonth(tester, h);
      await openTab(tester, 'Calendar');

      await tester.tap(find.text('2').first); // day 2 of this month (before any trailing days)
      await settle(tester);
      expect(find.byTooltip('Close'), findsOneWidget); // the panel is open
      expect(find.text('Monthly pay'), findsOneWidget);
      expect(find.text('Lunch'), findsOneWidget);
      expect(find.text('Internet'), findsNothing); // that is day 3
      expect(find.text('₱35,000.00'), findsWidgets); // the day's income total is in the header

      await tester.tap(find.byTooltip('Close'));
      await settle(tester);
      expect(find.byTooltip('Close'), findsNothing);

      await tester.tap(find.text('3').first);
      await settle(tester);
      expect(find.text('Internet'), findsOneWidget);
      expect(find.text('Top up'), findsOneWidget); // a transfer is listed too
      expect(find.text('Lunch'), findsNothing);
      await finish(tester);
    });

    testWidgets('a record in the panel opens for editing, and the panel is still there afterwards', (tester) async {
      final h = await bootApp(tester);
      await seedMonth(tester, h);
      await openTab(tester, 'Calendar');
      await tester.tap(find.text('2').first);
      await settle(tester);

      await tester.tap(find.text('Lunch'));
      await settle(tester);
      expect(find.text('Edit transaction'), findsOneWidget);
      expect(tester.widget<TextFormField>(find.widgetWithText(TextFormField, 'Amount')).controller!.text, '350.00');

      await tester.enterText(find.widgetWithText(TextFormField, 'Amount'), '400');
      await tester.tap(find.text('Save'));
      await settle(tester);

      // Back on the panel, which now shows the edited amount.
      expect(find.text('Edit transaction'), findsNothing);
      expect(find.byTooltip('Close'), findsOneWidget);
      expect(find.text('Lunch'), findsOneWidget);
      expect(find.text('₱400.00'), findsWidgets);
      expect(tester.takeException(), isNull);
      await finish(tester);
    });

    testWidgets('a day with nothing recorded does not open a panel', (tester) async {
      final h = await bootApp(tester);
      await seedMonth(tester, h);
      await openTab(tester, 'Calendar');
      await tester.tap(find.text('20').first);
      await settle(tester);
      expect(find.byTooltip('Close'), findsNothing);
      await finish(tester);
    });
  });

  group('Monthly', () {
    String name(int m) => DateFormat.MMM('en').format(DateTime(now.year, m));

    /// How many week headers an open month shows: weeks that contain at least one of [days].
    int weeksWithData(int month, List<int> days) => weeksOf(monthRange(now.year, month))
        .where((w) => days.any((d) {
              final date = DateTime(now.year, month, d);
              return !date.isBefore(w.start) && !date.isAfter(w.end);
            }))
        .length;
    int currentMonthWeeks() => weeksWithData(now.month, [2, 3]);
    int otherMonthWeeks() => weeksWithData(otherMonth, [5]);

    testWidgets('shows only the months that have transactions, with the current month open', (tester) async {
      final h = await bootApp(tester);
      final ids = await seedMonth(tester, h);
      await seedOtherMonth(tester, h, ids.wallet);
      await openTab(tester, 'Months');

      expect(find.text('${now.year}'), findsOneWidget); // the navigator shows the year
      expect(find.text(name(now.month)), findsOneWidget);
      expect(find.text(name(otherMonth)), findsOneWidget);
      for (var m = 1; m <= 12; m++) {
        if (m != now.month && m != otherMonth) expect(find.text(name(m)), findsNothing); // no empty months
      }
      // Only the week headers of the open (current) month show a range; a calendar month needs none, its name says it.
      expect(find.textContaining('~'), findsNWidgets(currentMonthWeeks()));
      await finish(tester);
    });

    testWidgets('month cards show the net, transaction count and top spending category', (tester) async {
      final h = await bootApp(tester);
      final ids = await seedMonth(tester, h);
      await seedOtherMonth(tester, h, ids.wallet);
      await openTab(tester, 'Months');

      expect(find.text('+₱33,435.00'), findsOneWidget); // current month net: 35,000.00 - 1,565.00
      expect(find.text('-₱777.00'), findsOneWidget); // the other month only has an expense
      expect(find.text('4 transactions'), findsOneWidget);
      expect(find.text('1 transaction'), findsOneWidget);
      expect(find.text('Top: Bills ₱1,200.00'), findsOneWidget);
      expect(find.text('Top: Uncategorised ₱777.00'), findsOneWidget);
      await finish(tester);
    });

    testWidgets('year insights: count, savings rate and highest spending month', (tester) async {
      final h = await bootApp(tester);
      final ids = await seedMonth(tester, h);
      await seedOtherMonth(tester, h, ids.wallet);
      await openTab(tester, 'Months');

      expect(find.text('5 transactions'), findsOneWidget); // 4 this month + 1
      expect(find.text('Savings rate 93%'), findsOneWidget); // (35,000.00 - 2,342.00) / 35,000.00
      expect(find.text('Highest spending: ${name(now.month)}'), findsOneWidget); // 1,565.00 beats 777.00
      await finish(tester);
    });

    testWidgets('an open month lists its transactions by week, each with an arrow', (tester) async {
      final h = await bootApp(tester);
      final ids = await seedMonth(tester, h);
      await seedOtherMonth(tester, h, ids.wallet);
      await openTab(tester, 'Months');

      for (final note in ['Monthly pay', 'Lunch', 'Internet', 'Top up']) {
        expect(find.text(note), findsOneWidget);
      }
      expect(find.text('Old bill'), findsNothing); // that month is closed
      expect(find.descendant(of: find.byType(TransactionTile), matching: find.byIcon(Icons.chevron_right)), findsNWidgets(4));
      await finish(tester);
    });

    testWidgets('tapping a transaction in a month opens it for editing, and the month stays open', (tester) async {
      final h = await bootApp(tester);
      await seedMonth(tester, h);
      await openTab(tester, 'Months');

      await tester.tap(find.text('Lunch'));
      await settle(tester);
      expect(find.text('Edit transaction'), findsOneWidget);
      expect(tester.widget<TextFormField>(find.widgetWithText(TextFormField, 'Amount')).controller!.text, '350.00');

      await tester.enterText(find.widgetWithText(TextFormField, 'Amount'), '400');
      await tester.tap(find.text('Save'));
      await settle(tester);

      expect(find.text('Edit transaction'), findsNothing);
      expect(find.text('Lunch'), findsOneWidget); // still open
      expect(find.text('₱400.00'), findsWidgets); // with the new amount
      expect(tester.takeException(), isNull);
      await finish(tester);
    });

    testWidgets('only one month is open at a time', (tester) async {
      final h = await bootApp(tester);
      final ids = await seedMonth(tester, h);
      await seedOtherMonth(tester, h, ids.wallet);
      await openTab(tester, 'Months');
      expect(find.textContaining('~'), findsNWidgets(currentMonthWeeks())); // the current month is open, so only its weeks show ranges
      expect(find.text('Lunch'), findsOneWidget);

      await tester.tap(find.text(name(otherMonth))); // opening another closes the current one
      await settle(tester);
      expect(find.textContaining('~'), findsNWidgets(otherMonthWeeks()));
      expect(find.text('Lunch'), findsNothing);
      expect(find.text('Old bill'), findsOneWidget);

      await tester.tap(find.text(name(otherMonth))); // tapping the open one closes it
      await settle(tester);
      expect(find.textContaining('~'), findsNothing); // all closed: no weeks, and calendar months show no range
      expect(find.text('Old bill'), findsNothing);

      await tester.tap(find.text(name(now.month))); // and the current month opens again
      await settle(tester);
      expect(find.textContaining('~'), findsNWidgets(currentMonthWeeks()));
      await finish(tester);
    });

    testWidgets('a year without transactions says so, and the arrows move by year', (tester) async {
      final h = await bootApp(tester);
      await seedMonth(tester, h);
      await openTab(tester, 'Months');
      await tester.tap(find.byTooltip('Previous'));
      await settle(tester);
      expect(find.text('${now.year - 1}'), findsOneWidget);
      expect(find.text('No transactions in this period.'), findsOneWidget);
      expect(find.textContaining('~'), findsNothing);
      expect(find.textContaining('Savings rate'), findsNothing); // no insights for an empty year

      await tester.tap(find.byTooltip('Next'));
      await settle(tester);
      expect(find.text('${now.year}'), findsOneWidget);
      expect(find.text(name(now.month)), findsOneWidget);
      expect(find.textContaining('~'), findsNWidgets(currentMonthWeeks())); // the current month opens again
      await finish(tester);
    });

    testWidgets('the month card paints its tap ripple on itself, clipped to its rounded corners', (tester) async {
      final h = await bootApp(tester);
      await seedMonth(tester, h);
      await openTab(tester, 'Months');
      final card = find.ancestor(of: find.text(name(now.month)), matching: find.byType(Material)).first;
      final material = tester.widget<Material>(card);
      expect(material.clipBehavior, Clip.antiAlias);
      expect(material.borderRadius, BorderRadius.circular(16));
      await finish(tester);
    });
  });

  group('Summary', () {
    testWidgets('expenses by account group, and no budget yet', (tester) async {
      final h = await bootApp(tester);
      await seedMonth(tester, h);
      await openTab(tester, 'Overview');
      expect(find.text('Expenses by account group'), findsOneWidget);
      expect(find.text('Cash'), findsOneWidget);
      expect(find.text('₱350.00'), findsOneWidget);
      expect(find.text('Accounts'), findsWidgets);
      expect(find.text('₱1,215.00'), findsOneWidget); // Bank: Internet 1,200.00 + the transfer fee 15.00
      expect(find.textContaining('No budget set'), findsOneWidget);
      await finish(tester);
    });

    testWidgets('tapping an account group lists the expenses behind it, and a row opens for editing', (tester) async {
      final h = await bootApp(tester);
      await seedMonth(tester, h);
      await openTab(tester, 'Overview');
      await tester.tap(find.descendant(of: find.byType(ListView), matching: find.text('Accounts')));
      await settle(tester);
      // The group's page: its name, the month's total, and what it is made of
      expect(find.descendant(of: find.byType(AppBar), matching: find.text('Accounts')), findsOneWidget);
      expect(find.text('₱1,215.00'), findsOneWidget);
      expect(find.text('Internet'), findsOneWidget);
      expect(find.text('Top up'), findsOneWidget); // the transfer counts for its fee
      expect(find.text('₱15.00'), findsOneWidget);
      expect(find.text('Lunch'), findsNothing); // that one is in Cash
      expect(find.text('Monthly pay'), findsNothing); // income is not an expense
      await tester.tap(find.text('Internet'));
      await settle(tester);
      expect(find.text('Edit transaction'), findsOneWidget);
      await finish(tester);
    });

    testWidgets('budget: remaining, spent, total and the Today marker', (tester) async {
      final h = await bootApp(tester);
      await seedMonth(tester, h);
      await real(tester, () => h.db.into(h.db.budgets).insert(BudgetsCompanion.insert(amount: 1000000)));
      await openTab(tester, 'Overview');
      expect(find.text('Remaining'), findsOneWidget);
      expect(find.text('₱8,435.00'), findsOneWidget);
      expect(find.text('Spent ₱1,565.00'), findsOneWidget); // the fee counts toward the budget
      expect(find.text('Total budget ₱10,000.00'), findsOneWidget);
      expect(find.text('Today'), findsOneWidget);

      await tester.tap(find.byTooltip('Previous')); // a month with no marker
      await settle(tester);
      expect(find.text('Today'), findsNothing);
      await finish(tester);
    });

    testWidgets('over budget is called out', (tester) async {
      final h = await bootApp(tester);
      await seedMonth(tester, h);
      await real(tester, () => h.db.into(h.db.budgets).insert(BudgetsCompanion.insert(amount: 100000)));
      await openTab(tester, 'Overview');
      expect(find.text('Over budget'), findsOneWidget);
      expect(find.text('-₱565.00'), findsOneWidget);
      await finish(tester);
    });
  });

  group('Filter', () {
    testWidgets('unchecking an expense category hides it everywhere until reset', (tester) async {
      final h = await bootApp(tester);
      await seedMonth(tester, h);
      expect(find.byTooltip('Filter'), findsOneWidget);

      await tester.tap(find.byTooltip('Filter'));
      await settle(tester);
      await tester.tap(find.widgetWithText(Tab, 'Expense'));
      await settle(tester);
      await tester.tap(find.widgetWithText(CheckboxListTile, 'Bills'));
      await settle(tester);
      expect(find.text('23%'), findsOneWidget); // 365.00 (Lunch + the fee) of 1,565.00 expense is still included
      await tester.tap(find.text('Apply'));
      await settle(tester);

      expect(find.text('Internet'), findsNothing);
      expect(find.text('Lunch'), findsOneWidget);
      expect(find.byTooltip('Filter is on'), findsOneWidget);
      expect(find.text('₱1,215.00'), findsNothing); // the Internet day's expense is gone with it

      // It stays unchecked when reopened; Reset + Apply brings everything back.
      await tester.tap(find.byTooltip('Filter is on'));
      await settle(tester);
      await tester.tap(find.widgetWithText(Tab, 'Expense'));
      await settle(tester);
      expect(tester.widget<CheckboxListTile>(find.widgetWithText(CheckboxListTile, 'Bills')).value, isFalse);
      await tester.tap(find.text('Reset'));
      await settle(tester);
      await tester.tap(find.text('Apply'));
      await settle(tester);
      expect(find.text('Internet'), findsOneWidget);
      expect(find.byTooltip('Filter'), findsOneWidget);
      await finish(tester);
    });

    testWidgets('filtering by account, with transfer in and out shown per account', (tester) async {
      final h = await bootApp(tester);
      await seedMonth(tester, h);
      await tester.tap(find.byTooltip('Filter'));
      await settle(tester);
      await tester.tap(find.widgetWithText(Tab, 'Account'));
      await settle(tester);
      expect(find.textContaining('Transfer out ₱2,000.00'), findsOneWidget); // Bank
      expect(find.textContaining('Transfer in ₱2,000.00'), findsOneWidget); // Wallet

      await tester.tap(find.widgetWithText(CheckboxListTile, 'Bank'));
      await settle(tester);
      await tester.tap(find.text('Apply'));
      await settle(tester);

      expect(find.text('Monthly pay'), findsNothing);
      expect(find.text('Internet'), findsNothing);
      expect(find.text('Lunch'), findsOneWidget);
      expect(find.text('Top up'), findsOneWidget); // it still touches the Wallet
      await finish(tester);
    });

    testWidgets('transfer fees have their own entry; unchecking it hides fee-charging transfers and the fee', (tester) async {
      final h = await bootApp(tester);
      await seedMonth(tester, h);
      await tester.tap(find.byTooltip('Filter'));
      await settle(tester);
      await tester.tap(find.widgetWithText(Tab, 'Expense'));
      await settle(tester);
      expect(find.widgetWithText(CheckboxListTile, 'Transfer fees'), findsOneWidget);
      expect(find.text('₱15.00'), findsWidgets); // the month's fees are listed against it

      await tester.tap(find.widgetWithText(CheckboxListTile, 'Transfer fees'));
      await settle(tester);
      expect(find.text('99%'), findsOneWidget); // 1,550.00 of 1,565.00 expense stays included
      await tester.tap(find.text('Apply'));
      await settle(tester);

      expect(find.text('Top up'), findsNothing); // a transfer that charged a fee
      expect(find.text('Internet'), findsOneWidget);
      expect(find.text('₱1,215.00'), findsNothing); // the day that had the 15.00 fee no longer shows it in its total
      expect(find.text('₱1,200.00'), findsWidgets);
      await finish(tester);
    });

    testWidgets('the "All" row clears and selects everything in a tab', (tester) async {
      final h = await bootApp(tester);
      await seedMonth(tester, h);
      await tester.tap(find.byTooltip('Filter'));
      await settle(tester);
      await tester.tap(find.widgetWithText(Tab, 'Expense'));
      await settle(tester);
      await tester.tap(find.widgetWithText(CheckboxListTile, 'All')); // everything -> nothing
      await settle(tester);
      expect(tester.widget<CheckboxListTile>(find.widgetWithText(CheckboxListTile, 'Food')).value, isFalse);
      await tester.tap(find.widgetWithText(CheckboxListTile, 'All')); // nothing -> everything
      await settle(tester);
      expect(tester.widget<CheckboxListTile>(find.widgetWithText(CheckboxListTile, 'Food')).value, isTrue);
      await finish(tester);
    });
  });

  group('Search and bookmarks', () {
    testWidgets('search finds by note, account and amount, across all months', (tester) async {
      final h = await bootApp(tester);
      await seedMonth(tester, h);
      await tester.tap(find.byTooltip('Previous')); // search ignores the month being viewed
      await settle(tester);
      await tester.tap(find.byTooltip('Search'));
      await settle(tester);
      expect(find.text('Type to search all your transactions'), findsOneWidget);

      await tester.enterText(find.byType(TextField), 'lunch');
      await settle(tester);
      expect(find.text('Lunch'), findsOneWidget);
      expect(find.text('Internet'), findsNothing);

      await tester.enterText(find.byType(TextField), 'bank');
      await settle(tester);
      expect(find.text('Monthly pay'), findsOneWidget);
      expect(find.text('Internet'), findsOneWidget);
      expect(find.text('Lunch'), findsNothing);

      await tester.enterText(find.byType(TextField), '1,200');
      await settle(tester);
      expect(find.text('Internet'), findsOneWidget);

      await tester.enterText(find.byType(TextField), 'nothing like this');
      await settle(tester);
      expect(find.text('No matches'), findsOneWidget);
      await finish(tester);
    });

    testWidgets('bookmarks lists starred transactions', (tester) async {
      final h = await bootApp(tester);
      await seedMonth(tester, h);
      await tester.tap(find.byTooltip('Bookmarks'));
      await settle(tester);
      expect(find.textContaining('No bookmarked transactions yet'), findsOneWidget);
      await tester.pageBack();
      await settle(tester);

      final repo = DriftTransactionRepository(h.db, h.files);
      final lunch = (await real(tester, () => repo.watchAll().first)).firstWhere((t) => t.note == 'Lunch');
      await real(tester, () => repo.setBookmarked(lunch.id, true));
      await tester.tap(find.byTooltip('Bookmarks'));
      await settle(tester);
      expect(find.text('Lunch'), findsOneWidget);
      expect(find.text('Internet'), findsNothing);
      await finish(tester);
    });
  });

  testWidgets('changes made on another tab show up when coming back, without framework errors', (tester) async {
    final h = await bootApp(tester);
    final ids = await seedMonth(tester, h);
    expect(find.textContaining('Wallet'), findsWidgets);

    // Leave the Trans tab (its listeners are paused), change an account elsewhere, then return.
    await tester.tap(find.text('Accounts'));
    await settle(tester);
    final wallet = (await real(tester, () => h.db.select(h.db.accounts).get())).firstWhere((a) => a.id == ids.wallet);
    await real(tester, () => DriftAccountRepository(h.db).updateAccount(
        wallet.id, AccountDraft(groupId: wallet.groupId, name: 'Purse', openingBalance: wallet.openingBalance)));
    await settle(tester);
    await tester.tap(find.descendant(of: find.byType(NavigationBar), matching: find.text('Journal')));
    await settle(tester);

    expect(find.textContaining('Purse'), findsWidgets);
    expect(find.textContaining('Wallet'), findsNothing);
    expect(tester.takeException(), isNull);
    await finish(tester);
  });

  testWidgets('the four tabs are there', (tester) async {
    await bootApp(tester);
    for (final t in ['Days', 'Calendar', 'Months', 'Overview']) {
      expect(find.widgetWithText(Tab, t), findsOneWidget);
    }
    expect(find.byType(AppBar), findsOneWidget);
    expect(find.byTooltip('Search'), findsOneWidget);
    expect(find.byTooltip('Bookmarks'), findsOneWidget);
    expect(find.byTooltip('New transaction'), findsOneWidget);
    await finish(tester);
  });
}
