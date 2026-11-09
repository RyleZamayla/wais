import 'dart:convert';

import 'package:cashcompass/core/db/database.dart';
import 'package:cashcompass/core/db/drift_repositories.dart';
import 'package:cashcompass/core/db/repositories.dart';
import 'package:cashcompass/core/db/tables.dart';
import 'package:cashcompass/core/export/transaction_export.dart';
import 'package:drift/native.dart';
import 'package:excel/excel.dart';
import 'package:flutter_test/flutter_test.dart';

import 'helpers/fake_attachment_files.dart';

const labels = ExportLabels(
  date: 'Date', type: 'Type', category: 'Category', subcategory: 'Subcategory', account: 'Account', toAccount: 'To account',
  amount: 'Amount', fee: 'Fee', note: 'Note', description: 'Description', tags: 'Tags', bookmarked: 'Bookmarked',
  yes: 'Yes', income: 'Income', expense: 'Expense', transfer: 'Transfer', sheetName: 'Transactions',
);

AccountInfo account(int id, String name) =>
    AccountInfo(id: id, groupId: 1, name: name, openingBalance: 0, balance: 0, hidden: false, includeInTotals: true);
CategoryInfo category(int id, String name, {int? parent, TxType type = TxType.expense}) =>
    CategoryInfo(id: id, name: name, type: type, iconIndex: 0, colorValue: 0, sortOrder: 0, parentId: parent);

int _id = 0;
TxRecord tx(TxType type, DateTime date, int amount,
        {int account = 1, int? to, int? cat, int fee = 0, String? note, String? description, bool starred = false}) =>
    TxRecord(
      id: ++_id, type: type, date: date, amount: amount, accountId: account, toAccountId: to, categoryId: cat,
      feeMinor: fee, note: note, description: description, bookmarked: starred,
    );

ExportTable table(List<TxRecord> txs, {Map<int, List<String>> tags = const {}}) => buildExportTable(
      txs: txs,
      categories: {for (final c in [category(10, 'Food'), category(11, 'Dining out', parent: 10), category(20, 'Salary', type: TxType.income)]) c.id: c},
      accounts: {for (final a in [account(1, 'Wallet'), account(2, 'Bank')]) a.id: a},
      tagNames: tags,
      currencyCode: 'PHP',
      labels: labels,
    );

String text(ExportCell c) => (c as TextCell).text;

