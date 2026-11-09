import 'package:cashcompass/core/db/database.dart';
import 'package:cashcompass/core/db/drift_repositories.dart';
import 'package:cashcompass/core/db/providers.dart';
import 'package:cashcompass/core/db/repositories.dart';
import 'package:cashcompass/core/services/attachment_files.dart';
import 'package:cashcompass/core/services/file_sharer.dart';
import 'package:cashcompass/main.dart';
import 'package:drift/drift.dart' show OrderingTerm, driftRuntimeOptions;
import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import 'fake_attachment_files.dart';
import 'fake_file_sharer.dart';

/// Lets database streams deliver (real async), then advances animations a bounded amount.
/// Not pumpAndSettle: loading spinners animate forever.
Future<void> settle(WidgetTester t) async {
  for (var i = 0; i < 3; i++) {
    await t.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 150)));
    await t.pump(const Duration(milliseconds: 400));
  }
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
  Harness(this.db, this.files, this.sharer);
  final AppDatabase db;
  final FakeAttachmentFiles files;
  final FakeFileSharer sharer;
  AttachmentFiles get attachmentFiles => files;
  FileSharer get fileSharer => sharer;
}

/// Boots the whole app on an in-memory database with fake photo storage.
Future<Harness> bootApp(WidgetTester tester, {bool tall = true}) async {
  driftRuntimeOptions.dontWarnAboutMultipleDatabases = true;
  if (tall) useTallScreen(tester);
  final db = AppDatabase(NativeDatabase.memory());
  final files = FakeAttachmentFiles();
  final sharer = FakeFileSharer();
  addTearDown(() => tester.runAsync(db.close));
  await tester.pumpWidget(ProviderScope(
    overrides: [
      databaseProvider.overrideWithValue(db),
      attachmentFilesProvider.overrideWithValue(files),
      fileSharerProvider.overrideWithValue(sharer),
    ],
    child: const CashCompassApp(),
  ));
  await settle(tester);
  return Harness(db, files, sharer);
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
