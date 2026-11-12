import 'dart:convert';
import 'dart:io';

import '../utils/money.dart';
import '../utils/period.dart';

/// An exchange rate and the day it is for. [asOf] can be earlier than the day asked for: banks do
/// not publish rates at weekends or on holidays, so the nearest earlier working day is used.
class FxQuote {
  const FxQuote(this.rate, this.asOf);

  /// How many [to] one [from] was worth.
  final double rate;
  final DateTime asOf;
}

/// Looks up what one currency was worth in another on a given day. Null means "could not find
/// out" (offline, unsupported pair, a bad answer): the caller then asks the user for the rate.
abstract class FxRateService {
  Future<FxQuote?> rateOn(AppCurrency from, AppCurrency to, DateTime date);
}

/// Reads the free Frankfurter service (European Central Bank reference rates). Only the two
/// currency codes and the date are sent; nothing about the user or their money.
class FrankfurterFxService implements FxRateService {
  FrankfurterFxService({this.timeout = const Duration(seconds: 8)});
  final Duration timeout;
  final Map<String, FxQuote> _cache = {};

  @override
  Future<FxQuote?> rateOn(AppCurrency from, AppCurrency to, DateTime date) async {
    if (from == to) return FxQuote(1, dateOnly(date));
    // A date in the future has no rate yet; the latest one is the best answer.
    final today = dateOnly(DateTime.now());
    final day = dateOnly(date).isAfter(today) ? today : dateOnly(date);
    final key = '${from.code}>${to.code}@${_isoDay(day)}';
    final cached = _cache[key];
    if (cached != null) return cached;

    final client = HttpClient()..connectionTimeout = timeout;
    try {
      final uri = Uri.https('api.frankfurter.dev', '/v1/${_isoDay(day)}', {'base': from.code, 'symbols': to.code});
      final request = await client.getUrl(uri).timeout(timeout);
      final response = await request.close().timeout(timeout);
      if (response.statusCode != 200) return null;
      final body = await response.transform(utf8.decoder).join().timeout(timeout);
      final quote = parseFrankfurter(body, to);
      if (quote != null) _cache[key] = quote;
      return quote;
    } catch (_) {
      return null; // offline, timed out or an unexpected answer
    } finally {
      client.close(force: true);
    }
  }
}

String _isoDay(DateTime d) => '${d.year.toString().padLeft(4, '0')}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}';

/// Reads `{"date":"2026-11-06","rates":{"PHP":63.017}}`. Null when it is not that.
FxQuote? parseFrankfurter(String body, AppCurrency to) {
  try {
    final json = jsonDecode(body);
    if (json is! Map) return null;
    final rate = (json['rates'] as Map?)?[to.code];
    final date = DateTime.tryParse('${json['date']}');
    if (rate is! num || rate <= 0 || date == null) return null;
    return FxQuote(rate.toDouble(), dateOnly(date));
  } catch (_) {
    return null;
  }
}
