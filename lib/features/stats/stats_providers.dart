import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/db/providers.dart';
import '../../core/db/repositories.dart';
import '../../core/utils/period.dart';
import '../../core/utils/stats.dart';
import '../../core/utils/tx_aggregates.dart';

/// The period the Stats tab (and its detail screens) are looking at.
class StatsPeriodNotifier extends Notifier<StatsPeriod> {
  @override
  StatsPeriod build() => StatsPeriod(StatsPeriodType.month, DateTime.now());

  void setType(StatsPeriodType type) {
    // The first time Custom is chosen it starts as the last 30 days, ready to adjust.
    if (type == StatsPeriodType.custom && state.customStart == null) {
      final d = defaultCustomDates(DateTime.now());
      state = StatsPeriod(type, state.anchor, customStart: d.start, customEnd: d.end);
    } else {
      state = state.withType(type);
    }
  }

  /// Sets the custom range (first and last day, inclusive) and switches to it. If [start] is
  /// after [end], the two swap.
  void setCustom(DateTime start, DateTime end) {
    final s = dateOnly(start), e = dateOnly(end);
    final (a, b) = e.isBefore(s) ? (e, s) : (s, e);
    state = StatsPeriod(StatsPeriodType.custom, state.anchor, customStart: a, customEnd: b);
  }

  /// Moves by [delta] periods of [type] (which may differ from the chosen type: the Budget
  /// view always works in months).
  void shift(int delta, {StatsPeriodType? as}) {
    final startDay = monthStartDayOf(ref.read(settingsMapProvider).value);
    final moving = StatsPeriod(as ?? state.type, state.anchor);
    state = StatsPeriod(state.type, shiftAnchor(moving, delta, startDay: startDay), customStart: state.customStart, customEnd: state.customEnd);
  }

  void goToToday() => state = StatsPeriod(state.type, DateTime.now(), customStart: state.customStart, customEnd: state.customEnd);
}

final statsPeriodProvider = NotifierProvider<StatsPeriodNotifier, StatsPeriod>(StatsPeriodNotifier.new);

/// Derived Stats values as WidgetRef helpers, not providers built from other providers
/// (see the note in core/db/providers.dart).
extension StatsWatchers on WidgetRef {
  /// The range of the current period, or of the month containing it when [asType] is given.
  DateRange watchStatsRange({StatsPeriodType? asType}) {
    final p = watch(statsPeriodProvider);
    return statsRange(StatsPeriod(asType ?? p.type, p.anchor, customStart: p.customStart, customEnd: p.customEnd), startDay: watchMonthStartDay(), firstWeekday: watchFirstWeekday());
  }

  /// Every transaction in [range]. The Trans filter does not apply to Stats.
  List<TxRecord> watchTransactionsIn(DateRange range) {
    final all = watch(allTransactionsProvider).value ?? const <TxRecord>[];
    return txsInRange(all, range);
  }

  Map<int, CategoryInfo> watchCategoryMap() => {
        for (final c in watch(allCategoriesProvider).value ?? const <CategoryInfo>[]) c.id: c,
      };
}
