import 'package:flutter_test/flutter_test.dart';
import 'package:wais/core/utils/money.dart';
import 'package:wais/core/widgets/money_input_formatter.dart';

void main() {
  test('formulas evaluate to minor units', () {
    expect(parseMinor('12.5*3+4'), 4150);
    expect(parseMinor('(120+30)/3'), 5000);
    expect(parseMinor('1,200 x 2'), 240000);
    expect(parseMinor('-5+2'), -300);
    expect(parseMinor('10/0'), isNull);
    expect(parseMinor('5+'), isNull);
    expect(parseMinor('1,234.5'), 123450);
  });

  test('typing = resolves the formula, typing an operator keeps it', () {
    const f = MoneyInputFormatter();
    const empty = TextEditingValue.empty;
    expect(
      f.formatEditUpdate(empty, const TextEditingValue(text: '5+3')).text,
      '5+3',
    );
    expect(
      f.formatEditUpdate(empty, const TextEditingValue(text: '1000*2=')).text,
      '2,000.00',
    );
    expect(
      f
          .formatEditUpdate(
            const TextEditingValue(text: '5+'),
            const TextEditingValue(text: '5+='),
          )
          .text,
      '5+',
    );
    expect(
      f.formatEditUpdate(empty, const TextEditingValue(text: '1234')).text,
      '1,234',
    );
  });
}
