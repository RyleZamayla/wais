import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:wais/core/utils/money.dart';
import 'package:wais/core/widgets/money_input_formatter.dart';

/// Types [typed] into an empty field one character at a time, as a keyboard would.
TextEditingValue typeIn(String typed, {bool negative = false}) {
  final f = MoneyInputFormatter(allowNegative: negative);
  var v = TextEditingValue.empty;
  for (final ch in typed.split('')) {
    final text = v.text.substring(0, v.selection.baseOffset.clamp(0, v.text.length)) + ch + v.text.substring(v.selection.baseOffset.clamp(0, v.text.length));
    v = f.formatEditUpdate(v, TextEditingValue(text: text, selection: TextSelection.collapsed(offset: v.selection.baseOffset.clamp(0, v.text.length) + 1)));
  }
  return v;
}

void main() {
  test('thousands separators appear as the user types', () {
    expect(typeIn('5').text, '5');
    expect(typeIn('1000').text, '1,000');
    expect(typeIn('1234567').text, '1,234,567');
    expect(typeIn('30000.5').text, '30,000.5');
    expect(typeIn('30000.00').text, '30,000.00');
  });

  test('only two decimals, one point, no letters, no stray zeros', () {
    expect(typeIn('12.345').text, '12.34');
    expect(typeIn('1.2.3').text, '1.23');
    expect(typeIn('1a2b').text, '12');
    expect(typeIn('007').text, '7');
    expect(typeIn('.5').text, '.5');
  });

  test('the cursor stays after what was just typed', () {
    expect(typeIn('1000').selection.baseOffset, 5);
    expect(typeIn('999').selection.baseOffset, 3);
  });

  test('a digit typed in the middle keeps the cursor in place', () {
    final f = MoneyInputFormatter();
    // "1,000" with a 5 typed after the first digit: "15,000" -> cursor after the 5.
    final v = f.formatEditUpdate(
      const TextEditingValue(text: '1,000', selection: TextSelection.collapsed(offset: 1)),
      const TextEditingValue(text: '15,000', selection: TextSelection.collapsed(offset: 2)),
    );
    expect(v.text, '15,000');
    expect(v.selection.baseOffset, 2);
  });

  test('deleting a digit regroups the number', () {
    final f = MoneyInputFormatter();
    final v = f.formatEditUpdate(
      const TextEditingValue(text: '1,000', selection: TextSelection.collapsed(offset: 5)),
      const TextEditingValue(text: '1,00', selection: TextSelection.collapsed(offset: 4)),
    );
    expect(v.text, '100');
  });

  test('a minus sign is allowed only when asked for, and only at the start', () {
    expect(typeIn('-500', negative: true).text, '-500');
    // A minus after a digit is subtraction, so it is kept as a formula ("5-00" = 5 minus 0), not stripped.
    expect(typeIn('5-00', negative: true).text, '5-00');
    expect(typeIn('-500').text, '500');
    expect(typeIn('-1500', negative: true).text, '-1,500');
  });

  test('what the field shows is read back correctly', () {
    expect(parseMinor('30,000.00'), 3000000);
    expect(parseMinor(typeIn('1234.5').text), 123450);
  });
}
