import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/db/providers.dart';
import '../../core/db/repositories.dart';
import '../../core/utils/period.dart';
import '../../core/utils/tx_aggregates.dart';
import '../../core/utils/tx_filter.dart';

/// The month (or year, in the Monthly tab) being looked at. Holds the first day of the
/// labelled month; the real date range comes from [TransWatchers.watchMonthRange] (it honours the
/// "month starts on day N" setting).
class SelectedMonth extends Notifier<DateTime> {
  @override
  DateTime build() {
    final m = monthOf(DateTime.now(), startDay: monthStartDayOf(ref.read(settingsMapProvider).value));
    return DateTime(m.year, m.month);
  }

  void shiftMonths(int delta) => state = DateTime(state.year, state.month + delta);
  void shiftYears(int delta) => state = DateTime(state.year + delta, state.month);

  void goToToday() {
    final m = monthOf(DateTime.now(), startDay: monthStartDayOf(ref.read(settingsMapProvider).value));
    state = DateTime(m.year, m.month);
  }
}

final selectedMonthProvider = NotifierProvider<SelectedMonth, DateTime>(SelectedMonth.new);

/// The active filter for the Trans views (session only).
class TxFilterNotifier extends Notifier<TxFilter> {
  @override
  TxFilter build() => TxFilter.none;
  void set(TxFilter filter) => state = filter;
  void reset() => state = TxFilter.none;
}

final txFilterProvider = NotifierProvider<TxFilterNotifier, TxFilter>(TxFilterNotifier.new);

/// Names, icons and colours needed to draw a transaction row.
class TxLookup {
  const TxLookup(this.categories, this.accounts);
  final Map<int, CategoryInfo> categories;
  final Map<int, AccountInfo> accounts;

  String accountName(int? id) => accounts[id]?.name ?? '?';
}

({List<CategoryInfo> categoriesSource, List<AccountInfo> accountsSource, TxLookup lookup})? _lookupCache;

/// Derived values for the Trans views. These are WidgetRef helpers rather than providers built
/// from other providers; see the note in core/db/providers.dart.
extension TransWatchers on WidgetRef {
  DateRange watchMonthRange() {
    final m = watch(selectedMonthProvider);
    return monthRange(m.year, m.month, startDay: watchMonthStartDay());
  }

  /// Every transaction, oldest first, with the filter applied.
  List<TxRecord> watchFilteredTransactions() {
    final all = watch(allTransactionsProvider).value ?? const <TxRecord>[];
    final filter = watch(txFilterProvider);
    return filter.isActive ? all.where(filter.matches).toList() : all;
  }

  /// Filtered transactions of the selected month, newest first.
  List<TxRecord> watchMonthTransactions() {
    final range = watchMonthRange();
    // The month is cut out of the (date-ordered) history first, then the filter is applied to it.
    final month = txsInRange(watch(allTransactionsProvider).value ?? const <TxRecord>[], range);
    final filter = watch(txFilterProvider);
    return (filter.isActive ? month.where(filter.matches) : month).toList().reversed.toList();
  }

  /// Every transaction row asks for this, so it is built once per change of categories or accounts
  /// and handed to all rows, instead of once per row.
  TxLookup watchTxLookup() {
    final categories = watch(allCategoriesProvider).value ?? const <CategoryInfo>[];
    final accounts = watch(accountsProvider).value ?? const <AccountInfo>[];
    final cached = _lookupCache;
    if (cached != null && identical(cached.categoriesSource, categories) && identical(cached.accountsSource, accounts)) {
      return cached.lookup;
    }
    final lookup = TxLookup({for (final c in categories) c.id: c}, {for (final a in accounts) a.id: a});
    _lookupCache = (categoriesSource: categories, accountsSource: accounts, lookup: lookup);
    return lookup;
  }
}

/// Counts double taps on the Journal button in the bottom bar. The Journal listens and goes back to
/// its Days tab each time it changes.
class JournalDaysRequest extends Notifier<int> {
  @override
  int build() => 0;

  void request() => state = state + 1;
}

final journalDaysRequestProvider = NotifierProvider<JournalDaysRequest, int>(JournalDaysRequest.new);
