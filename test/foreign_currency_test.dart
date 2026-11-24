import 'package:wais/core/db/drift_repositories.dart';
import 'package:wais/core/db/repositories.dart';
import 'package:wais/core/db/tables.dart';
import 'package:wais/core/services/fx_service.dart';
import 'package:wais/core/utils/money.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'helpers/app_harness.dart';

Finder field(String label) => find.widgetWithText(TextFormField, label);

final today = DateTime.now();
DateTime daysAgo(int n) => DateTime(today.year, today.month, today.day - n);

/// Opens a new transaction and picks the Wallet account (a new transaction starts with no account).
Future<void> openNew(WidgetTester tester) async {
  await tester.tap(find.byTooltip('New transaction'));
  await settle(tester);
  await tester.tap(find.text('Select account').first);
  await settle(tester);
  await tester.tap(find.text('Wallet').last);
  await settle(tester);
}

Future<void> pickCurrency(WidgetTester tester, String code) async {
  await tester.tap(find.byKey(const Key('currencyButton'))); // the currency sign beside the amount
  await settle(tester);
  await tester.tap(find.text(code).last);
  await settle(tester);
}

Future<List<TxRecord>> allTx(WidgetTester tester, Harness h) => real(tester, () => DriftTransactionRepository(h.db, h.files).watchAll().first);

