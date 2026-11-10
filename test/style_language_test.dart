import 'package:cashcompass/core/db/drift_repositories.dart';
import 'package:cashcompass/core/db/providers.dart';
import 'package:cashcompass/core/theme/app_theme.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'helpers/app_harness.dart';

Future<void> openSetting(WidgetTester tester, String entry) async {
  await tester.tap(find.text('More'));
  await settle(tester);
  await tester.tap(find.text(entry));
  await settle(tester);
}

ThemeData themeOf(WidgetTester tester) => Theme.of(tester.element(find.byType(Scaffold).first));

void main() {
  group('accent colour', () {
    test('a saved choice maps to its colour; anything invalid gives the default', () {
      expect(accentFor(null), kAccentChoices.first.color);
      expect(accentFor('2'), kAccentChoices[2].color);
      expect(accentFor('99'), kAccentChoices.first.color);
      expect(accentFor('-1'), kAccentChoices.first.color);
      expect(accentFor('teal'), kAccentChoices.first.color);
    });

    test('text on every accent is readable', () {
      for (final c in kAccentChoices) {
        final theme = AppTheme.dark(accent: c.color);
        final on = theme.colorScheme.onPrimary;
        // Contrast ratio between the accent and the text colour on it.
        double lum(Color x) => x.computeLuminance();
        final hi = lum(c.color) > lum(on) ? lum(c.color) : lum(on);
        final lo = lum(c.color) > lum(on) ? lum(on) : lum(c.color);
        expect((hi + 0.05) / (lo + 0.05), greaterThan(3.0), reason: c.name);
        expect(theme.colorScheme.primary, c.color);
      }
    });

    testWidgets('picking a colour changes the whole app theme and is remembered', (tester) async {
      final h = await bootApp(tester);
      expect(themeOf(tester).colorScheme.primary, kAccentChoices.first.color);
      await openSetting(tester, 'Style');
      await tester.tap(find.byKey(const ValueKey('accent-4'))); // amber
      await settle(tester);
      expect(themeOf(tester).colorScheme.primary, kAccentChoices[4].color);
      expect(await real(tester, () => DriftSettingsRepository(h.db).get('accent')), '4');
      expect(find.byIcon(Icons.check), findsOneWidget); // the chosen one is ticked
      await finish(tester);
    });

    testWidgets('the colour applies to buttons too', (tester) async {
      await bootApp(tester);
      await openSetting(tester, 'Style');
      await tester.tap(find.byKey(const ValueKey('accent-1'))); // indigo
      await settle(tester);
      await tester.tap(find.byTooltip('Back'));
      await settle(tester);
      expect(themeOf(tester).floatingActionButtonTheme.backgroundColor, kAccentChoices[1].color);
      await finish(tester);
    });
  });

  group('language', () {
    test('only supported languages are accepted', () {
      expect(localeOf(null), isNull);
      expect(localeOf({'locale': ''}), isNull);
      expect(localeOf({'locale': 'en'})!.languageCode, 'en');
      expect(localeOf({'locale': 'xx'}), isNull); // no translation: follow the phone instead
    });

    testWidgets('lists the languages the app has, and the phone default', (tester) async {
      final h = await bootApp(tester);
      await openSetting(tester, 'Language Setting');
      expect(find.text('Same as the phone'), findsOneWidget);
      expect(find.text('English'), findsOneWidget);
      expect(find.textContaining('English is the only language for now'), findsOneWidget);
      expect(tester.widget<RadioGroup<String>>(find.byType(RadioGroup<String>)).groupValue, '');

      await tester.tap(find.text('English'));
      await settle(tester);
      expect(await real(tester, () => DriftSettingsRepository(h.db).get('locale')), 'en');
      expect(tester.widget<RadioGroup<String>>(find.byType(RadioGroup<String>)).groupValue, 'en');

      await tester.tap(find.text('Same as the phone'));
      await settle(tester);
      expect(await real(tester, () => DriftSettingsRepository(h.db).get('locale')), '');
      await finish(tester);
    });

    testWidgets('a saved language the app cannot show does not break it', (tester) async {
      final h = await bootApp(tester);
      await real(tester, () => DriftSettingsRepository(h.db).set('locale', 'zz'));
      await settle(tester);
      expect(find.text('More'), findsOneWidget); // still running in English
      await finish(tester);
    });
  });
}
