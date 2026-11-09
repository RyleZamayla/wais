import 'dart:convert';

import 'package:cashcompass/core/db/drift_repositories.dart';
import 'package:cashcompass/core/db/repositories.dart';
import 'package:cashcompass/core/db/tables.dart';
import 'package:cashcompass/features/transactions/export_sheet.dart';
import 'package:excel/excel.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/intl.dart';

import 'helpers/app_harness.dart';
import 'helpers/fake_file_sharer.dart';

final now = DateTime.now();
DateTime day(int d) => DateTime(now.year, now.month, d);
String get monthStem => '${now.year}-${now.month.toString().padLeft(2, '0')}';

/// Same data as the Trans tab tests: income 35,000.00 "Monthly pay", expense 350.00 "Lunch",
/// expense 1,200.00 "Internet", and a 2,000.00 Bank -> Wallet transfer with a 15.00 fee.
Future<({int wallet, int bank, int bills})> seedMonth(WidgetTester tester, Harness h) async {
  final ids = await seedAccounts(tester, h.db);
  final salary = await categoryId(tester, h.db, 'Salary');
  final food = await categoryId(tester, h.db, 'Food');
  final bills = await categoryId(tester, h.db, 'Bills');
  final repo = DriftTransactionRepository(h.db, h.files);
  await real(tester, () => repo.add(TxDraft(type: TxType.income, date: day(2), amount: 3500000, accountId: ids.bank, categoryId: salary, note: 'Monthly pay')));
  await real(tester, () => repo.add(TxDraft(type: TxType.expense, date: day(2), amount: 35000, accountId: ids.wallet, categoryId: food, note: 'Lunch')));
  await real(tester, () => repo.add(TxDraft(type: TxType.expense, date: day(3), amount: 120000, accountId: ids.bank, categoryId: bills, note: 'Internet')));
  await real(tester, () => repo.add(TxDraft(
      type: TxType.transfer, date: day(3), amount: 200000, accountId: ids.bank, toAccountId: ids.wallet, feeMinor: 1500, note: 'Top up')));
  await settle(tester);
  return (wallet: ids.wallet, bank: ids.bank, bills: bills);
}

Future<void> openExport(WidgetTester tester) async {
  await tester.tap(find.widgetWithText(Tab, 'Summary'));
  await settle(tester);
  await tester.tap(find.text('Export data to Excel'));
  await settle(tester);
}

String csvText(SharedFile f) => utf8.decode(f.bytes.skip(3).toList()); // skip the byte order mark

