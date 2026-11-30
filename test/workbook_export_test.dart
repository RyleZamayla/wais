import 'dart:convert';
import 'dart:io';

import 'package:archive/archive.dart';
import 'package:drift/native.dart';
import 'package:excel/excel.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:wais/core/db/database.dart';
import 'package:wais/core/db/drift_repositories.dart';
import 'package:wais/core/db/perf_data.dart';
import 'package:wais/core/db/repositories.dart';
import 'package:wais/core/db/seed.dart';
import 'package:wais/core/db/tables.dart';
import 'package:wais/core/export/workbook_export.dart';
import 'package:wais/core/export/workbook_labels.dart';
import 'package:wais/core/utils/tx_aggregates.dart';
import 'package:wais/l10n/app_localizations_en.dart';

import 'helpers/fake_attachment_files.dart';

const weekdays = ['Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun'];
const months = ['Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun', 'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec'];

/// Builds the workbook input from a database the way the export screen does.
Future<WorkbookInput> inputFrom(AppDatabase db, {required String scope, int startDay = 1, bool onlyYear = false, DateTime? now}) async {
  final txs = await DriftTransactionRepository(db, FakeAttachmentFiles()).watchAll().first;
  final selected = onlyYear ? txs.where((t) => t.date.year == (now ?? DateTime(2026, 11, 12)).year).toList() : txs;
  final accounts = DriftAccountRepository(db);
  return WorkbookInput(
    txs: selected,
    allTxs: txs,
    categories: await DriftCategoryRepository(db).watchAll().first,
    accounts: await accounts.watchAccounts().first,
    groups: await accounts.watchGroups().first,
    budgets: await DriftBudgetRepository(db).watchAll().first,
    events: await DriftEventRepository(db, FakeAttachmentFiles()).watchAll().first,
    eventItems: await DriftEventRepository(db, FakeAttachmentFiles()).watchAllItems().first,
    goals: await DriftGoalRepository(db).watchAll().first,
    contributions: await DriftGoalRepository(db).watchContributions().first,
    tagNames: await DriftTagRepository(db).tagNamesByTransaction(),
    currencyCode: 'PHP',
    currencySymbol: '₱',
    appName: 'WAIS',
    generatedAt: now ?? DateTime(2026, 11, 12),
    scopeLabel: scope,
    monthStartDay: startDay,
    monthNames: months,
    weekdayNames: weekdays,
    labels: WorkbookLabels.from(AppLocalizationsEn()),
  );
}

Map<String, String> unzip(List<int> bytes) => {
      for (final f in ZipDecoder().decodeBytes(bytes).files)
        if (f.isFile) f.name: utf8.decode(f.content as List<int>),
    };

