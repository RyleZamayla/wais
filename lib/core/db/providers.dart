import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../utils/money.dart';
import 'database.dart';
import 'drift_repositories.dart';
import 'repositories.dart';

final databaseProvider = Provider<AppDatabase>((ref) {
  final db = AppDatabase();
  ref.onDispose(db.close);
  return db;
});

final accountRepoProvider = Provider<AccountRepository>((ref) => DriftAccountRepository(ref.watch(databaseProvider)));
final transactionRepoProvider = Provider<TransactionRepository>((ref) => DriftTransactionRepository(ref.watch(databaseProvider)));
final settingsRepoProvider = Provider<SettingsRepository>((ref) => DriftSettingsRepository(ref.watch(databaseProvider)));

final settingsMapProvider = StreamProvider<Map<String, String>>((ref) => ref.watch(settingsRepoProvider).watchAll());

/// Settings keys.
class SettingKeys {
  static const currency = 'currency';
  static const monthStartDay = 'month_start_day';
  static const locale = 'locale';
  static String fxRate(AppCurrency from, AppCurrency to) => 'fx_${from.code}_${to.code}';
}

final currencyProvider = Provider<AppCurrency>((ref) =>
    AppCurrency.fromCode(ref.watch(settingsMapProvider).value?[SettingKeys.currency]));

final moneyFormatterProvider = Provider<MoneyFormatter>((ref) => MoneyFormatter(ref.watch(currencyProvider)));

final monthStartDayProvider = Provider<int>((ref) =>
    int.tryParse(ref.watch(settingsMapProvider).value?[SettingKeys.monthStartDay] ?? '') ?? 1);

/// Rates are user-configured in Settings (e.g. how many PHP per 1 AUD / 1 USD).
final currencyConverterProvider = Provider<CurrencyConverter>((ref) {
  final s = ref.watch(settingsMapProvider).value ?? {};
  final rates = <String, double>{};
  for (final from in AppCurrency.values) {
    for (final to in AppCurrency.values) {
      final v = double.tryParse(s[SettingKeys.fxRate(from, to)] ?? '');
      if (v != null) rates['${from.code}>${to.code}'] = v;
    }
  }
  return CurrencyConverter(rates);
});
