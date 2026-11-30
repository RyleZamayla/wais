import 'package:flutter/material.dart';

import '../../core/theme/app_theme.dart';
import '../../l10n/app_localizations.dart';

/// The privacy policy, written out in the app so it reads in the app's own style. The same text is
/// published at site/privacy.html for the Play Store listing; change both together.
class PrivacyScreen extends StatelessWidget {
  const PrivacyScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context)!;
    final text = Theme.of(context).textTheme;
    final accent = Theme.of(context).colorScheme.primary;
    final sections = <(String, String)>[
      (l.privacyHandlesTitle, l.privacyHandlesBody),
      (l.privacyOnlineTitle, l.privacyOnlineBody),
      (l.privacyNeverTitle, l.privacyNeverBody),
      (l.privacyPermissionsTitle, l.privacyPermissionsBody),
      (l.privacyBackupsTitle, l.privacyBackupsBody),
      (l.privacyDeleteTitle, l.privacyDeleteBody),
      (l.privacyChildrenTitle, l.privacyChildrenBody),
      (l.privacyChangesTitle, l.privacyChangesBody),
      (l.privacyContactTitle, l.privacyContactBody),
    ];
    return Scaffold(
      appBar: AppBar(title: Text(l.privacyTitle)),
      body: ListView(padding: const EdgeInsets.fromLTRB(16, 20, 16, 32), children: [
        Center(
          child: Container(
            width: 72,
            height: 72,
            decoration: BoxDecoration(color: accent.withValues(alpha: 0.14), shape: BoxShape.circle),
            child: Icon(Icons.verified_user_outlined, size: 36, color: accent),
          ),
        ),
        const SizedBox(height: 14),
        Text(l.privacyTitle, textAlign: TextAlign.center, style: text.titleLarge),
        const SizedBox(height: 2),
        Text(l.privacyEffective, textAlign: TextAlign.center, style: text.bodySmall?.copyWith(color: context.mc.muted)),
        const SizedBox(height: 20),
        Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: accent.withValues(alpha: 0.10),
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: accent.withValues(alpha: 0.35)),
          ),
          child: Text(l.privacySummary, style: text.bodyMedium),
        ),
        const SizedBox(height: 12),
        for (final (title, body) in sections)
          Container(
            margin: const EdgeInsets.only(top: 12),
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(color: context.mc.row, borderRadius: BorderRadius.circular(14)),
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(title, style: text.titleMedium),
              const SizedBox(height: 6),
              SelectableText(body, style: text.bodyMedium?.copyWith(height: 1.45)),
            ]),
          ),
      ]),
    );
  }
}
