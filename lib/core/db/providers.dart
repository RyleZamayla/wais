import 'package:flutter/widgets.dart' show Locale;
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../l10n/app_localizations.dart';

import '../backup/backup_service.dart';
import '../security/lock_service.dart';
import '../services/attachment_files.dart';
import '../services/backup_picker.dart';
import '../services/file_sharer.dart';
import '../services/fx_service.dart';
import '../services/home_widgets.dart';
import '../services/reminder_scheduler.dart';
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
final backupPickerProvider = Provider<BackupFilePicker>((ref) => DeviceBackupFilePicker());
final backupServiceProvider = Provider<BackupService>((ref) => BackupService(db: ref.watch(databaseProvider), files: ref.watch(attachmentFilesProvider)));
final lockStoreProvider = Provider<LockStore>((ref) => SecureLockStore());
final lockServiceProvider = Provider<LockService>((ref) => LockService(ref.watch(lockStoreProvider)));
final biometricAuthProvider = Provider<BiometricAuth>((ref) => DeviceBiometricAuth());

/// The current time. Tests replace it to move the clock.
final clockProvider = Provider<DateTime Function()>((ref) => DateTime.now);

/// True once the passcode has been entered (or Face ID passed) since the app last went to the
/// background. Only meaningful while a passcode is set.
class UnlockedNotifier extends Notifier<bool> {
  @override
  bool build() => false;
  void unlock() => state = true;
  void lock() => state = false;
}

final unlockedProvider = NotifierProvider<UnlockedNotifier, bool>(UnlockedNotifier.new);

final reminderSchedulerProvider = Provider<ReminderScheduler>((ref) => DeviceReminderScheduler());
final homeWidgetBridgeProvider = Provider<HomeWidgetBridge>((ref) => ChannelHomeWidgetBridge());
/// Looks up exchange rates for a date. Replaced by a fake in tests, so they never touch the network.
final fxServiceProvider = Provider<FxRateService>((ref) => FrankfurterFxService());
final fileSharerProvider = Provider<FileSharer>((ref) => DeviceFileSharer());
final transactionRepoProvider = Provider<TransactionRepository>(
    (ref) => DriftTransactionRepository(ref.watch(databaseProvider), ref.watch(attachmentFilesProvider)));
final budgetRepoProvider = Provider<BudgetRepository>((ref) => DriftBudgetRepository(ref.watch(databaseProvider)));
final eventRepoProvider = Provider<EventRepository>((ref) => DriftEventRepository(ref.watch(databaseProvider), ref.watch(attachmentFilesProvider)));
final goalRepoProvider = Provider<GoalRepository>((ref) => DriftGoalRepository(ref.watch(databaseProvider)));
final planRepoProvider = Provider<PlanRepository>((ref) => DriftPlanRepository(ref.watch(databaseProvider)));
final recurringRepoProvider = Provider<RecurringRepository>((ref) => DriftRecurringRepository(ref.watch(databaseProvider)));
final tagRepoProvider = Provider<TagRepository>((ref) => DriftTagRepository(ref.watch(databaseProvider)));
final settingsRepoProvider = Provider<SettingsRepository>((ref) => DriftSettingsRepository(ref.watch(databaseProvider)));

final settingsMapProvider = StreamProvider<Map<String, String>>((ref) => ref.watch(settingsRepoProvider).watchAll());

/// Settings keys.
class SettingKeys {
  static const currency = 'currency';
  static const monthStartDay = 'month_start_day';
  static const locale = 'locale';
  static const firstWeekday = 'first_weekday'; // DateTime.sunday (7) or DateTime.monday (1)
  static const copyAmount = 'copy_amount';
  static const copyCategory = 'copy_category';
  static const copyNote = 'copy_note';
  static const copyTags = 'copy_tags';
  static const reminderEnabled = 'reminder_enabled';
  static const reminderHour = 'reminder_hour';
  static const reminderMinute = 'reminder_minute';
  /// Alerts for accounts that have had no transactions for a while (each account sets its own days).
  static const inactivityEnabled = 'inactivity_enabled';
  static const inactivityHour = 'inactivity_hour';
  static const inactivityMinute = 'inactivity_minute';
  /// Notifications for plan steps that are due (loan payments, circle rounds, coop contributions).
  static const planRemindersEnabled = 'plan_reminders_enabled';
  static const planReminderDays = 'plan_reminder_days'; // how many days ahead; 0 = on the day
  static const planReminderHour = 'plan_reminder_hour';
  static const planReminderMinute = 'plan_reminder_minute';
  static const accent = 'accent';
  /// 'dark' (default), 'light' or 'system'.
  static const themeMode = 'theme_mode';
  static const lockEnabled = 'lock_enabled'; // mirrors "a passcode is set" for the UI; the code itself is in secure storage
  static const lockBiometrics = 'lock_biometrics';
  static const widgetHideAmounts = 'widget_hide_amounts'; // widgets show dots instead of money
  static const lastRecurringRun = 'last_recurring_run';
  /// Days the user marked "nothing to log", as comma-separated yyyy-MM-dd dates (keeps the streak going).
  static const restDays = 'streak_rest_days';
  /// The first day (yyyy-MM-dd) of the last week whose recap card the user closed.
  /// Milestone ids (MilestoneId.name) the user has already looked at, comma-separated.
  static const milestonesSeen = 'milestones_seen';
  /// '1' once the user has been through the whole app tour.
  static const tourDone = 'tour_done';
  /// '1' when the user closed the getting-started card on the Journal tab.
  static const setupHidden = 'setup_hidden';
  /// When the last backup file was made (ISO date); set after it was handed to the share sheet.
  static const lastBackup = 'last_backup';
  static const recapDismissed = 'recap_dismissed_week';
}

