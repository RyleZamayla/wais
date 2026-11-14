import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/db/providers.dart';
import '../../core/theme/app_theme.dart';
import '../../l10n/app_localizations.dart';

String _accentName(AppLocalizations l, int i) => [l.accentTeal, l.accentIndigo, l.accentViolet, l.accentPink, l.accentAmber, l.accentSky][i];

/// More > Style: the accent colour.
class StyleScreen extends ConsumerWidget {
  const StyleScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = AppLocalizations.of(context)!;
    final saved = ref.watch(settingsMapProvider).value?[SettingKeys.accent];
    final current = accentFor(saved);
    final isLight = Theme.of(context).brightness == Brightness.light;
    Color swatch(int i) => isLight ? kAccentChoices[i].light : kAccentChoices[i].color;
    return Scaffold(
      appBar: AppBar(title: Text(l.styleSetting)),
      body: ListView(padding: const EdgeInsets.all(16), children: [
        Text(l.themeLabel, style: TextStyle(color: context.mc.muted, fontSize: 12, fontWeight: FontWeight.w600)),
        const SizedBox(height: 8),
        SegmentedButton<ThemeMode>(
          key: const ValueKey('theme-mode'),
          showSelectedIcon: false,
          segments: [
            ButtonSegment(value: ThemeMode.dark, icon: const Icon(Icons.dark_mode_outlined), label: Text(l.themeDark)),
            ButtonSegment(value: ThemeMode.light, icon: const Icon(Icons.light_mode_outlined), label: Text(l.themeLight)),
            ButtonSegment(value: ThemeMode.system, icon: const Icon(Icons.phone_iphone), label: Text(l.themeSystem)),
          ],
          selected: {themeModeFor(ref.watch(settingsMapProvider).value?[SettingKeys.themeMode])},
          onSelectionChanged: (s) => ref.putSetting(SettingKeys.themeMode, s.first.name),
        ),
        const SizedBox(height: 24),
        Text(l.styleIntro, style: TextStyle(color: context.mc.muted)),
        const SizedBox(height: 20),
        Wrap(spacing: 18, runSpacing: 18, children: [
          for (var i = 0; i < kAccentChoices.length; i++)
            Semantics(
              label: _accentName(l, i),
              button: true,
              selected: kAccentChoices[i].color == current,
              child: GestureDetector(
                key: ValueKey('accent-$i'),
                onTap: () => ref.putSetting(SettingKeys.accent, '$i'),
                child: Column(mainAxisSize: MainAxisSize.min, children: [
                  CircleAvatar(
                    radius: 26,
                    backgroundColor: swatch(i),
                    child: kAccentChoices[i].color == current ? Icon(Icons.check, color: isLight ? Colors.white : Colors.black87) : null,
                  ),
                  const SizedBox(height: 6),
                  Text(_accentName(l, i), style: const TextStyle(fontSize: 12)),
                ]),
              ),
            ),
        ]),
      ]),
    );
  }
}

/// More > Language Setting. Lists the languages the app has translations for.
class LanguageScreen extends ConsumerWidget {
  const LanguageScreen({super.key});

  String _name(AppLocalizations l, String code) => code == 'en' ? l.languageName_en : code;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = AppLocalizations.of(context)!;
    final chosen = localeOf(ref.watch(settingsMapProvider).value)?.languageCode ?? '';
    return Scaffold(
      appBar: AppBar(title: Text(l.languageSetting)),
      body: RadioGroup<String>(
        groupValue: chosen,
        onChanged: (v) => ref.putSetting(SettingKeys.locale, v ?? ''),
        child: ListView(children: [
          Padding(padding: const EdgeInsets.fromLTRB(16, 8, 16, 8), child: Text(l.languageIntro, style: TextStyle(color: context.mc.muted))),
          RadioListTile<String>(value: '', title: Text(l.systemDefault)),
          for (final locale in AppLocalizations.supportedLocales)
            RadioListTile<String>(value: locale.languageCode, title: Text(_name(l, locale.languageCode))),
        ]),
      ),
    );
  }
}
