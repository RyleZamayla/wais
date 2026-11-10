import 'package:cashcompass/core/utils/money.dart';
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

  group('CurrencyConverter', () {
    final c = CurrencyConverter({'AUD>PHP': 38.0, 'USD>AUD': 1.5});
    test('direct, inverse and same-currency', () {
      expect(c.convert(10000, AppCurrency.aud, AppCurrency.php), 380000);
      expect(c.convert(380000, AppCurrency.php, AppCurrency.aud), 10000);
      expect(c.convert(500, AppCurrency.usd, AppCurrency.usd), 500);
    });
    test('a missing pair is worked out through the third currency', () {
      expect(c.convert(100, AppCurrency.usd, AppCurrency.php), 5700); // USD -> AUD -> PHP: 1.5 * 38 = 57
    });
    test('returns null when no rate can be worked out', () {
      final onlyOne = CurrencyConverter({'AUD>PHP': 38.0});
      expect(onlyOne.convert(100, AppCurrency.usd, AppCurrency.php), isNull);
      expect(onlyOne.convert(100, AppCurrency.usd, AppCurrency.aud), isNull);
    });
  });
}
