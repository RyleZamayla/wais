import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:wais/core/db/drift_repositories.dart';
import 'package:wais/core/db/repositories.dart';
import 'package:wais/core/db/seed.dart';
import 'package:wais/core/db/tables.dart';
import 'package:wais/core/utils/account_summary.dart';

import 'helpers/app_harness.dart';

void main() {
  testWidgets('a transaction in an account history opens for editing, and the edit shows in the history', (tester) async {
    final h = await bootApp(tester);
    final ids = await seedAccounts(tester, h.db);
    final repo = DriftTransactionRepository(h.db, h.files);
    await real(tester, () => repo.add(TxDraft(type: TxType.expense, date: DateTime(2026, 11, 3), amount: 12000, accountId: ids.wallet, note: 'Lunch')));
    await settle(tester);

    await tester.tap(find.text('Accounts').last);
    await settle(tester);
    await tester.tap(find.text('Wallet'));
    await settle(tester);
    expect(find.textContaining('Lunch'), findsOneWidget);

    await tester.tap(find.textContaining('Nov 3'));
    await settle(tester);
    expect(find.text('Edit transaction'), findsOneWidget);
    expect(tester.widget<TextField>(find.widgetWithText(TextField, 'Note')).controller!.text, 'Lunch');

    await tester.enterText(find.widgetWithText(TextField, 'Note'), 'Team lunch');
    await tester.tap(find.text('Save'));
    await settle(tester);

    expect(find.text('Wallet'), findsWidgets); // back on the account's history
    expect(find.textContaining('Team lunch'), findsOneWidget);
    await finish(tester);
  });

  testWidgets('the Accounts header lists what is owed on the card and the loan, as a positive amount', (tester) async {
    final h = await bootApp(tester);
    await real(tester, () => seedSampleData(h.db, today: DateTime(2026, 11, 10)));
    final accounts = await real(tester, () => DriftAccountRepository(h.db).watchAccounts().first);
    final owed = -summarise(accounts).liabilities;
    expect(owed, greaterThan(0));
    await tester.tap(find.text('Accounts').last);
    await settle(tester);

    final whole = (owed ~/ 100).toString().replaceAllMapped(RegExp(r'(\d)(?=(\d{3})+$)'), (m) => '${m[1]},');
    final formatted = '$whole.${(owed % 100).toString().padLeft(2, '0')}'; // the card has centavos from foreign-currency charges
    expect(find.textContaining('Liabilities'), findsOneWidget);
    expect(find.text(formatted), findsOneWidget); // plain, without a minus sign
    expect(find.text('Personal loan'), findsOneWidget);
    expect(find.text('Sample Card'), findsOneWidget);
    await finish(tester);
  });
}
