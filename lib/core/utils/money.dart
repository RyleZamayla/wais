import 'package:intl/intl.dart';

/// Supported currencies. Money is always stored as integer minor units.
enum AppCurrency {
  php('PHP', '₱'),
  aud('AUD', r'A$'),
  usd('USD', r'$');

  const AppCurrency(this.code, this.symbol);
  final String code;
  final String symbol;

  static AppCurrency fromCode(String? code) => AppCurrency.values
      .firstWhere((c) => c.code == code, orElse: () => AppCurrency.php);
}

/// The one formatter used everywhere. Amounts are minor units (centavos/cents).
class MoneyFormatter {
  MoneyFormatter(this.currency);
  final AppCurrency currency;

  static final NumberFormat _fmt = NumberFormat('#,##0.00', 'en_US');

  /// "1,234.56" with no symbol.
  String plain(int minor) => _fmt.format(minor / 100);

  /// "₱1,234.56" (negative: "-₱1,234.56").
  String withSymbol(int minor) {
    final abs = minor.abs();
    return '${minor < 0 ? '-' : ''}${currency.symbol}${_fmt.format(abs / 100)}';
  }
}

/// Parses user input such as "1,234.5" into minor units. Returns null if invalid.
int? parseMinor(String input) {
  final cleaned = input.replaceAll(',', '').trim();
  if (cleaned.isEmpty) return null;
  final v = Decimal2.tryParse(cleaned);
  return v;
}

/// Tiny exact decimal parser (avoids double rounding) -> minor units.
class Decimal2 {
  static int? tryParse(String s) {
    final m = RegExp(r'^(-?)(\d+)(?:\.(\d{0,2})\d*)?$').firstMatch(s);
    if (m == null) return null;
    final sign = m.group(1) == '-' ? -1 : 1;
    final whole = int.parse(m.group(2)!);
    final frac = (m.group(3) ?? '').padRight(2, '0');
    return sign * (whole * 100 + int.parse(frac));
  }
}

/// User-configurable conversion. Rates are "how many units of [to] equal 1 unit
/// of [from]", stored as a plain double setting; results round to nearest minor unit.
class CurrencyConverter {
  CurrencyConverter(this._rates);

  /// Key: "FROM>TO", e.g. "AUD>PHP" -> 38.5
  final Map<String, double> _rates;

  double? rate(AppCurrency from, AppCurrency to) {
    if (from == to) return 1;
    final direct = _rates['${from.code}>${to.code}'];
    if (direct != null && direct > 0) return direct;
    final inverse = _rates['${to.code}>${from.code}'];
    if (inverse != null && inverse > 0) return 1 / inverse;
    return null;
  }

  /// Returns null when no rate is configured for the pair.
  int? convert(int minor, AppCurrency from, AppCurrency to) {
    final r = rate(from, to);
    return r == null ? null : (minor * r).round();
  }
}
