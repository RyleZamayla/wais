import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';

import '../../core/constants.dart';
import '../../core/db/providers.dart';
import '../../core/db/repositories.dart';
import '../../core/export/transaction_export.dart';
import '../../core/theme/app_theme.dart';
import '../../core/utils/period.dart';
import '../../l10n/app_localizations.dart';
import 'transaction_providers.dart';

enum ExportScope { month, year, all }

enum ExportFormat { xlsx, csv }

Future<void> showExportSheet(BuildContext context) => showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      builder: (_) => const _ExportSheet(),
    );

/// Choose what to export (the month on screen, its year, or everything) and the file format,
/// then hand the file to the share sheet. An active Trans filter applies.
class _ExportSheet extends ConsumerStatefulWidget {
  const _ExportSheet();

  @override
  ConsumerState<_ExportSheet> createState() => _ExportSheetState();
}

class _ExportSheetState extends ConsumerState<_ExportSheet> {
  ExportScope _scope = ExportScope.month;
  bool _busy = false;
  bool _failed = false;

  List<TxRecord> _selected() {
    final all = ref.watchFilteredTransactions(); // oldest first, filter applied
    final startDay = ref.watchMonthStartDay();
    final month = ref.watch(selectedMonthProvider);
    switch (_scope) {
      case ExportScope.all:
        return all;
      case ExportScope.month:
        final r = ref.watchMonthRange();
        return all.where((t) => r.contains(dateOnly(t.date))).toList();
      case ExportScope.year:
        final start = monthRange(month.year, 1, startDay: startDay).start;
        final end = monthRange(month.year, 12, startDay: startDay).end;
        return all.where((t) => !dateOnly(t.date).isBefore(start) && dateOnly(t.date).isBefore(end)).toList();
    }
  }

  String _fileStem() {
    final m = ref.read(selectedMonthProvider);
    final base = kAppName.toLowerCase();
    return switch (_scope) {
      ExportScope.month => '$base-${m.year}-${m.month.toString().padLeft(2, '0')}',
      ExportScope.year => '$base-${m.year}',
      ExportScope.all => '$base-all',
    };
  }

  ExportLabels _labels(AppLocalizations l) => ExportLabels(
        date: l.date, type: l.colType, category: l.category, subcategory: l.colSubcategory, account: l.account,
        toAccount: l.colToAccount, amount: l.colAmount, fee: l.colFee, note: l.note, description: l.description,
        tags: l.tags, bookmarked: l.colBookmarked, yes: l.exportYes, income: l.typeIncome, expense: l.typeExpense,
        transfer: l.transferLabel, sheetName: l.exportSheetName,
      );

  Future<void> _export(ExportFormat format, List<TxRecord> txs, Rect? origin) async {
    final l = AppLocalizations.of(context)!;
    setState(() {
      _busy = true;
      _failed = false;
    });
    try {
      final lookup = TxLookup(
        {for (final c in ref.read(allCategoriesProvider).value ?? const <CategoryInfo>[]) c.id: c},
        {for (final a in ref.read(accountsProvider).value ?? const <AccountInfo>[]) a.id: a},
      );
      final tagNames = await ref.read(tagRepoProvider).tagNamesByTransaction();
      final table = buildExportTable(
        txs: txs,
        categories: lookup.categories,
        accounts: lookup.accounts,
        tagNames: tagNames,
        currencyCode: currencyOf(ref.read(settingsMapProvider).value).code,
        labels: _labels(l),
      );
      final stem = _fileStem();
      final sharer = ref.read(fileSharerProvider);
      if (format == ExportFormat.xlsx) {
        await sharer.shareFile(
          fileName: '$stem.xlsx',
          bytes: buildXlsx(table, sheetName: l.exportSheetName),
          mimeType: 'application/vnd.openxmlformats-officedocument.spreadsheetml.sheet',
          origin: origin,
        );
      } else {
        await sharer.shareFile(fileName: '$stem.csv', bytes: buildCsvBytes(table), mimeType: 'text/csv', origin: origin);
      }
      if (mounted) Navigator.pop(context);
    } catch (_) {
      if (mounted) {
        setState(() {
          _busy = false;
          _failed = true;
        });
      }
    }
  }

  Rect? _originOf(BuildContext context) {
    final box = context.findRenderObject();
    return box is RenderBox && box.hasSize ? box.localToGlobal(Offset.zero) & box.size : null;
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context)!;
    final locale = Localizations.localeOf(context).toString();
    final month = ref.watch(selectedMonthProvider);
    final txs = _selected();
    final filterOn = ref.watch(txFilterProvider).isActive;
    final canExport = txs.isNotEmpty && !_busy;

    return SafeArea(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
        child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text(l.exportTitle, style: Theme.of(context).textTheme.titleMedium),
          const SizedBox(height: 14),
          SegmentedButton<ExportScope>(
            showSelectedIcon: false,
            segments: [
              ButtonSegment(value: ExportScope.month, label: Text(DateFormat.yMMM(locale).format(month))),
              ButtonSegment(value: ExportScope.year, label: Text('${month.year}')),
              ButtonSegment(value: ExportScope.all, label: Text(l.exportAllTime)),
            ],
            selected: {_scope},
            onSelectionChanged: _busy ? null : (s) => setState(() => _scope = s.first),
          ),
          const SizedBox(height: 12),
          Text(txs.isEmpty ? l.exportNothing : l.transactionsCount(txs.length), style: const TextStyle(color: AppColors.muted)),
          if (filterOn)
            Padding(
              padding: const EdgeInsets.only(top: 6),
              child: Text(l.exportFilterNote, style: const TextStyle(color: Color(0xFFFFB454), fontSize: 12)),
            ),
          if (_failed)
            Padding(padding: const EdgeInsets.only(top: 6), child: Text(l.exportFailed, style: const TextStyle(color: AppColors.expenseRed, fontSize: 12))),
          const SizedBox(height: 16),
          Row(children: [
            Expanded(
              child: Builder(
                builder: (btn) => FilledButton.icon(
                  onPressed: canExport ? () => _export(ExportFormat.xlsx, txs, _originOf(btn)) : null,
                  icon: _busy ? const SizedBox(width: 16, height: 16, child: CircularProgressIndicator(strokeWidth: 2)) : const Icon(Icons.table_chart_outlined),
                  label: Text(l.exportFormatXlsx),
                ),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Builder(
                builder: (btn) => OutlinedButton.icon(
                  onPressed: canExport ? () => _export(ExportFormat.csv, txs, _originOf(btn)) : null,
                  icon: const Icon(Icons.description_outlined),
                  label: Text(l.exportFormatCsv),
                ),
              ),
            ),
          ]),
        ]),
      ),
    );
  }
}
