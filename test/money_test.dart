import 'package:wais/core/utils/money.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('MoneyFormatter', () {
    final f = MoneyFormatter(AppCurrency.php);
    test('plain', () {
      expect(f.plain(7167784), '71,677.84');
      expect(f.plain(0), '0.00');
    });
    test('symbol and negatives', () {
      expect(f.withSymbol(260000), '₱2,600.00');
      expect(f.withSymbol(-350000), '-₱3,500.00');
      expect(MoneyFormatter(AppCurrency.aud).withSymbol(1050), r'A$10.50');
    });
  });

  group('parseMinor', () {
    test('parses exactly', () {
      expect(parseMinor('1,234.5'), 123450);
      expect(parseMinor('0.07'), 7);
      expect(parseMinor('19.999'), 1999);
      expect(parseMinor('abc'), isNull);
      expect(parseMinor(''), isNull);
    });
  });
}
