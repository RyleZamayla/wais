import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';

import '../../core/db/providers.dart';
import '../../core/theme/app_theme.dart';
import '../../core/utils/period.dart';
import '../../l10n/app_localizations.dart';

/// More > Transaction Settings: which day a month starts on, and which day a week starts on.
class TransactionSettingsScreen extends ConsumerWidget {
  const TransactionSettingsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = AppLocalizations.of(context)!;
    final startDay = ref.watchMonthStartDay();
    final firstWeekday = ref.watchFirstWeekday();
    final locale = Localizations.localeOf(context).toString();
    final m = monthOf(DateTime.now(), startDay: startDay);
    final range = monthRange(m.year, m.month, startDay: startDay);
    final fmt = DateFormat.MMMd(locale);

    return Scaffold(
      appBar: AppBar(title: Text(l.transactionSettings)),
      body: ListView(padding: const EdgeInsets.fromLTRB(16, 8, 16, 32), children: [
        DropdownButtonFormField<int>(
          key: ValueKey('start-$startDay'),
          initialValue: startDay,
          decoration: InputDecoration(labelText: l.monthStartsOn),
          items: [for (var d = 1; d <= 31; d++) DropdownMenuItem(value: d, child: Text(l.dayNumber(d)))],
          onChanged: (v) {
            if (v != null) ref.putSetting(SettingKeys.monthStartDay, '$v');
          },
        ),
        Padding(
          padding: const EdgeInsets.fromLTRB(4, 8, 4, 0),
          child: Text(l.monthStartHelp, style: const TextStyle(color: AppColors.muted, fontSize: 12)),
        ),
        Padding(
          padding: const EdgeInsets.fromLTRB(4, 8, 4, 0),
          child: Text('${l.periodPreview} ${l.periodRange(fmt.format(range.start), fmt.format(range.end.subtract(const Duration(days: 1))))}', style: const TextStyle(fontSize: 13)),
        ),
        const SizedBox(height: 24),
        Text(l.weekStartsOn, style: const TextStyle(color: AppColors.muted, fontSize: 12)),
        RadioGroup<int>(
          groupValue: firstWeekday,
          onChanged: (v) {
            if (v != null) ref.putSetting(SettingKeys.firstWeekday, '$v');
          },
          child: Column(children: [
            RadioListTile<int>(value: DateTime.sunday, title: Text(l.sunday)),
            RadioListTile<int>(value: DateTime.monday, title: Text(l.monday)),
          ]),
        ),
      ]),
    );
  }
}
