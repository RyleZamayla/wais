import 'package:wais/core/services/fx_service.dart';
import 'package:wais/core/utils/money.dart';
import 'package:wais/core/utils/period.dart';

/// Exchange rates a test sets up in advance, so nothing touches the network.
///
/// [rates] maps "FROM>TO" to a list of (day, rate). A lookup uses the latest entry on or before the
/// day asked for, like the real service, and returns null when there is none (as when offline).
class FakeFxService implements FxRateService {
  final Map<String, List<(DateTime, double)>> rates = {};

  /// Every lookup made, as "FROM>TO@yyyy-mm-dd".
  final List<String> requests = [];

  /// When true every lookup fails, as if the phone were offline.
  bool offline = false;

  void set(AppCurrency from, AppCurrency to, DateTime day, double rate) {
    (rates['${from.code}>${to.code}'] ??= []).add((dateOnly(day), rate));
  }

  @override
  Future<FxQuote?> rateOn(AppCurrency from, AppCurrency to, DateTime date) async {
    final day = dateOnly(date);
    requests.add('${from.code}>${to.code}@${day.year}-${day.month.toString().padLeft(2, '0')}-${day.day.toString().padLeft(2, '0')}');
    if (offline) return null;
    if (from == to) return FxQuote(1, day);
    final candidates = (rates['${from.code}>${to.code}'] ?? const []).where((e) => !e.$1.isAfter(day)).toList()..sort((a, b) => a.$1.compareTo(b.$1));
    return candidates.isEmpty ? null : FxQuote(candidates.last.$2, candidates.last.$1);
  }
}