void main() {
  group('the rate service', () {
    test('reads the rate and the day it is for', () {
      final q = parseFrankfurter('{"amount":1.0,"base":"USD","date":"2026-11-06","rates":{"PHP":63.017}}', AppCurrency.php)!;
      expect(q.rate, 63.017);
      expect(q.asOf, DateTime(2026, 11, 6));
    });
    test('anything else is "no rate"', () {
      expect(parseFrankfurter('not json', AppCurrency.php), isNull);
      expect(parseFrankfurter('{"date":"2026-11-06","rates":{}}', AppCurrency.php), isNull);
      expect(parseFrankfurter('{"date":"2026-11-06","rates":{"PHP":0}}', AppCurrency.php), isNull);
      expect(parseFrankfurter('{"rates":{"PHP":50}}', AppCurrency.php), isNull);
    });
    test('the wider list of currencies is there, PHP first', () {
      expect(AppCurrency.values.first, AppCurrency.php);
      expect(AppCurrency.values.map((c) => c.code), containsAll(['USD', 'AUD', 'EUR', 'GBP', 'JPY', 'SGD']));
    });
  });

  testWidgets('a transaction in another currency is stored in PHP with the rate of its date', (tester) async {
    final h = await bootApp(tester);
    await seedAccounts(tester, h.db);
    h.fx.set(AppCurrency.usd, AppCurrency.php, daysAgo(30), 55);
    h.fx.set(AppCurrency.usd, AppCurrency.php, daysAgo(0), 58);
    await openNew(tester);
    await tester.enterText(field('Amount'), '100');
    await pickCurrency(tester, 'USD');

    expect(tester.widget<TextFormField>(field('1 USD =')).controller!.text, '58'); // the rate for the chosen (today's) date
    expect(find.text('Counts as ₱5,800.00'), findsOneWidget);

    await tester.tap(find.text('Save'));
    await settle(tester);
    final tx = (await allTx(tester, h)).single;
    expect(tx.amount, 580000); // PHP centavos: what budgets and totals use
    expect(tx.foreignAmount, 10000);
    expect(tx.foreignCurrency, 'USD');
    expect(tx.fxRate, 58);
    expect(find.text('Wallet · \$100.00 at 58'), findsOneWidget); // the list shows what was actually paid
    await finish(tester);
  });

  testWidgets('changing the date looks up the rate for that date, unless you typed your own', (tester) async {
    final h = await bootApp(tester);
    await seedAccounts(tester, h.db);
    h.fx.set(AppCurrency.usd, AppCurrency.php, daysAgo(40), 55);
    h.fx.set(AppCurrency.usd, AppCurrency.php, daysAgo(0), 58);
    await openNew(tester);
    await tester.enterText(field('Amount'), '100');
    await pickCurrency(tester, 'USD');
    final rate = tester.widget<TextFormField>(field('1 USD =')).controller!;
    expect(rate.text, '58');

    // Move the date back to an earlier month: the rate follows.
    await tester.tap(find.text('Date'));
    await settle(tester);
    await tester.tap(find.byIcon(Icons.chevron_left).first);
    await settle(tester);
    await tester.tap(find.text('15').first);
    await tester.tap(find.text('OK'));
    await settle(tester);
    expect(h.fx.requests.length, 2);
    expect(h.fx.requests.last, isNot(h.fx.requests.first)); // a lookup for the new date
    expect(h.fx.requests.last, endsWith('-15'));

    // Typing a rate protects it from the next date change.
    await tester.enterText(field('1 USD ='), '60');
    await settle(tester);
    expect(find.text('Rate entered by you'), findsOneWidget);
    await tester.tap(find.text('Date'));
    await settle(tester);
    await tester.tap(find.text('16').first);
    await tester.tap(find.text('OK'));
    await settle(tester);
    expect(h.fx.requests.length, 2); // no new lookup
    expect(rate.text, '60');
    await finish(tester);
  });

  testWidgets('offline, it falls back to the rate you last used, and says so', (tester) async {
    final h = await bootApp(tester);
    final ids = await seedAccounts(tester, h.db);
    await real(tester, () => DriftTransactionRepository(h.db, h.files).add(TxDraft(
          type: TxType.expense, date: daysAgo(3), amount: 570000, accountId: ids.wallet,
          foreignAmount: 10000, foreignCurrency: 'USD', fxRate: 57,
        )));
    h.fx.offline = true;
    await openNew(tester);
    await pickCurrency(tester, 'USD');
    expect(tester.widget<TextFormField>(field('1 USD =')).controller!.text, '57');
    expect(find.textContaining('Your last rate for USD'), findsOneWidget);
    await finish(tester);
  });

  testWidgets('offline with nothing to fall back on, the rate is required', (tester) async {
    final h = await bootApp(tester);
    await seedAccounts(tester, h.db);
    h.fx.offline = true;
    await openNew(tester);
    await tester.enterText(field('Amount'), '20');
    await pickCurrency(tester, 'EUR');
    expect(find.text("Couldn't look up the rate. Enter it yourself."), findsOneWidget);
    await tester.tap(find.text('Save'));
    await settle(tester);
    expect(find.text('Enter the exchange rate'), findsOneWidget);
    expect(await allTx(tester, h), isEmpty);

    await tester.enterText(field('1 EUR ='), '62.5');
    await settle(tester);
    expect(find.text('Counts as ₱1,250.00'), findsOneWidget);
    await tester.tap(find.text('Save'));
    await settle(tester);
    final tx = (await allTx(tester, h)).single;
    expect([tx.amount, tx.foreignAmount, tx.foreignCurrency, tx.fxRate], [125000, 2000, 'EUR', 62.5]);
    await finish(tester);
  });

  testWidgets('editing keeps the saved rate and amount, and a plain PHP transaction stays plain', (tester) async {
    final h = await bootApp(tester);
    final ids = await seedAccounts(tester, h.db);
    final repo = DriftTransactionRepository(h.db, h.files);
    h.fx.set(AppCurrency.usd, AppCurrency.php, daysAgo(0), 99); // today's rate differs from the saved one
    final id = await real(tester, () => repo.add(TxDraft(
          type: TxType.expense, date: daysAgo(2), amount: 570000, accountId: ids.wallet, note: 'Hotel',
          foreignAmount: 10000, foreignCurrency: 'USD', fxRate: 57,
        )));
    final plain = await real(tester, () => repo.add(TxDraft(type: TxType.expense, date: daysAgo(1), amount: 12300, accountId: ids.wallet, note: 'Snack')));

    await tester.tap(find.text('Hotel'));
    await settle(tester);
    expect(tester.widget<TextFormField>(field('Amount')).controller!.text, '100.00'); // the USD amount, not the PHP one
    expect(tester.widget<TextFormField>(field('1 USD =')).controller!.text, '57');
    expect(h.fx.requests, isEmpty); // opening to edit does not re-fetch
    await tester.enterText(field('Amount'), '120');
    await settle(tester);
    expect(find.text('Counts as ₱6,840.00'), findsOneWidget);
    await tester.tap(find.text('Save'));
    await settle(tester);
    final edited = (await allTx(tester, h)).firstWhere((t) => t.id == id);
    expect([edited.amount, edited.foreignAmount, edited.fxRate], [684000, 12000, 57]);
    expect((await allTx(tester, h)).firstWhere((t) => t.id == plain).foreignCurrency, isNull);
    await finish(tester);
  });

  testWidgets('switching back to PHP drops the rate; transfers have no currency choice', (tester) async {
    final h = await bootApp(tester);
    await seedAccounts(tester, h.db);
    h.fx.set(AppCurrency.usd, AppCurrency.php, daysAgo(0), 58);
    await openNew(tester);
    await pickCurrency(tester, 'USD');
    expect(field('1 USD ='), findsOneWidget);
    await tester.tap(find.byKey(const Key('currencyButton')));
    await settle(tester);
    await tester.tap(find.text('PHP (main)'));
    await settle(tester);
    expect(field('1 USD ='), findsNothing);
    expect(find.byKey(const Key('currencyButton')), findsOneWidget);

    await tester.tap(find.text('Transfer'));
    await settle(tester);
    expect(find.byKey(const Key('currencyButton')), findsNothing); // the sign is plain on a transfer
    await finish(tester);
  });
}
