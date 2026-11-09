import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../services/attachment_files.dart';
import '../services/file_sharer.dart';
import '../utils/money.dart';
import 'tables.dart';
import 'database.dart';
import 'drift_repositories.dart';
import 'repositories.dart';

final databaseProvider = Provider<AppDatabase>((ref) {
  final db = AppDatabase();
  ref.onDispose(db.close);
  return db;
});

final accountRepoProvider = Provider<AccountRepository>((ref) => DriftAccountRepository(ref.watch(databaseProvider)));
final categoryRepoProvider = Provider<CategoryRepository>((ref) => DriftCategoryRepository(ref.watch(databaseProvider)));
final attachmentFilesProvider = Provider<AttachmentFiles>((ref) => DeviceAttachmentFiles());
final fileSharerProvider = Provider<FileSharer>((ref) => DeviceFileSharer());
final transactionRepoProvider = Provider<TransactionRepository>(
    (ref) => DriftTransactionRepository(ref.watch(databaseProvider), ref.watch(attachmentFilesProvider)));
final budgetRepoProvider = Provider<BudgetRepository>((ref) => DriftBudgetRepository(ref.watch(databaseProvider)));
final tagRepoProvider = Provider<TagRepository>((ref) => DriftTagRepository(ref.watch(databaseProvider)));
final settingsRepoProvider = Provider<SettingsRepository>((ref) => DriftSettingsRepository(ref.watch(databaseProvider)));

final settingsMapProvider = StreamProvider<Map<String, String>>((ref) => ref.watch(settingsRepoProvider).watchAll());

/// Settings keys.
class SettingKeys {
  static const currency = 'currency';
  static const monthStartDay = 'month_start_day';
  static const locale = 'locale';
  static const lastAccountId = 'last_account_id';
  static String fxRate(AppCurrency from, AppCurrency to) => 'fx_${from.code}_${to.code}';
}

// ---------------------------------------------------------------------------------------------
// Derived settings and lists are plain functions plus WidgetRef helpers, NOT providers built from
// other providers. Riverpod 3.3 pauses the listeners of a page that is covered (another route on
// top, or an inactive tab). If a provider that depends on another provider is stale when the page
// is shown again, it is recomputed in the middle of a build and Flutter raises "setState() called
// during build". Widgets that watch the base providers directly are not affected.
// ---------------------------------------------------------------------------------------------

AppCurrency currencyOf(Map<String, String>? settings) => AppCurrency.fromCode(settings?[SettingKeys.currency]);

MoneyFormatter moneyOf(Map<String, String>? settings) => MoneyFormatter(currencyOf(settings));

/// Day of the month a "month" starts on (1 = calendar month).
int monthStartDayOf(Map<String, String>? settings) => int.tryParse(settings?[SettingKeys.monthStartDay] ?? '') ?? 1;

/// Rates are user-configured in Settings (e.g. how many PHP per 1 AUD / 1 USD).
CurrencyConverter converterOf(Map<String, String>? settings) {
  final s = settings ?? const <String, String>{};
  final rates = <String, double>{};
  for (final from in AppCurrency.values) {
    for (final to in AppCurrency.values) {
      final v = double.tryParse(s[SettingKeys.fxRate(from, to)] ?? '');
      if (v != null) rates['${from.code}>${to.code}'] = v;
    }
  }
  return CurrencyConverter(rates);
}

/// Categories of one type (income or expense), in display order.
List<CategoryInfo> categoriesOfType(List<CategoryInfo>? all, TxType type) =>
    (all ?? const <CategoryInfo>[]).where((c) => c.type == type).toList();

extension AppWatchers on WidgetRef {
  AppCurrency watchCurrency() => currencyOf(watch(settingsMapProvider).value);
  MoneyFormatter watchMoney() => moneyOf(watch(settingsMapProvider).value);
  int watchMonthStartDay() => monthStartDayOf(watch(settingsMapProvider).value);
  CurrencyConverter watchConverter() => converterOf(watch(settingsMapProvider).value);
  List<CategoryInfo> watchCategories(TxType type) => categoriesOfType(watch(allCategoriesProvider).value, type);

  MoneyFormatter readMoney() => moneyOf(read(settingsMapProvider).value);
  List<CategoryInfo> readCategories(TxType type) => categoriesOfType(read(allCategoriesProvider).value, type);
}

final groupsProvider = StreamProvider<List<AccountGroupInfo>>((ref) => ref.watch(accountRepoProvider).watchGroups());
final accountsProvider = StreamProvider<List<AccountInfo>>((ref) => ref.watch(accountRepoProvider).watchAccounts());
final allTransactionsProvider = StreamProvider<List<TxRecord>>((ref) => ref.watch(transactionRepoProvider).watchAll());
final accountTransactionsProvider =
    StreamProvider.family<List<TxRecord>, int>((ref, id) => ref.watch(transactionRepoProvider).watchForAccount(id));
final allCategoriesProvider = StreamProvider<List<CategoryInfo>>((ref) => ref.watch(categoryRepoProvider).watchAll());

final tagsProvider = StreamProvider<List<TagInfo>>((ref) => ref.watch(tagRepoProvider).watchAll());
final budgetsProvider = StreamProvider<List<BudgetInfo>>((ref) => ref.watch(budgetRepoProvider).watchAll());
