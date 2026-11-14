import 'package:flutter_test/flutter_test.dart';

import 'helpers/app_harness.dart';

Future<void> openMore(WidgetTester tester, String entry) async {
  await tester.tap(find.text('More'));
  await settle(tester);
  await tester.tap(find.text(entry));
  await settle(tester);
}

void main() {
  testWidgets('the main currency changes the symbol shown, and More shows the choice', (tester) async {
    final h = await bootApp(tester);
    await seedAccounts(tester, h.db);
    await openMore(tester, 'Main currency');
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
}
