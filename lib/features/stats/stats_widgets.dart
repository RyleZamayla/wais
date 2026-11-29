import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../../core/db/repositories.dart';
import '../../core/theme/app_theme.dart';
import '../../core/utils/category_icons.dart';
import '../../core/utils/period.dart';
import '../../core/utils/stats.dart';
import '../../core/utils/tx_aggregates.dart';
import '../../l10n/app_localizations.dart';

const Color kTransferFeeColor = Color(0xFFFFB454);

/// The colour of a slice: the category's own colour, grey for "no category", amber for fees.
Color shareColor(int id, Map<int, CategoryInfo> categories) {
  if (id == kTransferFeeId) return kTransferFeeColor;
  final c = categories[id];
  return c == null ? AppColors.muted : Color(c.colorValue);
}

String shareName(AppLocalizations l, int id, Map<int, CategoryInfo> categories) {
  if (id == kTransferFeeId) return l.transferFees;
  return categories[id]?.name ?? l.uncategorised;
}

IconData shareIcon(int id, Map<int, CategoryInfo> categories) {
  if (id == kTransferFeeId) return Icons.swap_horiz;
  final c = categories[id];
  return c == null ? Icons.help_outline : categoryIcon(c.iconIndex);
}

/// "Nov 2026", "Q4 2026", "2026" or "Nov 8 – Nov 14, 2026".
String statsPeriodLabel(BuildContext context, StatsPeriodType type, DateTime anchor, {required int startDay, int firstWeekday = DateTime.sunday, DateRange? custom}) {
  final l = AppLocalizations.of(context)!;
  final locale = Localizations.localeOf(context).toString();
  final labelled = monthOf(anchor, startDay: startDay);
  switch (type) {
    case StatsPeriodType.custom:
      final r = custom ?? statsRange(StatsPeriod(type, anchor));
      final ymd = DateFormat.yMMMd(locale);
      return l.periodRange(ymd.format(r.start), ymd.format(r.end.subtract(const Duration(days: 1))));
    case StatsPeriodType.month:
      return DateFormat.yMMM(locale).format(DateTime(labelled.year, labelled.month));
    case StatsPeriodType.quarter:
      final q = quarterOf(anchor, startDay: startDay);
      return l.quarterLabel(q.quarter, q.year);
    case StatsPeriodType.year:
      return '${labelled.year}';
    case StatsPeriodType.week:
      final range = statsRange(StatsPeriod(type, anchor), startDay: startDay, firstWeekday: firstWeekday);
      final last = range.end.subtract(const Duration(days: 1));
      final md = DateFormat.MMMd(locale);
      return '${l.periodRange(md.format(range.start), md.format(last))}, ${last.year}';
  }
}

String periodTypeName(AppLocalizations l, StatsPeriodType t) => switch (t) {
      StatsPeriodType.week => l.periodWeek,
      StatsPeriodType.month => l.periodMonth,
      StatsPeriodType.quarter => l.periodQuarter,
      StatsPeriodType.year => l.periodYear,
      StatsPeriodType.custom => l.periodCustom,
    };

/// A small coloured pill, e.g. the share of a category.
class ColorBadge extends StatelessWidget {
  const ColorBadge({super.key, required this.text, required this.color});
  final String text;
  final Color color;

  @override
  Widget build(BuildContext context) => Container(
        constraints: const BoxConstraints(minWidth: 46),
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
        alignment: Alignment.center,
        decoration: BoxDecoration(color: color.withValues(alpha: 0.2), borderRadius: BorderRadius.circular(8)),
        child: Text(text, style: TextStyle(fontSize: 13, fontWeight: FontWeight.w700, color: color)),
      );
}
