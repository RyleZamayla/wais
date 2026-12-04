import 'package:flutter/widgets.dart';

/// Things on screen the app tour can point at. A screen gives the widget in question
/// `key: tourKey(TourTarget.x)`; the tour finds it again by that key. If the widget is not on
/// screen (a different tab is showing, say) the tour just shows its card without a highlight.
enum TourTarget {
  todayCard,
  quietDay,
  periodNav,
  transTabs,
  tabCalendar,
  fab,
  formAmount,
  formCurrency,
  eventName,
  eventSeparate,
  search,
  bookmarks,
  filter,
  exportButton,
  navStats,
  statsViews,
  statsPeriod,
  navAccounts,
  accountsAdd,
  accountsEdit,
  navMore,
  moreRepeat,
  moreEvents,
  moreGoals,
  morePlans,
  moreMilestones,
  moreBackup,
  morePasscode,
  moreReminder,
  moreStyle,
}

final Map<TourTarget, GlobalKey> _keys = {for (final t in TourTarget.values) t: GlobalKey(debugLabel: 'tour-${t.name}')};

GlobalKey tourKey(TourTarget target) => _keys[target]!;
