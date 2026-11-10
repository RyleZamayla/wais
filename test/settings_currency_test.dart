import 'package:cashcompass/core/db/drift_repositories.dart';
import 'package:cashcompass/core/utils/money.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'helpers/app_harness.dart';

Future<void> openMore(WidgetTester tester, String entry) async {
  await tester.tap(find.text('More'));
  await settle(tester);
  await tester.tap(find.text(entry));
  await settle(tester);
}

void main() {
  group('currency converter', () {
    test('uses the pair, its reverse, or a path through the third currency', () {
      final c = CurrencyConverter({'USD>PHP': 58.0, 'USD>AUD': 1.5});
      expect(c.rate(AppCurrency.usd, AppCurrency.php), 58);
      expect(c.rate(AppCurrency.php, AppCurrency.usd), closeTo(1 / 58, 1e-12));
      expect(c.rate(AppCurrency.aud, AppCurrency.php), closeTo(58 / 1.5, 1e-9)); // AUD -> USD -> PHP
      expect(c.rate(AppCurrency.php, AppCurrency.aud), closeTo(1.5 / 58, 1e-9));
      expect(c.convert(15000, AppCurrency.aud, AppCurrency.usd), 10000);
    });
    test('no rate when it cannot be worked out', () {
      expect(CurrencyConverter({'USD>PHP': 58.0}).rate(AppCurrency.aud, AppCurrency.php), isNull);
      expect(CurrencyConverter(const {}).convert(100, AppCurrency.php, AppCurrency.usd), isNull);
      expect(CurrencyConverter({'AUD>PHP': 0.0}).rate(AppCurrency.aud, AppCurrency.php), isNull); // zero is not a rate
    });
    test('a direct rate beats a path through another currency', () {
      final c = CurrencyConverter({'AUD>PHP': 40.0, 'AUD>USD': 0.5, 'USD>PHP': 50.0});
      expect(c.rate(AppCurrency.aud, AppCurrency.php), 40);
    });
  });

  testWidgets('the main currency changes the symbol shown, and More shows the choice', (tester) async {
    final h = await bootApp(tester);
    await seedAccounts(tester, h.db);
    await openMore(tester, 'Main Currency Setting');
    expect(find.textContaining('Amounts you have already recorded are not converted'), findsOneWidget);
    await tester.tap(find.text('AUD (A\$)'));
    await settle(tester);
    await tester.tap(find.byTooltip('Back'));
    await settle(tester);
    expect(find.text('AUD (A\$)'), findsOneWidget); // the subtitle on More
    await tester.tap(find.text('Accounts'));
    await settle(tester);
    expect(find.text('A\$1,000.00'), findsWidgets);
    expect(find.text('₱1,000.00'), findsNothing);
    await finish(tester);
  });

  testWidgets('a sub currency with a rate shows converted amounts', (tester) async {
    final h = await bootApp(tester);
    await seedAccounts(tester, h.db); // Wallet starts with 1,000.00
    await openMore(tester, 'Sub Currency Setting');
    await tester.tap(find.text('AUD (A\$)'));
    await settle(tester);
    expect(find.text('No exchange rate is set for this pair yet.'), findsOneWidget);

    await tester.tap(find.text('Exchange rates'));
    await settle(tester);
    await tester.enterText(find.widgetWithText(TextFormField, '1 AUD ='), '38');
    await settle(tester);
    expect(find.text('1 PHP = 0.02632 AUD'), findsOneWidget); // the reverse, worked out
    await tester.tap(find.text('Save'));
    await settle(tester);
    expect(find.text('Exchange rates saved'), findsOneWidget);
    expect(find.text('No exchange rate is set for this pair yet.'), findsNothing);

    await tester.tap(find.byTooltip('Back'));
    await settle(tester);
    await tester.tap(find.text('Accounts'));
    await settle(tester);
    expect(find.text('≈ A\$26.32'), findsOneWidget); // 1,000.00 / 38
    await finish(tester);
  });

  testWidgets('the transaction form shows the sub currency while typing', (tester) async {
    final h = await bootApp(tester);
    await seedAccounts(tester, h.db);
    final settings = DriftSettingsRepository(h.db);
    await real(tester, () => settings.set('sub_currency', 'USD'));
    await real(tester, () => settings.set('fx_USD_PHP', '50'));
    await settle(tester);
    await tester.tap(find.byTooltip('New transaction'));
    await settle(tester);
    expect(find.textContaining('≈'), findsNothing);
    await tester.enterText(find.widgetWithText(TextFormField, 'Amount'), '1000');
    await settle(tester);
    expect(find.text('≈ \$20.00'), findsOneWidget);
    await finish(tester);
  });

  testWidgets('rates must be above zero, and a sub currency equal to the main one is cleared', (tester) async {
    final h = await bootApp(tester);
    await seedAccounts(tester, h.db);
    await openMore(tester, 'Sub Currency Setting');
    await tester.tap(find.text('Exchange rates'));
    await settle(tester);
    await tester.enterText(find.widgetWithText(TextFormField, '1 AUD ='), '0');
    await tester.tap(find.text('Save'));
    await settle(tester);
    expect(find.text('Enter a rate above zero'), findsOneWidget);
    await tester.tap(find.byTooltip('Back'));
    await settle(tester);

    await tester.tap(find.text('USD (\$)'));
    await settle(tester);
    await tester.tap(find.byTooltip('Back'));
    await settle(tester);
    await tester.tap(find.text('Main Currency Setting'));
    await settle(tester);
    await tester.tap(find.text('USD (\$)')); // main becomes the sub currency
    await settle(tester);
    await tester.tap(find.byTooltip('Back'));
    await settle(tester);
    expect(find.text('None'), findsOneWidget); // the sub currency was cleared
    await finish(tester);
  });
}
