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

  /// Whole units only, for glanceable places such as widgets: 1234.56 -> "₱1,235".
  String whole(int minor) => '${minor < 0 && (minor.abs() / 100).round() > 0 ? '-' : ''}${currency.symbol}${_whole.format((minor.abs() / 100).round())}';

  /// Shortest form: whole units, then k / M (see [compact]): 17622000 -> "₱176.2k".
  String short(int minor) => '${compact(minor).startsWith('-') ? '-' : ''}${currency.symbol}${compact(minor.abs())}';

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
  if (v != null) return v;
  return evalMoneyExpression(cleaned);
}

/// True when [text] looks like a formula (e.g. "12.5*3+4") rather than a plain number.
bool looksLikeFormula(String text) => RegExp(r'[+*/()x×÷]|.-').hasMatch(text.trim());

/// Evaluates a simple formula such as "(120+30)/3" or "19.99*2" into minor units (rounded to the
/// nearest cent). Supports + - * / x × ÷, brackets and a leading minus. Returns null if invalid.
int? evalMoneyExpression(String input) {
  final src = input.replaceAll(RegExp(r'[\s,=]'), '').replaceAll(RegExp('[x×X]'), '*').replaceAll('÷', '/');
  if (src.isEmpty || !RegExp(r'^[0-9.+\-*/()]+$').hasMatch(src)) return null;
  final p = _FormulaParser(src);
  final v = p.expr();
  if (v == null || p.i != src.length || !v.isFinite || v.abs() > 1e12) return null;
  return (v * 100).round();
}

class _FormulaParser {
  _FormulaParser(this.src);
  final String src;
  int i = 0;

  double? expr() {
    var v = term();
    while (v != null && i < src.length && (src[i] == '+' || src[i] == '-')) {
      final op = src[i++];
      final r = term();
      if (r == null) return null;
      v = op == '+' ? v + r : v - r;
    }
    return v;
  }

  double? term() {
    var v = factor();
    while (v != null && i < src.length && (src[i] == '*' || src[i] == '/')) {
      final op = src[i++];
      final r = factor();
      if (r == null) return null;
      v = op == '*' ? v * r : v / r;
    }
    return v;
  }

  double? factor() {
    if (i >= src.length) return null;
    if (src[i] == '-') {
      i++;
      final v = factor();
      return v == null ? null : -v;
    }
    if (src[i] == '(') {
      i++;
      final v = expr();
      if (v == null || i >= src.length || src[i] != ')') return null;
      i++;
      return v;
    }
    final m = RegExp(r'\d+\.?\d*|\.\d+').matchAsPrefix(src, i);
    if (m == null) return null;
    i = m.end;
    return double.tryParse(m.group(0)!);
  }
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

/// A rate as people write it: at most 6 significant digits, no trailing zeros ("58", "63.017", "0.0158").
String formatRate(double rate) {
  final text = double.parse(rate.toStringAsPrecision(6)).toString();
  return text.endsWith('.0') ? text.substring(0, text.length - 2) : text;
}
