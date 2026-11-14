import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:wais/core/theme/app_theme.dart';

void main() {
  test('theme mode defaults to dark and reads saved choices', () {
    expect(themeModeFor(null), ThemeMode.dark);
    expect(themeModeFor('nonsense'), ThemeMode.dark);
    expect(themeModeFor('light'), ThemeMode.light);
    expect(themeModeFor('system'), ThemeMode.system);
  });

  test('both themes carry the money colours and the right brightness', () {
    for (final accent in kAccentChoices.map((c) => c.color)) {
      final light = AppTheme.light(accent: accent);
      final dark = AppTheme.dark(accent: accent);
      expect(light.brightness, Brightness.light);
      expect(dark.brightness, Brightness.dark);
      expect(light.extension<MoneyColors>(), isNotNull);
      expect(dark.extension<MoneyColors>(), isNotNull);
    }
  });
}
