import '../../l10n/app_localizations.dart';
import 'tour_targets.dart';

/// The steps of the app tour, in order. [path] is the tab the step belongs to (the tour switches
/// to it), [target] what gets highlighted, and [tap] whether the user is meant to tap the
/// highlighted thing themselves (the tour moves on when they do) instead of pressing Next.
enum TourStepId {
  welcome(null, '/trans'),
  today(TourTarget.todayCard, '/trans'),
  quietDay(TourTarget.quietDay, '/trans'),
  period(TourTarget.periodNav, '/trans'),
  tabs(TourTarget.transTabs, '/trans'),
  calendar(TourTarget.tabCalendar, '/trans', tap: true),
  fab(TourTarget.fab, '/trans'),
  search(TourTarget.search, '/trans'),
  bookmarks(TourTarget.bookmarks, '/trans'),
  filter(TourTarget.filter, '/trans'),
  openStats(TourTarget.navStats, '/trans', tap: true),
  statsViews(TourTarget.statsViews, '/stats'),
  statsPeriod(TourTarget.statsPeriod, '/stats'),
  openAccounts(TourTarget.navAccounts, '/stats', tap: true),
  accountsAdd(TourTarget.accountsAdd, '/accounts'),
  accountsEdit(TourTarget.accountsEdit, '/accounts'),
  openMore(TourTarget.navMore, '/accounts', tap: true),
  goals(TourTarget.moreGoals, '/more'),
  milestones(TourTarget.moreMilestones, '/more'),
  backup(TourTarget.moreBackup, '/more'),
  reminder(TourTarget.moreReminder, '/more'),
  done(null, '/more');

  const TourStepId(this.target, this.path, {this.tap = false});
  final TourTarget? target;
  final String path;
  final bool tap;
}

String tourTitle(AppLocalizations l, TourStepId id) => switch (id) {
      TourStepId.welcome => l.tour_welcome_title,
      TourStepId.today => l.tour_today_title,
      TourStepId.quietDay => l.tour_quietDay_title,
      TourStepId.period => l.tour_period_title,
      TourStepId.tabs => l.tour_tabs_title,
      TourStepId.calendar => l.tour_calendar_title,
      TourStepId.fab => l.tour_fab_title,
      TourStepId.search => l.tour_search_title,
      TourStepId.bookmarks => l.tour_bookmarks_title,
      TourStepId.filter => l.tour_filter_title,
      TourStepId.openStats => l.tour_openStats_title,
      TourStepId.statsViews => l.tour_statsViews_title,
      TourStepId.statsPeriod => l.tour_statsPeriod_title,
      TourStepId.openAccounts => l.tour_openAccounts_title,
      TourStepId.accountsAdd => l.tour_accountsAdd_title,
      TourStepId.accountsEdit => l.tour_accountsEdit_title,
      TourStepId.openMore => l.tour_openMore_title,
      TourStepId.goals => l.tour_goals_title,
      TourStepId.milestones => l.tour_milestones_title,
      TourStepId.backup => l.tour_backup_title,
      TourStepId.reminder => l.tour_reminder_title,
      TourStepId.done => l.tour_done_title,
    };

String tourBody(AppLocalizations l, TourStepId id) => switch (id) {
      TourStepId.welcome => l.tour_welcome_body,
      TourStepId.today => l.tour_today_body,
      TourStepId.quietDay => l.tour_quietDay_body,
      TourStepId.period => l.tour_period_body,
      TourStepId.tabs => l.tour_tabs_body,
      TourStepId.calendar => l.tour_calendar_body,
      TourStepId.fab => l.tour_fab_body,
      TourStepId.search => l.tour_search_body,
      TourStepId.bookmarks => l.tour_bookmarks_body,
      TourStepId.filter => l.tour_filter_body,
      TourStepId.openStats => l.tour_openStats_body,
      TourStepId.statsViews => l.tour_statsViews_body,
      TourStepId.statsPeriod => l.tour_statsPeriod_body,
      TourStepId.openAccounts => l.tour_openAccounts_body,
      TourStepId.accountsAdd => l.tour_accountsAdd_body,
      TourStepId.accountsEdit => l.tour_accountsEdit_body,
      TourStepId.openMore => l.tour_openMore_body,
      TourStepId.goals => l.tour_goals_body,
      TourStepId.milestones => l.tour_milestones_body,
      TourStepId.backup => l.tour_backup_body,
      TourStepId.reminder => l.tour_reminder_body,
      TourStepId.done => l.tour_done_body,
    };
