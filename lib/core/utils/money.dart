import 'package:intl/intl.dart';

/// Supported currencies. Money is always stored as integer minor units.
enum AppCurrency {
  php('PHP', '₱'),
  usd('USD', r'$'),
  aud('AUD', r'A$'),
  eur('EUR', '€'),
  gbp('GBP', '£'),
  jpy('JPY', '¥'),
  sgd('SGD', r'S$'),
  cad('CAD', r'C$'),
  nzd('NZD', r'NZ$'),
  hkd('HKD', r'HK$'),
  cny('CNY', 'CN¥');

  const AppCurrency(this.code, this.symbol);
  final String code;
  final String symbol;

  static AppCurrency fromCode(String? code) => AppCurrency.values
      .firstWhere((c) => c.code == code, orElse: () => AppCurrency.php);

  /// The currency with this code, or null when the app does not support it.
  static AppCurrency? tryFromCode(String? code) => AppCurrency.values.where((c) => c.code == code).firstOrNull;
}

/// The one formatter used everywhere. Amounts are minor units (centavos/cents).
class MoneyFormatter {
  MoneyFormatter(this.currency);
  final AppCurrency currency;

  static final NumberFormat _fmt = NumberFormat('#,##0.00', 'en_US');

  /// "1,234.56" with no symbol.
  String plain(int minor) => _fmt.format(minor / 100);

  static final NumberFormat _whole = NumberFormat('#,##0', 'en_US');

  /// Short form for tight spaces such as calendar cells: whole units, then k / M.
  /// 260000 -> "2,600", 1250000 -> "12.5k", 250000000 -> "2.5M", negatives keep the sign.
  String compact(int minor) {
    final units = (minor.abs() / 100).round();
    String oneDecimal(double v) => v.toStringAsFixed(1).replaceFirst(RegExp(r'\.0$'), '');
    final body = units >= 1000000
        ? '${oneDecimal(units / 1000000)}M'
        : units >= 10000
            ? '${oneDecimal(units / 1000)}k'
            : _whole.format(units);
    return minor < 0 && units > 0 ? '-$body' : body;
  }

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

  double? _direct(AppCurrency from, AppCurrency to) {
    final direct = _rates['${from.code}>${to.code}'];
    if (direct != null && direct > 0) return direct;
    final inverse = _rates['${to.code}>${from.code}'];
    if (inverse != null && inverse > 0) return 1 / inverse;
    return null;
  }

  /// How many [to] one [from] is worth. Uses the pair itself, its inverse, or a path through the
  /// third currency (e.g. AUD -> PHP from AUD -> USD and USD -> PHP). Null when none is configured.
  double? rate(AppCurrency from, AppCurrency to) {
    if (from == to) return 1;
    final direct = _direct(from, to);
    if (direct != null) return direct;
    for (final via in AppCurrency.values) {
      if (via == from || via == to) continue;
      final a = _direct(from, via), b = _direct(via, to);
      if (a != null && b != null) return a * b;
    }
    return null;
  }

  /// Returns null when no rate is configured for the pair.
  int? convert(int minor, AppCurrency from, AppCurrency to) {
    final r = rate(from, to);
    return r == null ? null : (minor * r).round();
  }
}

/// A rate as people write it: at most 6 significant digits, no trailing zeros ("58", "63.017", "0.0158").
String formatRate(double rate) {
  final text = double.parse(rate.toStringAsPrecision(6)).toString();
  return text.endsWith('.0') ? text.substring(0, text.length - 2) : text;
}