void main() {
  group('table', () {
    test('headers carry the currency, rows are oldest first', () {
      final t = table([
        tx(TxType.expense, DateTime(2026, 11, 9), 100, cat: 10),
        tx(TxType.income, DateTime(2026, 11, 2), 5000, cat: 20),
      ]);
      expect(t.headers, ['Date', 'Type', 'Category', 'Subcategory', 'Account', 'To account', 'Amount (PHP)', 'Fee (PHP)', 'Note', 'Description', 'Tags', 'Bookmarked']);
      expect(t.rows.map((r) => text(r[0])), ['2026-11-02', '2026-11-09']);
      expect(t.rows.first[6], isA<MoneyCell>());
      expect((t.rows.first[6] as MoneyCell).minor, 5000);
    });

    test('a subcategory is split into category and subcategory', () {
      final r = table([tx(TxType.expense, DateTime(2026, 11, 9), 100, cat: 11)]).rows.single;
      expect((text(r[2]), text(r[3])), ('Food', 'Dining out'));
      final top = table([tx(TxType.expense, DateTime(2026, 11, 9), 100, cat: 10)]).rows.single;
      expect((text(top[2]), text(top[3])), ('Food', ''));
      final none = table([tx(TxType.expense, DateTime(2026, 11, 9), 100)]).rows.single;
      expect((text(none[2]), text(none[3])), ('', ''));
    });

    test('a transfer has a to-account and a fee, and no category', () {
      final r = table([tx(TxType.transfer, DateTime(2026, 11, 9), 200000, to: 2, fee: 1500, cat: 10)]).rows.single;
      expect(text(r[1]), 'Transfer');
      expect((text(r[2]), text(r[4]), text(r[5])), ('', 'Wallet', 'Bank'));
      expect((r[6] as MoneyCell).minor, 200000);
      expect((r[7] as MoneyCell).minor, 1500);
    });

    test('no fee cell for ordinary transactions or fee-free transfers', () {
      for (final t in [tx(TxType.expense, DateTime(2026, 11, 9), 100), tx(TxType.transfer, DateTime(2026, 11, 9), 100, to: 2)]) {
        expect(text(table([t]).rows.single[7]), '');
      }
    });

    test('notes, descriptions, tags and bookmarks', () {
      final t = tx(TxType.expense, DateTime(2026, 11, 9), 100, note: 'Lunch', description: 'With the team', starred: true);
      final r = table([t], tags: {t.id: ['Team', 'Work']}).rows.single;
      expect([text(r[8]), text(r[9]), text(r[10]), text(r[11])], ['Lunch', 'With the team', 'Team, Work', 'Yes']);
      final plain = table([tx(TxType.expense, DateTime(2026, 11, 9), 100)]).rows.single;
      expect([text(plain[8]), text(plain[10]), text(plain[11])], ['', '', '']);
    });

    test('an empty list still gives the headers', () {
      final t = table(const []);
      expect(t.rows, isEmpty);
      expect(buildCsv(t).split('\r\n').first, startsWith('Date,Type'));
    });
  });

  group('csv', () {
    test('amounts use integer arithmetic', () {
      expect(formatMinorPlain(123450), '1234.50');
      expect(formatMinorPlain(5), '0.05');
      expect(formatMinorPlain(0), '0.00');
      expect(formatMinorPlain(100), '1.00');
      expect(formatMinorPlain(-1999), '-19.99');
    });

    test('quotes commas, quotes and line breaks; CRLF line ends', () {
      final csv = buildCsv(table([tx(TxType.expense, DateTime(2026, 11, 9), 100, note: 'Dinner, drinks', description: 'He said "hi"\nbye')]));
      expect(csv, contains('"Dinner, drinks"'));
      expect(csv, contains('"He said ""hi""\nbye"'));
      expect(csv.endsWith('\r\n'), isTrue);
      expect(csv.split('\r\n').length, 3); // header, one row, trailing empty
    });

    test('text that looks like a formula is neutralised, amounts are not touched', () {
      final csv = buildCsv(table([tx(TxType.expense, DateTime(2026, 11, 9), 100, note: '=HYPERLINK("http://x")', description: '-2+3')]));
      expect(csv, contains("\"'=HYPERLINK(\"\"http://x\"\")\""));
      expect(csv, contains("'-2+3"));
      expect(csv, contains(',1.00,')); // the amount column stays a plain number
    });

    test('bytes start with a UTF-8 byte order mark and keep accents and symbols', () {
      final bytes = buildCsvBytes(table([tx(TxType.expense, DateTime(2026, 11, 9), 100, note: 'Café ₱ 日本')]));
      expect(bytes.take(3), [0xEF, 0xBB, 0xBF]);
      expect(utf8.decode(bytes.skip(3).toList()), contains('Café ₱ 日本'));
    });
  });

  group('xlsx', () {
    test('round trip: sheet name, headers, text and numeric amounts', () {
      final t = table([
        tx(TxType.income, DateTime(2026, 11, 2), 3500050, cat: 20, note: 'Pay'),
        tx(TxType.transfer, DateTime(2026, 11, 9), 200000, to: 2, fee: 1500),
      ]);
      final excel = Excel.decodeBytes(buildXlsx(t, sheetName: 'Transactions'));
      expect(excel.sheets.keys.toList(), ['Transactions']);
      final rows = excel['Transactions'].rows;
      expect(rows.length, 3);
      expect(rows[0].map((c) => c?.value.toString()).take(3), ['Date', 'Type', 'Category']);
      expect(rows[1][0]!.value.toString(), '2026-11-02');
      expect(rows[1][8]!.value.toString(), 'Pay');
      // Amounts are real numbers, not text (a whole amount may come back as an integer).
      num numberAt(int row, int col) => switch (rows[row][col]!.value) {
            DoubleCellValue(:final value) => value,
            IntCellValue(:final value) => value,
            final other => fail('not a number: $other'),
          };
      expect(numberAt(1, 6), 35000.5);
      expect(numberAt(2, 7), 15);
      expect(rows[2][5]!.value.toString(), 'Bank');
    });

    test('text that looks like a formula stays text', () {
      final t = table([tx(TxType.expense, DateTime(2026, 11, 9), 100, note: '=1+1')]);
      final cell = Excel.decodeBytes(buildXlsx(t, sheetName: 'Transactions'))['Transactions'].rows[1][8]!;
      expect(cell.value, isA<TextCellValue>());
      expect(cell.value.toString(), '=1+1');
    });

    test('an empty export is still a valid workbook with the header row', () {
      final rows = Excel.decodeBytes(buildXlsx(table(const []), sheetName: 'Transactions'))['Transactions'].rows;
      expect(rows.length, 1);
    });
  });

  test('tag names by transaction come back sorted and only for tagged transactions', () async {
    final db = AppDatabase(NativeDatabase.memory());
    addTearDown(db.close);
    final accounts = DriftAccountRepository(db);
    final groups = await accounts.watchGroups().first;
    final acct = await accounts.addAccount(AccountDraft(groupId: groups.first.id, name: 'Wallet'));
    final tags = DriftTagRepository(db);
    final txs = DriftTransactionRepository(db, FakeAttachmentFiles());
    final work = await tags.add('work'), alpha = await tags.add('Alpha');
    final tagged = await txs.add(TxDraft(type: TxType.expense, date: DateTime(2026, 11, 1), amount: 1, accountId: acct, tagIds: [work, alpha]));
    final plain = await txs.add(TxDraft(type: TxType.expense, date: DateTime(2026, 11, 1), amount: 1, accountId: acct));
    final map = await tags.tagNamesByTransaction();
    expect(map[tagged], ['Alpha', 'work']);
    expect(map.containsKey(plain), isFalse);
  });
}
