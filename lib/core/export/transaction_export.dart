import 'dart:convert';

import 'package:excel/excel.dart';

import '../db/repositories.dart';
import '../db/tables.dart';

/// One value in the export table: either text or an amount in minor units (centavos/cents).
/// Amounts stay integers until they are written, so no rounding creeps in.
sealed class ExportCell {
  const ExportCell();
}

class TextCell extends ExportCell {
  const TextCell(this.text);
  final String text;
}

class MoneyCell extends ExportCell {
  const MoneyCell(this.minor);
  final int minor;
}

/// Column titles and words used in the file, so the export follows the app language.
class ExportLabels {
  const ExportLabels({
    required this.date, required this.type, required this.category, required this.subcategory,
    required this.account, required this.toAccount, required this.amount, required this.fee,
    required this.note, required this.description, required this.tags, required this.bookmarked,
    required this.yes, required this.income, required this.expense, required this.transfer,
    required this.sheetName,
  });
  final String date, type, category, subcategory, account, toAccount, amount, fee, note, description, tags, bookmarked;
  final String yes, income, expense, transfer;
  final String sheetName;
}

class ExportTable {
  const ExportTable(this.headers, this.rows);
  final List<String> headers;
  final List<List<ExportCell>> rows;
}

/// Turns transactions into rows, oldest first. [currencyCode] is shown in the amount headers.
ExportTable buildExportTable({
  required Iterable<TxRecord> txs,
  required Map<int, CategoryInfo> categories,
  required Map<int, AccountInfo> accounts,
  required Map<int, List<String>> tagNames,
  required String currencyCode,
  required ExportLabels labels,
}) {
  String two(int v) => v.toString().padLeft(2, '0');
  String isoDate(DateTime d) => '${d.year.toString().padLeft(4, '0')}-${two(d.month)}-${two(d.day)}';
  String accountName(int? id) => id == null ? '' : (accounts[id]?.name ?? '');

  final sorted = txs.toList()
    ..sort((a, b) {
      final byDate = a.date.compareTo(b.date);
      return byDate != 0 ? byDate : a.id.compareTo(b.id);
    });

  final rows = <List<ExportCell>>[];
  for (final t in sorted) {
    final cat = categories[t.categoryId];
    final parent = cat?.parentId == null ? null : categories[cat!.parentId];
    // A subcategory is written as its parent in "Category" and itself in "Subcategory".
    final categoryName = t.type == TxType.transfer ? '' : (parent?.name ?? cat?.name ?? '');
    final subcategoryName = t.type == TxType.transfer || parent == null ? '' : cat!.name;
    final typeLabel = switch (t.type) {
      TxType.income => labels.income,
      TxType.expense => labels.expense,
      TxType.transfer => labels.transfer,
    };
    // The fee only exists for transfers; leave the cell empty otherwise.
    final ExportCell feeCell = t.type == TxType.transfer && t.feeMinor > 0 ? MoneyCell(t.feeMinor) : const TextCell('');
    rows.add([
      TextCell(isoDate(t.date)),
      TextCell(typeLabel),
      TextCell(categoryName),
      TextCell(subcategoryName),
      TextCell(accountName(t.accountId)),
      TextCell(t.type == TxType.transfer ? accountName(t.toAccountId) : ''),
      MoneyCell(t.amount),
      feeCell,
      TextCell(t.note ?? ''),
      TextCell(t.description ?? ''),
      TextCell((tagNames[t.id] ?? const []).join(', ')),
      TextCell(t.bookmarked ? labels.yes : ''),
    ]);
  }

  return ExportTable([
    labels.date, labels.type, labels.category, labels.subcategory, labels.account, labels.toAccount,
    '${labels.amount} ($currencyCode)', '${labels.fee} ($currencyCode)',
    labels.note, labels.description, labels.tags, labels.bookmarked,
  ], rows);
}

/// "1234.50" from 123450, using integer arithmetic only.
String formatMinorPlain(int minor) {
  final abs = minor.abs();
  return '${minor < 0 ? '-' : ''}${abs ~/ 100}.${(abs % 100).toString().padLeft(2, '0')}';
}

/// A text cell that starts with one of these would be run as a formula by Excel or Sheets
/// when a CSV is opened, so it gets a leading apostrophe.
final RegExp _formulaStart = RegExp(r'^[=+\-@\t\r]');

String _csvField(String v) {
  final safe = _formulaStart.hasMatch(v) ? "'$v" : v;
  return (safe.contains(',') || safe.contains('"') || safe.contains('\n') || safe.contains('\r'))
      ? '"${safe.replaceAll('"', '""')}"'
      : safe;
}

/// CSV text: comma separated, CRLF line ends, quoted where needed (RFC 4180).
String buildCsv(ExportTable table) {
  final lines = <String>[
    table.headers.map(_csvField).join(','),
    for (final row in table.rows)
      row.map((c) => switch (c) { TextCell(:final text) => _csvField(text), MoneyCell(:final minor) => formatMinorPlain(minor) }).join(','),
  ];
  return '${lines.join('\r\n')}\r\n';
}

/// UTF-8 bytes with a byte order mark, so Excel opens accented and non-Latin text correctly.
List<int> buildCsvBytes(ExportTable table) => [0xEF, 0xBB, 0xBF, ...utf8.encode(buildCsv(table))];

/// An .xlsx workbook with one sheet. Text is stored as text (never as a formula) and
/// amounts as numbers with two decimals.
List<int> buildXlsx(ExportTable table, {required String sheetName}) {
  final excel = Excel.createExcel();
  final first = excel.sheets.keys.first;
  if (first != sheetName) excel.rename(first, sheetName);
  final sheet = excel[sheetName];

  sheet.appendRow([for (final h in table.headers) TextCellValue(h)]);
  for (var c = 0; c < table.headers.length; c++) {
    sheet.cell(CellIndex.indexByColumnRow(columnIndex: c, rowIndex: 0)).cellStyle = CellStyle(bold: true);
  }
  for (var r = 0; r < table.rows.length; r++) {
    final row = table.rows[r];
    sheet.appendRow([
      for (final c in row)
        switch (c) { TextCell(:final text) => TextCellValue(text), MoneyCell(:final minor) => DoubleCellValue(minor / 100) },
    ]);
    for (var c = 0; c < row.length; c++) {
      if (row[c] is MoneyCell) {
        sheet.cell(CellIndex.indexByColumnRow(columnIndex: c, rowIndex: r + 1)).cellStyle = CellStyle(numberFormat: NumFormat.standard_2);
      }
    }
  }
  return excel.encode()!;
}