// ---------------------------------------------------------------------------------------------
// Derived settings and lists are plain functions plus WidgetRef helpers, NOT providers built from
// other providers. Riverpod 3.3 pauses the listeners of a page that is covered (another route on
// top, or an inactive tab). If a provider that depends on another provider is stale when the page
// is shown again, it is recomputed in the middle of a build and Flutter raises "setState() called
// during build". Widgets that watch the base providers directly are not affected.
// ---------------------------------------------------------------------------------------------

/// When plan reminders show: [days] before the due day (1 until chosen), at [hour]:[minute] (9:00).
({int days, int hour, int minute}) planReminderSettingsOf(Map<String, String>? settings) => (
      days: (int.tryParse(settings?[SettingKeys.planReminderDays] ?? '') ?? 1).clamp(0, 30),
      hour: (int.tryParse(settings?[SettingKeys.planReminderHour] ?? '') ?? 9).clamp(0, 23),
      minute: (int.tryParse(settings?[SettingKeys.planReminderMinute] ?? '') ?? 0).clamp(0, 59),
    );

AppCurrency currencyOf(Map<String, String>? settings) => AppCurrency.fromCode(settings?[SettingKeys.currency]);

MoneyFormatter moneyOf(Map<String, String>? settings) => MoneyFormatter(currencyOf(settings));

/// First day of the week: [DateTime.sunday] (default) or [DateTime.monday].
int firstWeekdayOf(Map<String, String>? settings) => settings?[SettingKeys.firstWeekday] == '${DateTime.monday}' ? DateTime.monday : DateTime.sunday;

/// The time of the daily reminder as (hour, minute); 20:00 until chosen.
({int hour, int minute}) reminderTimeOf(Map<String, String>? settings) => (
      hour: (int.tryParse(settings?[SettingKeys.reminderHour] ?? '') ?? 20).clamp(0, 23),
      minute: (int.tryParse(settings?[SettingKeys.reminderMinute] ?? '') ?? 0).clamp(0, 59),
    );

/// The time of day the inactive-account alerts arrive, as (hour, minute); 10:00 until chosen.
({int hour, int minute}) inactivityTimeOf(Map<String, String>? settings) => (
      hour: (int.tryParse(settings?[SettingKeys.inactivityHour] ?? '') ?? 10).clamp(0, 23),
      minute: (int.tryParse(settings?[SettingKeys.inactivityMinute] ?? '') ?? 0).clamp(0, 59),
    );

/// The language the user picked, or null to follow the phone. Only languages the app has
/// translations for are accepted.
Locale? localeOf(Map<String, String>? settings) {
  final code = settings?[SettingKeys.locale];
  if (code == null || code.isEmpty) return null;
  for (final supported in AppLocalizations.supportedLocales) {
    if (supported.languageCode == code) return supported;
  }
  return null;
}

/// A yes/no setting that is off unless it was switched on ('1').
bool flagOfOptIn(Map<String, String>? settings, String key) => settings?[key] == '1';

/// A yes/no setting that is on unless it was switched off.
bool flagOf(Map<String, String>? settings, String key) => settings?[key] != '0';

/// Day of the month a "month" starts on (1 = calendar month).
int monthStartDayOf(Map<String, String>? settings) => int.tryParse(settings?[SettingKeys.monthStartDay] ?? '') ?? 1;

/// Categories of one type (income or expense), in display order.
List<CategoryInfo> categoriesOfType(List<CategoryInfo>? all, TxType type) =>
    (all ?? const <CategoryInfo>[]).where((c) => c.type == type).toList();

extension AppWatchers on WidgetRef {
  AppCurrency watchCurrency() => currencyOf(watch(settingsMapProvider).value);
  MoneyFormatter watchMoney() => moneyOf(watch(settingsMapProvider).value);
  int watchFirstWeekday() => firstWeekdayOf(watch(settingsMapProvider).value);
  bool watchFlag(String key) => flagOf(watch(settingsMapProvider).value, key);

  /// Saves one setting.
  Future<void> putSetting(String key, String value) => read(settingsRepoProvider).set(key, value);
  int watchMonthStartDay() => monthStartDayOf(watch(settingsMapProvider).value);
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
final recurringProvider = StreamProvider<List<RecurringInfo>>((ref) => ref.watch(recurringRepoProvider).watchAll());
final goalsProvider = StreamProvider<List<GoalInfo>>((ref) => ref.watch(goalRepoProvider).watchAll());
final plansProvider = StreamProvider<List<PlanInfo>>((ref) => ref.watch(planRepoProvider).watchAll());
final planEntriesProvider = StreamProvider<List<PlanEntryInfo>>((ref) => ref.watch(planRepoProvider).watchEntries());
final planMembersProvider = StreamProvider<List<PlanMemberInfo>>((ref) => ref.watch(planRepoProvider).watchMembers());
final goalContributionsProvider = StreamProvider<List<GoalContributionInfo>>((ref) => ref.watch(goalRepoProvider).watchContributions());
final eventsProvider = StreamProvider<List<EventInfo>>((ref) => ref.watch(eventRepoProvider).watchAll());
final eventItemsProvider = StreamProvider<List<EventItemInfo>>((ref) => ref.watch(eventRepoProvider).watchAllItems());
