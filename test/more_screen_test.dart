import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:wais/core/widgets/wais_mark.dart';

import 'helpers/app_harness.dart';

void main() {
  // The entry on the More tab and the title of the screen it opens.
  const entries = <(String, String)>[
    ('Transaction Settings', 'Transaction Settings'),
    ('Repeat Setting', 'Repeat Setting'),
    ('Copy-Paste Settings', 'Copy-Paste Settings'),
    ('Income Category Setting', 'Income Category Setting'),
    ('Expenses Category Setting', 'Expenses Category Setting'),
    ('Accounts Setting', 'Account groups'),
    ('Budget Setting', 'Budget Setting'),
    ('Tag Settings', 'Tag Settings'),
    ('Backup', 'Backup'),
    ('Passcode', 'Passcode'),
    ('Main Currency Setting', 'Main Currency Setting'),
    ('Sub Currency Setting', 'Sub Currency Setting'),
    ('Alarm Setting', 'Alarm Setting'),
    ('Style', 'Style'),
    ('Language Setting', 'Language Setting'),
    ('About WAIS', 'About WAIS'),
  ];

  testWidgets('every entry on the More tab opens its screen and comes back', (tester) async {
    await bootApp(tester);
    await tester.tap(find.text('More'));
    await settle(tester);
    for (final (entry, title) in entries) {
      await tester.scrollUntilVisible(find.text(entry), 200, scrollable: find.byType(Scrollable).first);
      await tester.tap(find.text(entry));
      await settle(tester);
      expect(find.descendant(of: find.byType(AppBar), matching: find.text(title)), findsOneWidget, reason: entry);
      expect(tester.takeException(), isNull, reason: entry);
      await tester.tap(find.byTooltip('Back'));
      await settle(tester);
      expect(find.descendant(of: find.byType(AppBar), matching: find.text('Settings')), findsOneWidget, reason: 'back to More after $entry');
    }
    await finish(tester);
  });

  testWidgets('About shows the mark and one explanation for each of its four parts', (tester) async {
    await bootApp(tester);
    await tester.tap(find.text('More'));
    await settle(tester);
    await tester.scrollUntilVisible(find.text('About WAIS'), 200, scrollable: find.byType(Scrollable).first);
    await tester.tap(find.text('About WAIS'));
    await settle(tester);
    expect(find.byType(WaisMark), findsOneWidget);
    expect(find.byType(WaisTile), findsNWidgets(4));
    for (final word in ['Wallet', 'Accounts', 'Income', 'Spending']) {
      expect(find.text(word), findsOneWidget, reason: word);
    }
    expect(find.text('Write it down. Be wais.'), findsOneWidget);
    expect(tester.takeException(), isNull);
    await finish(tester);
  });

  testWidgets('the More tab shows the current choices', (tester) async {
    await bootApp(tester);
    await tester.tap(find.text('More'));
    await settle(tester);
    expect(find.text('PHP (₱)'), findsOneWidget); // main currency
    expect(find.text('None'), findsOneWidget); // sub currency
    expect(find.text('Off'), findsNWidgets(2)); // passcode and the alarm
    await finish(tester);
  });
}
