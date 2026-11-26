import 'package:flutter/material.dart';

import '../../core/theme/app_theme.dart';
import '../../core/widgets/wais_mark.dart';
import '../../l10n/app_localizations.dart';

/// The mark, and what each of its four strokes stands for in the app.
class AboutScreen extends StatelessWidget {
  const AboutScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context)!;
    final text = Theme.of(context).textTheme;
    final parts = <(WaisPart, String, String)>[
      (WaisPart.wallet, l.partWallet, l.partWalletBody),
      (WaisPart.accounts, l.partAccounts, l.partAccountsBody),
      (WaisPart.income, l.partIncome, l.partIncomeBody),
      (WaisPart.spending, l.partSpending, l.partSpendingBody),
    ];
    return Scaffold(
      appBar: AppBar(title: Text(l.aboutTitle)),
      body: ListView(padding: const EdgeInsets.fromLTRB(20, 24, 20, 32), children: [
        const Center(child: WaisMark(size: 112)),
        const SizedBox(height: 20),
        Text(l.aboutTagline, textAlign: TextAlign.center, style: text.titleLarge),
        const SizedBox(height: 8),
        Text(l.aboutIntro, textAlign: TextAlign.center, style: text.bodyMedium?.copyWith(color: context.mc.muted)),
        const SizedBox(height: 28),
        for (final (part, name, body) in parts)
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 10),
            child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
              WaisTile(part, size: 44),
              const SizedBox(width: 16),
              Expanded(
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text(name, style: text.titleMedium?.copyWith(color: part.color)),
                  const SizedBox(height: 2),
                  Text(body, style: text.bodyMedium),
                ]),
              ),
            ]),
          ),
        const SizedBox(height: 20),
        Text(l.aboutPrivate, textAlign: TextAlign.center, style: text.bodySmall?.copyWith(color: context.mc.muted)),
      ]),
    );
  }
}
