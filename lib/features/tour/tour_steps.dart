import '../../l10n/app_localizations.dart';
import 'tour_targets.dart';

/// The new-transaction form, which the tour opens for the formulas and currency steps.
const formPath = '/transactions/new';

/// The new-event form, which the tour opens for the event steps.
const eventFormPath = '/events/new';

/// Screens the tour opens on top of the Journal.
const tourFormPaths = {formPath, eventFormPath};

/// The steps of the app tour, in order. [path] is the tab the step belongs to (the tour switches
/// to it), [target] what gets highlighted, and [tap] whether the user is meant to tap the
/// highlighted thing themselves (the tour moves on when they do) instead of pressing Next.
enum TourStepId {
  welcome(null, '/trans'),
  today(TourTarget.todayCard, '/trans'),
  quietDay(TourTarget.quietDay, '/trans'),
  period(TourTarget.periodNav, '/trans'),
  tabs(TourTarget.transTabs, '/trans'),
  fab(TourTarget.fab, '/trans', tap: true),
  formulas(TourTarget.formAmount, formPath),
  currency(TourTarget.formCurrency, formPath),
  calendar(TourTarget.tabCalendar, '/trans', tap: true),
  events(TourTarget.fab, '/trans', tap: true, journalTab: 1),
  eventName(TourTarget.eventName, eventFormPath, journalTab: 1),
  eventSeparate(TourTarget.eventSeparate, eventFormPath, journalTab: 1),
  search(TourTarget.search, '/trans', journalTab: 1),
  bookmarks(TourTarget.bookmarks, '/trans', journalTab: 1),
  filter(TourTarget.filter, '/trans', journalTab: 1),
  export(TourTarget.exportButton, '/trans', journalTab: 3),
  openStats(TourTarget.navStats, '/trans', tap: true),
  statsViews(TourTarget.statsViews, '/stats'),
  statsPeriod(TourTarget.statsPeriod, '/stats'),
  openAccounts(TourTarget.navAccounts, '/stats', tap: true),
  accountsAdd(TourTarget.accountsAdd, '/accounts'),
  accountsEdit(TourTarget.accountsEdit, '/accounts'),
  openMore(TourTarget.navMore, '/accounts', tap: true),
  repeats(TourTarget.moreRepeat, '/more'),
  moreEvents(TourTarget.moreEvents, '/more'),
  goals(TourTarget.moreGoals, '/more'),
  plans(TourTarget.morePlans, '/more'),
  milestones(TourTarget.moreMilestones, '/more'),
  backup(TourTarget.moreBackup, '/more'),
  passcode(TourTarget.morePasscode, '/more'),
  reminder(TourTarget.moreReminder, '/more'),
  style(TourTarget.moreStyle, '/more'),
  done(null, '/more');

  const TourStepId(this.target, this.path, {this.tap = false, this.journalTab = 0});
  final TourTarget? target;
  final String path;
  final bool tap;

  /// Which Journal tab (0 Days, 1 Calendar) the step needs. The + button, for one, adds a transaction
  /// on Days but an event on Calendar, so the tour moves the Journal there itself.
  final int journalTab;
}

String tourTitle(AppLocalizations l, TourStepId id) => switch (id) {
      TourStepId.welcome => l.tour_welcome_title,
      TourStepId.today => l.tour_today_title,
      TourStepId.quietDay => l.tour_quietDay_title,
      TourStepId.period => l.tour_period_title,
      TourStepId.tabs => l.tour_tabs_title,
      TourStepId.calendar => l.tour_calendar_title,
      TourStepId.fab => l.tour_fab_title,
      TourStepId.formulas => l.tour_formulas_title,
      TourStepId.currency => l.tour_currency_title,
      TourStepId.events => l.tour_events_title,
      TourStepId.eventName => l.tour_eventName_title,
      TourStepId.eventSeparate => l.tour_eventSeparate_title,
      TourStepId.search => l.tour_search_title,
      TourStepId.bookmarks => l.tour_bookmarks_title,
      TourStepId.filter => l.tour_filter_title,
      TourStepId.export => l.tour_export_title,
      TourStepId.openStats => l.tour_openStats_title,
      TourStepId.statsViews => l.tour_statsViews_title,
      TourStepId.statsPeriod => l.tour_statsPeriod_title,
      TourStepId.openAccounts => l.tour_openAccounts_title,
      TourStepId.accountsAdd => l.tour_accountsAdd_title,
      TourStepId.accountsEdit => l.tour_accountsEdit_title,
      TourStepId.openMore => l.tour_openMore_title,
      TourStepId.repeats => l.tour_repeats_title,
      TourStepId.moreEvents => l.tour_moreEvents_title,
      TourStepId.goals => l.tour_goals_title,
      TourStepId.plans => l.tour_plans_title,
      TourStepId.milestones => l.tour_milestones_title,
      TourStepId.backup => l.tour_backup_title,
      TourStepId.passcode => l.tour_passcode_title,
      TourStepId.reminder => l.tour_reminder_title,
      TourStepId.style => l.tour_style_title,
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
      TourStepId.formulas => l.tour_formulas_body,
      TourStepId.currency => l.tour_currency_body,
      TourStepId.events => l.tour_events_body,
      TourStepId.eventName => l.tour_eventName_body,
      TourStepId.eventSeparate => l.tour_eventSeparate_body,
      TourStepId.search => l.tour_search_body,
      TourStepId.bookmarks => l.tour_bookmarks_body,
      TourStepId.filter => l.tour_filter_body,
      TourStepId.export => l.tour_export_body,
      TourStepId.openStats => l.tour_openStats_body,
      TourStepId.statsViews => l.tour_statsViews_body,
      TourStepId.statsPeriod => l.tour_statsPeriod_body,
      TourStepId.openAccounts => l.tour_openAccounts_body,
      TourStepId.accountsAdd => l.tour_accountsAdd_body,
      TourStepId.accountsEdit => l.tour_accountsEdit_body,
      TourStepId.openMore => l.tour_openMore_body,
      TourStepId.repeats => l.tour_repeats_body,
      TourStepId.moreEvents => l.tour_moreEvents_body,
      TourStepId.goals => l.tour_goals_body,
      TourStepId.plans => l.tour_plans_body,
      TourStepId.milestones => l.tour_milestones_body,
      TourStepId.backup => l.tour_backup_body,
      TourStepId.passcode => l.tour_passcode_body,
      TourStepId.reminder => l.tour_reminder_body,
      TourStepId.style => l.tour_style_body,
      TourStepId.done => l.tour_done_body,
    };
