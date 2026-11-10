import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/db/providers.dart';
import '../../core/db/repositories.dart';
import '../../core/utils/period.dart';
import '../../core/utils/stats.dart';

/// The period the Stats tab (and its detail screens) are looking at.
class StatsPeriodNotifier extends Notifier<StatsPeriod> {
  @override
  StatsPeriod build() => StatsPeriod(StatsPeriodType.month, DateTime.now());

  void setType(StatsPeriodType type) => state = state.withType(type);

  /// Moves by [delta] periods of [type] (which may differ from the chosen type: the Budget
  /// view always works in months).
  void shift(int delta, {StatsPeriodType? as}) {
    final startDay = monthStartDayOf(ref.read(settingsMapProvider).value);
    final moving = StatsPeriod(as ?? state.type, state.anchor);
    state = StatsPeriod(state.type, shiftAnchor(moving, delta, startDay: startDay));
  }

  void goToToday() => state = StatsPeriod(state.type, DateTime.now());
}

final statsPeriodProvider = NotifierProvider<StatsPeriodNotifier, StatsPeriod>(StatsPeriodNotifier.new);

/// Derived Stats values as WidgetRef helpers, not providers built from other providers
/// (see the note in core/db/providers.dart).
extension StatsWatchers on WidgetRef {
  /// The range of the current period, or of the month containing it when [asType] is given.
  DateRange watchStatsRange({StatsPeriodType? asType}) {
    final p = watch(statsPeriodProvider);
    return statsRange(StatsPeriod(asType ?? p.type, p.anchor), startDay: watchMonthStartDay(), firstWeekday: watchFirstWeekday());
  }

  /// Every transaction in [range]. The Trans filter does not apply to Stats.
  List<TxRecord> watchTransactionsIn(DateRange range) {
    final all = watch(allTransactionsProvider).value ?? const <TxRecord>[];
    return all.where((t) => range.contains(dateOnly(t.date))).toList();
  }

  Map<int, CategoryInfo> watchCategoryMap() => {
        for (final c in watch(allCategoriesProvider).value ?? const <CategoryInfo>[]) c.id: c,
      };
}
