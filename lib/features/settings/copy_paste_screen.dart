import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/db/providers.dart';
import '../../core/theme/app_theme.dart';
import '../../l10n/app_localizations.dart';

/// More > Copy-Paste Settings: what is filled in when a transaction is copied.
class CopyPasteScreen extends ConsumerWidget {
  const CopyPasteScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = AppLocalizations.of(context)!;
    Widget row(String title, String key) => SwitchListTile(title: Text(title), value: ref.watchFlag(key), onChanged: (on) => ref.putSetting(key, on ? '1' : '0'));
    return Scaffold(
      appBar: AppBar(title: Text(l.copyPasteSettings)),
      body: ListView(children: [
        Padding(padding: const EdgeInsets.fromLTRB(16, 8, 16, 8), child: Text(l.copyIntro, style: const TextStyle(color: AppColors.muted))),
        row(l.copyAmount, SettingKeys.copyAmount),
        row(l.copyCategory, SettingKeys.copyCategory),
        row(l.copyNote, SettingKeys.copyNote),
        row(l.copyDescription, SettingKeys.copyDescription),
        row(l.copyTags, SettingKeys.copyTags),
      ]),
    );
  }
}
