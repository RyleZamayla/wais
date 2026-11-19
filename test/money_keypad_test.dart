import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:wais/core/widgets/money_keypad.dart';

void main() {
  Future<TextEditingController> pump(WidgetTester t) async {
    final c = TextEditingController();
    await t.pumpWidget(MaterialApp(home: Scaffold(bottomNavigationBar: MoneyKeypad(controller: c))));
    return c;
  }

  testWidgets('keys build a formula, = resolves it, delete removes', (t) async {
    final c = await pump(t);
    for (final k in ['1', '2', '+', '3']) {
      await t.tap(find.text(k));
    }
    expect(c.text, '12+3');
    await t.tap(find.text('='));
    expect(c.text, '15.00');
    await t.tap(find.byIcon(Icons.backspace_outlined));
    expect(c.text, '15.0');
  });

  _operatorTests();

  testWidgets('thousands comma does not trap delete', (t) async {
    final c = await pump(t);
    for (final k in ['1', '2', '3', '4']) {
      await t.tap(find.text(k));
    }
    expect(c.text, '1,234');
    await t.tap(find.byIcon(Icons.backspace_outlined));
    expect(c.text, '123');
  });
}

void _operatorTests() {
  testWidgets('an operator on an empty field is ignored and a second operator replaces the first', (t) async {
    final c = TextEditingController();
    await t.pumpWidget(MaterialApp(home: Scaffold(bottomNavigationBar: MoneyKeypad(controller: c))));
    await t.tap(find.text('+'));
    expect(c.text, '');
    await t.tap(find.text('5'));
    await t.tap(find.text('+'));
    await t.tap(find.text('×'));
    expect(c.text, '5×');
    await t.tap(find.text('2'));
    await t.tap(find.text('='));
    expect(c.text, '10.00');
  });
}