void main() {
  testWidgets('the Summary tab has the button, and it opens the export sheet for the month on screen', (tester) async {
    final h = await bootApp(tester);
    await seedMonth(tester, h);
    await openExport(tester);

    expect(find.text('Export transactions'), findsOneWidget);
    expect(find.descendant(of: find.byType(SegmentedButton<ExportScope>), matching: find.text(DateFormat.yMMM('en').format(DateTime(now.year, now.month)))), findsOneWidget);
    expect(find.descendant(of: find.byType(SegmentedButton<ExportScope>), matching: find.text('${now.year}')), findsOneWidget);
    expect(find.text('All time'), findsOneWidget);
    expect(find.text('4 transactions'), findsOneWidget);
    expect(find.text('Excel (.xlsx)'), findsOneWidget);
    expect(find.text('CSV (.csv)'), findsOneWidget);
    expect(find.textContaining('A filter is on'), findsNothing);
    await finish(tester);
  });

  testWidgets('CSV: shares a file named for the month with every transaction in it', (tester) async {
    final h = await bootApp(tester);
    await seedMonth(tester, h);
    await openExport(tester);
    await tester.tap(find.text('CSV (.csv)'));
    await settle(tester);

    expect(h.sharer.shared.length, 1);
    final f = h.sharer.shared.single;
    expect(f.name, 'cashcompass-$monthStem.csv');
    expect(f.mimeType, 'text/csv');
    final lines = csvText(f).trim().split('\r\n');
    expect(lines.length, 5); // header + 4 transactions
    expect(lines.first, 'Date,Type,Category,Subcategory,Account,To account,Amount (PHP),Fee (PHP),Note,Description,Tags,Bookmarked');
    expect(lines.where((l) => l.contains('Monthly pay')).single, contains('Income,Salary,,Bank,,35000.00,,Monthly pay'));
    expect(lines.where((l) => l.contains('Top up')).single, contains('Transfer,,,Bank,Wallet,2000.00,15.00,Top up'));
    expect(find.text('Export transactions'), findsNothing); // the sheet closes after sharing
    await finish(tester);
  });

  testWidgets('Excel: shares a workbook with real numbers', (tester) async {
    final h = await bootApp(tester);
    await seedMonth(tester, h);
    await openExport(tester);
    await tester.tap(find.text('Excel (.xlsx)'));
    await settle(tester);

    final f = h.sharer.shared.single;
    expect(f.name, 'cashcompass-$monthStem.xlsx');
    expect(f.mimeType, 'application/vnd.openxmlformats-officedocument.spreadsheetml.sheet');
    final sheet = Excel.decodeBytes(f.bytes)['Transactions'];
    expect(sheet.rows.length, 5);
    final lunch = sheet.rows.firstWhere((r) => r[8]?.value.toString() == 'Lunch');
    expect(lunch[2]!.value.toString(), 'Food');
    expect(lunch[4]!.value.toString(), 'Wallet');
    final amount = lunch[6]!.value;
    expect(amount is IntCellValue || amount is DoubleCellValue, isTrue);
    expect(num.parse(amount.toString()), 350);
    await finish(tester);
  });

  testWidgets('year and all-time choices change the count and the file name', (tester) async {
    final h = await bootApp(tester);
    final ids = await seedMonth(tester, h);
    final otherMonth = now.month == 1 ? 2 : 1;
    await real(tester, () => DriftTransactionRepository(h.db, h.files).add(TxDraft(
        type: TxType.expense, date: DateTime(now.year, otherMonth, 5), amount: 77700, accountId: ids.wallet, note: 'Old bill')));
    await real(tester, () => DriftTransactionRepository(h.db, h.files).add(TxDraft(
        type: TxType.expense, date: DateTime(now.year - 1, 6, 5), amount: 100, accountId: ids.wallet, note: 'Last year')));
    await settle(tester);
    await openExport(tester);
    expect(find.text('4 transactions'), findsOneWidget); // the month on screen

    await tester.tap(find.descendant(of: find.byType(SegmentedButton<ExportScope>), matching: find.text('${now.year}')));
    await settle(tester);
    expect(find.text('5 transactions'), findsOneWidget); // this year, not last year's
    await tester.tap(find.text('CSV (.csv)'));
    await settle(tester);
    expect(h.sharer.shared.last.name, 'cashcompass-${now.year}.csv');
    expect(csvText(h.sharer.shared.last), contains('Old bill'));
    expect(csvText(h.sharer.shared.last), isNot(contains('Last year')));

    await tester.tap(find.text('Export data to Excel'));
    await settle(tester);
    await tester.tap(find.text('All time'));
    await settle(tester);
    expect(find.text('6 transactions'), findsOneWidget);
    await tester.tap(find.text('CSV (.csv)'));
    await settle(tester);
    expect(h.sharer.shared.last.name, 'cashcompass-all.csv');
    expect(csvText(h.sharer.shared.last), contains('Last year'));
    await finish(tester);
  });

  testWidgets('an active filter applies to the export, and the sheet says so', (tester) async {
    final h = await bootApp(tester);
    await seedMonth(tester, h);
    await tester.tap(find.byTooltip('Filter'));
    await settle(tester);
    await tester.tap(find.widgetWithText(Tab, 'Expense'));
    await settle(tester);
    await tester.tap(find.widgetWithText(CheckboxListTile, 'Bills'));
    await settle(tester);
    await tester.tap(find.text('Apply'));
    await settle(tester);

    await openExport(tester);
    expect(find.textContaining('A filter is on'), findsOneWidget);
    expect(find.text('3 transactions'), findsOneWidget);
    await tester.tap(find.text('CSV (.csv)'));
    await settle(tester);
    expect(csvText(h.sharer.shared.single), isNot(contains('Internet')));
    expect(csvText(h.sharer.shared.single), contains('Lunch'));
    await finish(tester);
  });

  testWidgets('with nothing to export the buttons are disabled', (tester) async {
    final h = await bootApp(tester);
    await seedMonth(tester, h);
    await tester.tap(find.byTooltip('Previous')); // a month with no transactions
    await settle(tester);
    await openExport(tester);
    expect(find.textContaining('no transactions to export'), findsOneWidget);
    expect(tester.widget<FilledButton>(find.ancestor(of: find.text('Excel (.xlsx)'), matching: find.bySubtype<FilledButton>()).first).onPressed, isNull);

    await tester.tap(find.text('All time')); // but all time has data
    await settle(tester);
    expect(find.text('4 transactions'), findsOneWidget);
    expect(tester.widget<FilledButton>(find.ancestor(of: find.text('Excel (.xlsx)'), matching: find.bySubtype<FilledButton>()).first).onPressed, isNotNull);
    await finish(tester);
  });

  testWidgets('if the file cannot be shared, the sheet stays open with a message and can be retried', (tester) async {
    final h = await bootApp(tester);
    await seedMonth(tester, h);
    h.sharer.fail = true;
    await openExport(tester);
    await tester.tap(find.text('CSV (.csv)'));
    await settle(tester);
    expect(find.text('Export transactions'), findsOneWidget);
    expect(find.textContaining("Couldn't create the file"), findsOneWidget);
    expect(h.sharer.shared, isEmpty);

    h.sharer.fail = false;
    await tester.tap(find.text('CSV (.csv)'));
    await settle(tester);
    expect(h.sharer.shared.length, 1);
    expect(find.text('Export transactions'), findsNothing);
    await finish(tester);
  });

  testWidgets('tags and bookmarks are included', (tester) async {
    final h = await bootApp(tester);
    final ids = await seedMonth(tester, h);
    final tagId = await real(tester, () => DriftTagRepository(h.db).add('Team'));
    final repo = DriftTransactionRepository(h.db, h.files);
    final id = await real(tester, () => repo.add(TxDraft(
        type: TxType.expense, date: day(4), amount: 5000, accountId: ids.wallet, note: 'Snacks', tagIds: [tagId])));
    await real(tester, () => repo.setBookmarked(id, true));
    await settle(tester);
    await openExport(tester);
    await tester.tap(find.text('CSV (.csv)'));
    await settle(tester);
    expect(csvText(h.sharer.shared.single).split('\r\n').firstWhere((l) => l.contains('Snacks')), endsWith('Snacks,,Team,Yes'));
    await finish(tester);
  });
}
