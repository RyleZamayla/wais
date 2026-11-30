// A long history must not make screens slow to open or scroll: lists build only the rows on screen.
import 'package:drift/drift.dart' show Value;
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:wais/core/db/database.dart';
import 'package:wais/core/db/tables.dart';
import 'package:wais/features/transactions/transaction_widgets.dart';

import 'helpers/app_harness.dart';

Future<void> addHistory(WidgetTester tester, AppDatabase db, int account, int n) => real(tester, () async {
      final start = DateTime(2020, 1, 1);
      await db.batch((b) {
        for (var i = 0; i < n; i++) {
          b.insert(
            db.transactions,
            TransactionsCompanion.insert(
              type: TxType.expense,
              date: start.add(Duration(days: i ~/ 4)),
              amount: 1000 + i,
              accountId: account,
              note: Value(i % 3 == 0 ? 'coffee run' : 'lunch'),
            ),
          );
        }
      });
    });

void main() {
  testWidgets('an account with thousands of entries opens fast and builds only the rows on screen', (tester) async {
    final h = await bootApp(tester);
    final a = await seedAccounts(tester, h.db);
    await addHistory(tester, h.db, a.wallet, 6000);

    await tester.tap(find.text('Accounts').last);
    await settle(tester);
    await tester.tap(find.text('Wallet').first);
    await settle(tester);

    expect(find.text('Current balance'), findsOneWidget);
    // Far fewer rows exist than the 6,000 entries: only what fits on screen (plus a little).
    expect(find.byType(ListTile).evaluate().length, lessThan(60));

    // Scrolling still reaches the very end, where the opening balance is.
    await tester.dragUntilVisible(find.text('Opening balance'), find.byType(ListView).first, const Offset(0, -4000), maxIteration: 400);
    expect(find.text('Opening balance'), findsOneWidget);
    await finish(tester);
  });

  testWidgets('searching a long history builds only the rows on screen', (tester) async {
    final h = await bootApp(tester);
    final a = await seedAccounts(tester, h.db);
    await addHistory(tester, h.db, a.wallet, 4000);

    await tester.tap(find.byTooltip('Search'));
    await settle(tester);
    await tester.enterText(find.byType(TextField), 'coffee');
    await settle(tester);

    final tiles = find.byType(TransactionTile).evaluate().length;
    expect(tiles, greaterThan(0));
    expect(tiles, lessThan(60)); // about 1,300 entries match; only a screenful is built
    await finish(tester);
  });
}
