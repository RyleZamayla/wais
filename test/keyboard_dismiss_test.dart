import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'helpers/app_harness.dart';

Finder field(String label) => find.widgetWithText(TextFormField, label);

bool get editingText => FocusManager.instance.primaryFocus?.context?.findAncestorWidgetOfExactType<EditableText>() != null;

Future<void> openForm(WidgetTester tester) async {
  await tester.tap(find.byTooltip('New transaction'));
  await settle(tester);
}

/// A tap on blank space below the form content (and above the docked keypad), as a person would do to close the keyboard.
Future<void> tapBlankSpace(WidgetTester tester) async {
  await tester.tapAt(const Offset(400, 1450));
  await settle(tester);
}

void main() {
  testWidgets('tapping empty space dismisses the keyboard', (tester) async {
    final h = await bootApp(tester);
    await seedAccounts(tester, h.db);
    await openForm(tester);
    await tester.tap(field('Amount'));
    await settle(tester);
    expect(editingText, isTrue);

    await tapBlankSpace(tester);
    expect(editingText, isFalse);
    await finish(tester);
  });

  testWidgets('tapping a control still works while the keyboard is open', (tester) async {
    final h = await bootApp(tester);
    await seedAccounts(tester, h.db);
    await openForm(tester);
    await tester.tap(field('Amount'));
    await settle(tester);

    await tester.tap(find.text('No category')); // opens the picker, not swallowed by the dismiss handler
    await settle(tester);
    expect(find.text('Select category'), findsOneWidget);
    await finish(tester);
  });

  testWidgets('leaving the amount shows exactly what will be saved', (tester) async {
    final h = await bootApp(tester);
    await seedAccounts(tester, h.db);
    await openForm(tester);

    Future<String> typeAndLeave(String text) async {
      await tester.enterText(field('Amount'), text);
      await tapBlankSpace(tester);
      return tester.widget<TextFormField>(field('Amount')).controller!.text;
    }

    expect(await typeAndLeave('75'), '75.00');
    expect(await typeAndLeave('1,234.5'), '1,234.50'); // separators stay in the shown amount
    expect(await typeAndLeave('19.999'), '19.99'); // extra decimals are cut, not rounded, when saved
    expect(await typeAndLeave('0'), '0'); // left as typed so the validation message can explain it
    await finish(tester);
  });

  testWidgets('a transfer fee of zero clears itself when leaving the field', (tester) async {
    final h = await bootApp(tester);
    await seedAccounts(tester, h.db);
    await openForm(tester);
    await tester.tap(find.text('Transfer').first);
    await settle(tester);
    await tester.enterText(field('Fee (optional)'), '0');
    await tapBlankSpace(tester);
    expect(tester.widget<TextFormField>(field('Fee (optional)')).controller!.text, '');
    await tester.enterText(field('Fee (optional)'), '5');
    await tapBlankSpace(tester);
    expect(tester.widget<TextFormField>(field('Fee (optional)')).controller!.text, '5.00');
    await finish(tester);
  });

  testWidgets('the same dismiss works on the account form', (tester) async {
    await bootApp(tester);
    await tester.tap(find.text('Accounts'));
    await settle(tester);
    await tester.tap(find.byTooltip('Add account'));
    await settle(tester);
    await tester.tap(field('Opening balance'));
    await settle(tester);
    expect(editingText, isTrue);
    await tapBlankSpace(tester);
    expect(editingText, isFalse);
    await finish(tester);
  });
}
