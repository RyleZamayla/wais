import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';

import '../../l10n/app_localizations.dart';
import '../recap/weekly_recap_card.dart';
import '../streak/today_card.dart';
import 'transaction_providers.dart';
import 'transaction_widgets.dart';
import 'views/calendar_view.dart';
import 'views/daily_view.dart';
import 'views/description_view.dart';
import 'views/monthly_view.dart';
import 'views/summary_view.dart';
import '../tour/tour_targets.dart';
import '../setup/setup_widgets.dart';

/// The Trans tab: search, bookmarks and filter, a period navigator, and five views of the same data.
class TransactionsHomeScreen extends ConsumerStatefulWidget {
  const TransactionsHomeScreen({super.key});

  @override
  ConsumerState<TransactionsHomeScreen> createState() => _TransactionsHomeScreenState();
}

class _TransactionsHomeScreenState extends ConsumerState<TransactionsHomeScreen> with SingleTickerProviderStateMixin {
  static const _calendarTab = 1;
  static const _monthlyTab = 2;
  late final TabController _tab = TabController(length: 5, vsync: this);

  @override
  void dispose() {
    _tab.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context)!;
    final filterOn = ref.watch(txFilterProvider).isActive;
    final month = ref.watch(selectedMonthProvider);
    final notifier = ref.read(selectedMonthProvider.notifier);
    final locale = Localizations.localeOf(context).toString();

    return Scaffold(
      appBar: AppBar(
        leading: IconButton(key: tourKey(TourTarget.search), tooltip: l.searchTitle, icon: const Icon(Icons.search), onPressed: () => context.push('/transactions/search')),
        title: Text(l.transTitle),
        actions: [
          IconButton(key: tourKey(TourTarget.bookmarks), tooltip: l.bookmarksTitle, icon: const Icon(Icons.star_border), onPressed: () => context.push('/transactions/bookmarks')),
          IconButton(
            key: tourKey(TourTarget.filter),
            tooltip: filterOn ? l.filterActive : l.filterTitle,
            icon: Badge(isLabelVisible: filterOn, smallSize: 9, child: const Icon(Icons.filter_list)),
            onPressed: () => context.push('/filter'),
          ),
        ],
      ),
      // On the Calendar tab the button adds an event; everywhere else it adds a transaction.
      floatingActionButton: ListenableBuilder(
        listenable: _tab,
        builder: (context, _) {
          final onCalendar = _tab.index == _calendarTab;
          return FloatingActionButton(
            key: tourKey(TourTarget.fab),
            tooltip: onCalendar ? l.newEvent : l.newTransaction,
            onPressed: () => context.push(onCalendar ? '/events/new' : '/transactions/new'),
            child: Icon(onCalendar ? Icons.celebration_outlined : Icons.add),
          );
        },
      ),
      body: Column(children: [
        const SetupCard(),
        const TodayCard(),
        const WeeklyRecapCard(),
        // The Monthly tab is a year view, so its arrows move by year.
        ListenableBuilder(
          listenable: _tab,
          builder: (context, _) {
            final yearly = _tab.index == _monthlyTab;
            return PeriodNavigator(
              key: tourKey(TourTarget.periodNav),
              label: yearly ? '${month.year}' : DateFormat.yMMM(locale).format(month),
              todayTooltip: yearly ? l.goToThisYear : l.goToThisMonth,
              onPrevious: () => yearly ? notifier.shiftYears(-1) : notifier.shiftMonths(-1),
              onNext: () => yearly ? notifier.shiftYears(1) : notifier.shiftMonths(1),
              onToday: notifier.goToToday,
            );
          },
        ),
        TabBar(
          key: tourKey(TourTarget.transTabs),
          controller: _tab,
          isScrollable: true,
          tabAlignment: TabAlignment.start,
          labelPadding: const EdgeInsets.symmetric(horizontal: 10), // all five tab names fit on a phone without clipping
          tabs: [Tab(text: l.tabDaily), Tab(key: tourKey(TourTarget.tabCalendar), text: l.tabCalendar), Tab(text: l.tabMonthly), Tab(text: l.tabSummary), Tab(text: l.tabDescription)],
        ),
        Expanded(
          child: TabBarView(controller: _tab, children: const [DailyView(), CalendarView(), MonthlyView(), SummaryView(), DescriptionView()]),
        ),
      ]),
    );
  }
}
