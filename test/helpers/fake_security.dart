import 'package:wais/core/services/reminder_scheduler.dart';
import 'package:wais/core/security/lock_service.dart';

class FakeLockStore implements LockStore {
  String? value;
  @override
  Future<String?> read() async => value;
  @override
  Future<void> write(String v) async => value = v;
  @override
  Future<void> delete() async => value = null;
}

class FakeBiometricAuth implements BiometricAuth {
  bool available = true;
  bool result = true;
  int attempts = 0;

  @override
  Future<bool> isAvailable() async => available;
  @override
  Future<bool> authenticate(String reason) async {
    attempts++;
    return result;
  }
}

/// A clock the test can move.
class FakeClock {
  DateTime now = DateTime(2026, 11, 10, 9);
  DateTime call() => now;
  void advance(Duration d) => now = now.add(d);
}

class FakeReminderScheduler implements ReminderScheduler {
  bool allow = true;
  final List<({int hour, int minute, String title, String body, bool skipToday})> scheduled = [];
  int cancels = 0;
  int permissionRequests = 0;

  @override
  Future<bool> requestPermission() async {
    permissionRequests++;
    return allow;
  }

  @override
  Future<void> scheduleDaily({required int hour, required int minute, required String title, required String body, bool skipToday = false}) async =>
      scheduled.add((hour: hour, minute: minute, title: title, body: body, skipToday: skipToday));

  @override
  Future<void> cancel() async => cancels++;

  /// Each call to [scheduleInactivity] (the full set of alerts it asked for), and how often they were cleared.
  final List<List<InactivityAlert>> inactivity = [];
  int inactivityCancels = 0;

  @override
  Future<void> scheduleInactivity(List<InactivityAlert> alerts) async => inactivity.add(alerts);

  @override
  Future<void> cancelInactivity() async => inactivityCancels++;

  /// Each call to [schedulePlanReminders] (the full set it asked for), and how often they were cleared.
  final List<List<PlanReminder>> planReminders = [];
  int planReminderCancels = 0;

  @override
  Future<void> schedulePlanReminders(List<PlanReminder> reminders) async => planReminders.add(reminders);

  @override
  Future<void> cancelPlanReminders() async => planReminderCancels++;
}
