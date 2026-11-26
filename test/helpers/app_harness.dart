import 'package:wais/core/db/database.dart';
import 'package:wais/core/db/drift_repositories.dart';
import 'package:wais/core/db/providers.dart';
import 'package:wais/core/db/repositories.dart';
import 'package:wais/core/services/attachment_files.dart';
import 'package:wais/core/services/file_sharer.dart';
import 'package:wais/core/widgets/app_lifecycle_hooks.dart';
import 'package:wais/main.dart';
import 'package:drift/drift.dart' show OrderingTerm, driftRuntimeOptions;
import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart' show Override;
import 'package:flutter_test/flutter_test.dart';

import 'fake_attachment_files.dart';
import 'fake_backup_picker.dart';
import 'fake_file_sharer.dart';
import 'fake_fx_service.dart';
import 'fake_security.dart';

/// Lets database streams deliver (real async), then advances animations a bounded amount.
/// Not pumpAndSettle: loading spinners animate forever.
Future<void> settle(WidgetTester t) async {
  for (var i = 0; i < 3; i++) {
    await t.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 150)));
    await t.pump(const Duration(milliseconds: 400));
  }
}

/// Keeps settling until [done] is true (real file and database work can take a while), up to
/// [rounds] times. Fails the test with a clear message if it never becomes true.
Future<void> settleUntil(WidgetTester t, bool Function() done, {int rounds = 30}) async {
  for (var i = 0; i < rounds && !done(); i++) {
    await settle(t);
  }
  expect(done(), isTrue, reason: 'the work did not finish in time');
}

/// Dispose the tree inside the test so Drift's stream clean-up timers are flushed
/// before the framework's pending-timer check.
Future<void> finish(WidgetTester tester) async {
  await tester.pumpWidget(const SizedBox());
  await tester.pump(const Duration(seconds: 1));
}

/// A tall screen so long forms and menus are visible without scrolling.
void useTallScreen(WidgetTester tester) {
  tester.view.physicalSize = const Size(800, 1800);
  tester.view.devicePixelRatio = 1.0;
  addTearDown(tester.view.reset);
}

class Harness {
  Harness(this.db, this.files, this.sharer, this.picker, this.lockStore, this.biometrics, this.clock, this.reminder, this.fx);
  final AppDatabase db;
  final FakeAttachmentFiles files;
  final FakeFileSharer sharer;
  final FakeBackupPicker picker;
  final FakeLockStore lockStore;
  final FakeBiometricAuth biometrics;
  final FakeClock clock;
  final FakeReminderScheduler reminder;
  final FakeFxService fx;
  AttachmentFiles get attachmentFiles => files;
  FileSharer get fileSharer => sharer;
}

/// Boots the whole app on an in-memory database with fake photo storage.
///
/// [beforeLaunch] runs against the database and the fake keychain before the app starts, for
/// states such as "a passcode was already set when the app was opened".
Future<Harness> bootApp(WidgetTester tester,
    {bool tall = true, bool backgroundTasks = false, Future<void> Function(AppDatabase db, FakeLockStore store)? beforeLaunch, List<Override> overrides = const []}) async {
  driftRuntimeOptions.dontWarnAboutMultipleDatabases = true;
  if (tall) useTallScreen(tester);
  final db = AppDatabase(NativeDatabase.memory());
  final files = FakeAttachmentFiles();
  final sharer = FakeFileSharer();
  final picker = FakeBackupPicker();
  final lockStore = FakeLockStore();
  final biometrics = FakeBiometricAuth();
  final clock = FakeClock();
  final reminder = FakeReminderScheduler();
  final fx = FakeFxService();
  addTearDown(() => tester.runAsync(db.close));
  if (beforeLaunch != null) await tester.runAsync(() => beforeLaunch(db, lockStore));
  await tester.pumpWidget(ProviderScope(
    overrides: [
      databaseProvider.overrideWithValue(db),
      attachmentFilesProvider.overrideWithValue(files),
      fileSharerProvider.overrideWithValue(sharer),
      backupPickerProvider.overrideWithValue(picker),
      lockStoreProvider.overrideWithValue(lockStore),
      biometricAuthProvider.overrideWithValue(biometrics),
      clockProvider.overrideWithValue(clock.call),
      reminderSchedulerProvider.overrideWithValue(reminder),
      fxServiceProvider.overrideWithValue(fx),
      // Background database work started in the fake-time zone can stall later real database calls,
      // so it is off unless a test asks for it (and then makes no real database calls of its own).
      backgroundTasksEnabledProvider.overrideWithValue(backgroundTasks),
      ...overrides,
    ],
    child: const WaisApp(),
  ));
  await settle(tester);
  // Registered after the database teardown above, so it runs first. Without it, a test that fails
  // before its own finish() leaves the app's database timers running and hangs until the 10-minute
  // test timeout instead of failing at once.
  addTearDown(() async {
    await tester.pumpWidget(const SizedBox());
    await tester.pump(const Duration(seconds: 1));
  });
  return Harness(db, files, sharer, picker, lockStore, biometrics, clock, reminder, fx);
}

/// Runs real async work (database calls) from inside a widget test.
///
/// After the call it pumps the fake-time zone. The app's database streams schedule timers in
/// that zone; if they are not pumped, the next database call queues behind them forever.
Future<T> real<T>(WidgetTester tester, Future<T> Function() body) async {
  final result = await tester.runAsync(body);
  for (var i = 0; i < 2; i++) {
    await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 10)));
    await tester.pump(const Duration(milliseconds: 50));
  }
  return result as T;
}

/// Adds "Wallet" (Cash group, PHP 1,000.00) and "Bank" (Accounts group, empty); returns their ids.
Future<({int wallet, int bank})> seedAccounts(WidgetTester tester, AppDatabase db) async {
  final repo = DriftAccountRepository(db);
  final groups = await real(tester, () => (db.select(db.accountGroups)..orderBy([(g) => OrderingTerm(expression: g.sortOrder)])).get());
  final wallet = await real(tester, () => repo.addAccount(AccountDraft(groupId: groups[0].id, name: 'Wallet', openingBalance: 100000)));
  final bank = await real(tester, () => repo.addAccount(AccountDraft(groupId: groups[1].id, name: 'Bank')));
  return (wallet: wallet, bank: bank);
}

Future<int> categoryId(WidgetTester tester, AppDatabase db, String name) =>
    real(tester, () async => (await db.select(db.categories).get()).firstWhere((c) => c.name == name).id);
