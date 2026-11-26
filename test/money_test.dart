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

  group('MoneyFormatter for glanceable places', () {
    final f = MoneyFormatter(AppCurrency.php);
    test('whole drops the cents and rounds', () {
      expect(f.whole(48500), '₱485');
      expect(f.whole(1400036), '₱14,000');
      expect(f.whole(12350), '₱124'); // 123.50 rounds up
      expect(f.whole(-250000), '-₱2,500');
      expect(f.whole(0), '₱0');
      expect(f.whole(-20), '₱0'); // not "-₱0"
    });
    test('short adds k and M', () {
      expect(f.short(17622000), '₱176.2k');
      expect(f.short(30000000), '₱300k');
      expect(f.short(100000), '₱1,000');
      expect(f.short(250000000), '₱2.5M');
      expect(f.short(-1250000), '-₱12.5k');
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