void main() {
  test('the workbook has every sheet, readable parts and numbers that match the app', () async {
    final db = AppDatabase(NativeDatabase.memory());
    addTearDown(db.close);
    await seedSampleData(db, today: DateTime(2026, 11, 12));
    final input = await inputFrom(db, scope: 'Year 2026');
    final bytes = buildWorkbook(input);

    final parts = unzip(bytes);
    final book = parts['xl/workbook.xml']!;
    for (final name in ['Overview', 'Insights', 'Budget vs Actual', 'Spending by Month', 'Daily Map', 'Cash Flow', 'Accounts', 'Events', 'Goals', 'Transactions', 'About']) {
      expect(book.contains('name="$name"'), isTrue, reason: name);
    }
    // Charts: two on the overview, the running-net line on Cash Flow, the weekday chart on Insights.
    expect(parts.keys.where((k) => k.startsWith('xl/charts/')).length, 4);
    expect(parts['xl/charts/chart1.xml']!.contains("'Cash Flow'!"), isTrue);
    // The overview's headline numbers are the app's own totals.
    final totals = totalsOf(input.txs);
    final overview = parts['xl/worksheets/sheet1.xml']!;
    String num(int minor) => (minor / 100).toString().replaceFirst(RegExp(r'\.0$'), '');
    expect(overview.contains('<v>${num(totals.income)}</v>'), isTrue, reason: 'total income');
    expect(overview.contains('<v>${num(totals.expense)}</v>'), isTrue, reason: 'total spent');
    // One row per entry plus the header, with a filter on it.
    final tx = parts['xl/worksheets/sheet10.xml']!;
    expect(RegExp('<row ').allMatches(tx).length, input.txs.length + 2); // the filter line, the header, then one row per entry
    expect(tx.contains('<autoFilter'), isTrue);
    // Nothing the file format cannot hold.
    for (final e in parts.entries) {
      expect(e.value.contains('NaN') || e.value.contains('Infinity'), isFalse, reason: e.key);
    }

    final out = Platform.environment['XLSX_OUT'];
    if (out != null) File(out).writeAsBytesSync(bytes);
  });

  test('empty columns and sheets are left out', () async {
    final db = AppDatabase(NativeDatabase.memory());
    addTearDown(db.close);
    await seedSampleData(db, today: DateTime(2026, 11, 12));
    final input = await inputFrom(db, scope: 'All time');
    // No events or goals, and no descriptions: the workbook has neither the sheets nor the column.
    final stripped = WorkbookInput(
      // Only income and expenses, with no description, tags, fee or star.
      txs: [for (final t in input.txs) if (t.type != TxType.transfer) TxRecord(id: t.id, type: t.type, date: t.date, amount: t.amount, accountId: t.accountId, categoryId: t.categoryId, note: t.note)],
      allTxs: input.allTxs,
      categories: input.categories,
      accounts: input.accounts,
      groups: input.groups,
      budgets: input.budgets,
      events: const [],
      eventItems: const [],
      goals: const [],
      contributions: const [],
      tagNames: const {},
      currencyCode: 'PHP',
      currencySymbol: '₱',
      appName: 'WAIS',
      generatedAt: DateTime(2026, 11, 12),
      scopeLabel: 'All time',
      monthStartDay: 1,
      monthNames: months,
      weekdayNames: weekdays,
      labels: input.labels,
    );
    final parts = unzip(buildWorkbook(stripped));
    final book = parts['xl/workbook.xml']!;
    expect(book.contains('name="Events"') || book.contains('name="Goals"'), isFalse);
    final strings = parts['xl/sharedStrings.xml']!;
    for (final gone in ['>Description<', '>Fee (PHP)<', '>Starred<', '>Tags<', '>To account<']) {
      expect(strings.contains(gone), isFalse, reason: gone);
    }
  });

  group('what goes in the cells', () {
    TxRecord tx(int id, {TxType type = TxType.expense, int amount = 100, String? note, DateTime? date}) =>
        TxRecord(id: id, type: type, date: date ?? DateTime(2026, 11, 9), amount: amount, accountId: 1, note: note);

    Future<WorkbookInput> small(List<TxRecord> txs) async {
      final db = AppDatabase(NativeDatabase.memory());
      addTearDown(db.close);
      final base = await inputFrom(db, scope: 'Test');
      return WorkbookInput(
        txs: txs, allTxs: txs, categories: base.categories, accounts: [AccountInfo(id: 1, groupId: 1, name: 'Wallet', openingBalance: 0, balance: 0, hidden: false, includeInTotals: true)],
        groups: base.groups, budgets: const [], events: const [], eventItems: const [], goals: const [], contributions: const [], tagNames: const {},
        currencyCode: 'PHP', currencySymbol: '₱', appName: 'WAIS', generatedAt: DateTime(2026, 11, 12), scopeLabel: 'Test', monthStartDay: 1, monthNames: months, weekdayNames: weekdays, labels: base.labels,
      );
    }

    test('text that looks like a formula stays text', () async {
      final book = Excel.decodeBytes(buildWorkbook(await small([tx(1, note: '=1+1'), tx(2, note: '@SUM(A1)'), tx(3, note: '+5')])));
      final rows = book['Transactions'].rows;
      final noteCol = [for (final c in rows[1]) c?.value.toString()].indexOf('Note');
      final notes = [for (final r in rows.skip(2)) r[noteCol]!];
      for (final c in notes) {
        expect(c.value, isA<TextCellValue>());
      }
      expect(notes.map((c) => c.value.toString()), ['=1+1', '@SUM(A1)', '+5']);
    });

    test('amounts are real numbers, to the cent', () async {
      final book = Excel.decodeBytes(buildWorkbook(await small([tx(1, amount: 3500050), tx(2, amount: 1)])));
      final rows = book['Transactions'].rows;
      num numberAt(int row, int col) => switch (rows[row][col]!.value) {
            DoubleCellValue(:final value) => value,
            IntCellValue(:final value) => value,
            final other => fail('not a number: $other'),
          };
      final amountCol = [for (final c in rows[1]) c?.value.toString()].indexOf('Amount (PHP)');
      expect(numberAt(2, amountCol), 35000.5);
      expect(numberAt(3, amountCol), 0.01);
    });

    test('an export with no spending at all still makes a sound workbook', () async {
      final input = await small([tx(1, type: TxType.income, amount: 500000), tx(2, type: TxType.income, amount: 250000, date: DateTime(2026, 12, 2))]);
      final parts = unzip(buildWorkbook(input));
      expect(parts.keys.where((k) => k.startsWith('xl/charts/')).length, 3); // no top-categories chart: there is nothing to rank
      for (final e in parts.entries.where((e) => e.key.startsWith('xl/worksheets/sheet'))) {
        // No range that runs backwards (end before start), which a spreadsheet would read as the wrong cells.
        for (final m in RegExp(r'[A-Z]+(\d+):[A-Z]+(\d+)').allMatches(e.value)) {
          expect(int.parse(m.group(2)!) >= int.parse(m.group(1)!), isTrue, reason: '${e.key}: ${m.group(0)}');
        }
      }
      expect(Excel.decodeBytes(buildWorkbook(input))['Overview'].rows.isNotEmpty, isTrue);
    });

    test('the repeating-bills list finds a monthly bill and ignores a daily habit', () async {
      final txs = <TxRecord>[];
      var id = 0;
      for (var m = 1; m <= 5; m++) {
        txs.add(tx(++id, amount: 1200000, note: 'Rent', date: DateTime(2026, m, 1)));
        txs.add(tx(++id, amount: 99900, note: 'Netflix', date: DateTime(2026, m, 15)));
      }
      for (var d = 0; d < 120; d++) {
        txs.add(tx(++id, amount: 10000, note: 'Coffee', date: DateTime(2026, 1, 1).add(Duration(days: d))));
      }
      txs.sort((a, b) => a.date.compareTo(b.date));
      final book = Excel.decodeBytes(buildWorkbook(await small(txs)));
      final rows = book['Insights'].rows;
      String? first(List<Data?> r) => r.map((c) => c?.value.toString()).firstWhere((v) => v != null && v != 'null' && v.isNotEmpty, orElse: () => null);
      final start = rows.indexWhere((r) => first(r) == 'Likely repeating bills and subscriptions');
      expect(start, greaterThan(0));
      // The rows under the heading and its help line and column titles, up to the next blank row.
      final listed = <String>[];
      for (final r in rows.skip(start + 3)) {
        final v = first(r);
        if (v == null) break;
        listed.add(v);
      }
      expect(listed, containsAll(['Rent', 'Netflix']));
      expect(listed, isNot(contains('Coffee'))); // every day, so a habit rather than a bill
    });

    test('awkward characters cannot break the file', () async {
      const nasty = 'Tom & Jerry <b>"quoted"</b> \'single\' 日本語 😀 \u0001\u0008 end';
      final book = Excel.decodeBytes(buildWorkbook(await small([tx(1, note: nasty), tx(2, note: 'x' * 40000)])));
      final rows = book['Transactions'].rows;
      final noteCol = [for (final c in rows[1]) c?.value.toString()].indexOf('Note');
      expect(rows.length, 4);
      expect(rows[2][noteCol]!.value.toString(), 'Tom & Jerry <b>"quoted"</b> \'single\' 日本語 😀  end'); // control characters dropped
      expect(rows[3][noteCol]!.value.toString().length, 2000); // very long notes are cut
    });
  });

  test('a custom month start day and the heavy test history still build', () async {
    final db = AppDatabase(NativeDatabase.memory());
    addTearDown(db.close);
    await seedPerfData(db, today: DateTime(2026, 11, 12), olderYears: 2, perDay: 5);
    final input = await inputFrom(db, scope: 'All time', startDay: 25);
    final sw = Stopwatch()..start();
    final bytes = buildWorkbook(input);
    expect(unzip(bytes)['xl/workbook.xml']!.contains('Overview'), isTrue);
    // ignore: avoid_print
    print('${input.txs.length} entries -> ${(bytes.length / 1024).round()} KB in ${sw.elapsedMilliseconds} ms');
  });
}
