import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/db/providers.dart';
import '../../core/theme/app_theme.dart';
import '../../core/utils/money.dart';
import '../../l10n/app_localizations.dart';

String currencyName(AppLocalizations l, AppCurrency c) => l.currencyOption(c.code, c.symbol);

/// More > Main Currency Setting. Only the symbol changes; stored amounts are not converted.
class MainCurrencyScreen extends ConsumerWidget {
  const MainCurrencyScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = AppLocalizations.of(context)!;
    final current = ref.watchCurrency();
    return Scaffold(
      appBar: AppBar(title: Text(l.mainCurrency)),
      body: RadioGroup<AppCurrency>(
        groupValue: current,
        onChanged: (v) async {
          if (v == null) return;
          await ref.putSetting(SettingKeys.currency, v.code);
        },
        child: ListView(children: [
          Padding(padding: const EdgeInsets.fromLTRB(16, 8, 16, 8), child: Text(l.mainCurrencyNote, style: TextStyle(color: context.mc.muted))),
          for (final c in AppCurrency.values) RadioListTile<AppCurrency>(value: c, title: Text(currencyName(l, c))),
        ]),
      ),
    );
  }
}
