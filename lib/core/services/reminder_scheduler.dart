import 'dart:io' show Platform;

import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:flutter_timezone/flutter_timezone.dart';
import 'package:timezone/data/latest_all.dart' as tzdata;
import 'package:timezone/timezone.dart' as tz;

/// A daily local notification that reminds the user to record their spending. Faked in tests.
abstract class ReminderScheduler {
  /// Asks the system for permission to show notifications. True if allowed.
  Future<bool> requestPermission();

  /// Schedules (or reschedules) one notification every day at [hour]:[minute]. With [skipToday]
  /// the first one is tomorrow's, even if the time is still ahead today (the day is already logged).
  Future<void> scheduleDaily({required int hour, required int minute, required String title, required String body, bool skipToday = false});

  Future<void> cancel();

  /// Replaces every inactive-account notification with [alerts] (an empty list clears them).
  Future<void> scheduleInactivity(List<InactivityAlert> alerts);

  Future<void> cancelInactivity();

  /// Replaces every plan notification with [reminders] (an empty list clears them).
  Future<void> schedulePlanReminders(List<PlanReminder> reminders);

  Future<void> cancelPlanReminders();
}

/// One notification about a plan step that is due.
class PlanReminder {
  const PlanReminder({required this.entryId, required this.title, required this.body, required this.when});

  /// The plan step it is about; also makes the notification's id, so a step has at most one.
  final int entryId;
  final String title, body;
  final DateTime when;
}

/// One notification warning that an account has gone quiet.
class InactivityAlert {
  const InactivityAlert({required this.accountId, required this.title, required this.body, required this.when, required this.weekly});
  final int accountId;
  final String title, body;

  /// When it should show (local time).
  final DateTime when;

  /// Repeat every week at that time (for an account that is already overdue) instead of once.
  final bool weekly;
}

class DeviceReminderScheduler implements ReminderScheduler {
  static const _id = 1;

  /// Inactive-account notifications use this id plus the account id, so they never clash with the daily reminder.
  static const _inactivityBase = 1000;

  /// Plan notifications use this id plus the step id. Far above the account ids, so the two never meet.
  static const _planBase = 1000000;
  final _plugin = FlutterLocalNotificationsPlugin();
  bool _ready = false;

  Future<void> _init() async {
    if (_ready) return;
    tzdata.initializeTimeZones();
    try {
      tz.setLocalLocation(tz.getLocation((await FlutterTimezone.getLocalTimezone()).identifier));
    } catch (_) {
      // Fall back to UTC; the reminder time may then be off until the time zone can be read.
    }
    await _plugin.initialize(
      settings: const InitializationSettings(
        iOS: DarwinInitializationSettings(requestAlertPermission: false, requestSoundPermission: false, requestBadgePermission: false),
        android: AndroidInitializationSettings('@mipmap/ic_launcher'),
      ),
    );
    _ready = true;
  }

  @override
  Future<bool> requestPermission() async {
    await _init();
    if (Platform.isIOS) {
      return await _plugin.resolvePlatformSpecificImplementation<IOSFlutterLocalNotificationsPlugin>()?.requestPermissions(alert: true, sound: true) ?? false;
    }
    return await _plugin.resolvePlatformSpecificImplementation<AndroidFlutterLocalNotificationsPlugin>()?.requestNotificationsPermission() ?? true;
  }

  @override
  Future<void> scheduleDaily({required int hour, required int minute, required String title, required String body, bool skipToday = false}) async {
    await _init();
    final now = tz.TZDateTime.now(tz.local);
    var when = tz.TZDateTime(tz.local, now.year, now.month, now.day, hour, minute);
    if (!when.isAfter(now) || skipToday) when = tz.TZDateTime(tz.local, now.year, now.month, now.day + 1, hour, minute);
    await _plugin.zonedSchedule(
      id: _id,
      title: title,
      body: body,
      scheduledDate: when,
      notificationDetails: const NotificationDetails(
        iOS: DarwinNotificationDetails(),
        android: AndroidNotificationDetails('daily_reminder', 'Daily reminder', importance: Importance.defaultImportance),
      ),
      androidScheduleMode: AndroidScheduleMode.inexactAllowWhileIdle,
      matchDateTimeComponents: DateTimeComponents.time, // repeat every day at this time
    );
  }

  @override
  Future<void> cancel() async {
    await _init();
    await _plugin.cancel(id: _id);
  }

  @override
  Future<void> scheduleInactivity(List<InactivityAlert> alerts) async {
    await cancelInactivity();
    for (final a in alerts) {
      await _plugin.zonedSchedule(
        id: _inactivityBase + a.accountId,
        title: a.title,
        body: a.body,
        scheduledDate: tz.TZDateTime.from(a.when, tz.local),
        notificationDetails: const NotificationDetails(
          iOS: DarwinNotificationDetails(),
          android: AndroidNotificationDetails('inactive_accounts', 'Inactive accounts', importance: Importance.defaultImportance),
        ),
        androidScheduleMode: AndroidScheduleMode.inexactAllowWhileIdle,
        matchDateTimeComponents: a.weekly ? DateTimeComponents.dayOfWeekAndTime : null,
      );
    }
  }

  @override
  Future<void> cancelInactivity() async {
    await _init();
    for (final p in await _plugin.pendingNotificationRequests()) {
      if (p.id >= _inactivityBase && p.id < _planBase) await _plugin.cancel(id: p.id);
    }
  }

  @override
  Future<void> schedulePlanReminders(List<PlanReminder> reminders) async {
    await cancelPlanReminders();
    for (final r in reminders) {
      await _plugin.zonedSchedule(
        id: _planBase + r.entryId,
        title: r.title,
        body: r.body,
        scheduledDate: tz.TZDateTime.from(r.when, tz.local),
        notificationDetails: const NotificationDetails(
          iOS: DarwinNotificationDetails(),
          android: AndroidNotificationDetails('plan_reminders', 'Plan reminders', importance: Importance.defaultImportance),
        ),
        androidScheduleMode: AndroidScheduleMode.inexactAllowWhileIdle,
      );
    }
  }

  @override
  Future<void> cancelPlanReminders() async {
    await _init();
    for (final p in await _plugin.pendingNotificationRequests()) {
      if (p.id >= _planBase) await _plugin.cancel(id: p.id);
    }
  }
}
