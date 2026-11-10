import 'dart:convert';

import 'package:archive/archive.dart';
import 'package:wais/core/backup/backup_service.dart';
import 'package:wais/core/db/database.dart';
import 'package:wais/core/db/drift_repositories.dart';
import 'package:wais/core/db/repositories.dart';
import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'helpers/app_harness.dart';
import 'helpers/fake_attachment_files.dart';

Future<void> openBackup(WidgetTester tester) async {
  await tester.tap(find.text('More'));
  await settle(tester);
  await tester.tap(find.text('Backup'));
  await settle(tester);
}

/// A backup of a different database: one account called "From backup".
Future<List<int>> otherBackup(WidgetTester tester) async {
  final db = AppDatabase(NativeDatabase.memory());
  final files = FakeAttachmentFiles();
  final accounts = DriftAccountRepository(db);
  final g = (await real(tester, () => accounts.watchGroups().first)).first;
  await real(tester, () => accounts.addAccount(AccountDraft(groupId: g.id, name: 'From backup')));
  final bytes = await real(tester, () => BackupService(db: db, files: files).createBackup());
  await real(tester, () => db.close());
  return bytes;
}

void main() {
  testWidgets('the screen warns that backup files are not encrypted', (tester) async {
    await bootApp(tester);
    await openBackup(tester);
    expect(find.textContaining('not encrypted'), findsOneWidget);
    await finish(tester);
  });

  testWidgets('export: shares a zip named for today with the data in it', (tester) async {
    final h = await bootApp(tester);
    await seedAccounts(tester, h.db);
    await openBackup(tester);
    await tester.tap(find.text('Export backup'));
    await settleUntil(tester, () => h.sharer.shared.isNotEmpty);

    final f = h.sharer.shared.single;
    final d = DateTime.now();
    expect(f.name, 'wais-backup-${d.year}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}.zip');
    expect(f.mimeType, 'application/zip');
    final z = ZipDecoder().decodeBytes(f.bytes);
    expect(z.findFile('database.sqlite'), isNotNull);
    expect((jsonDecode(utf8.decode(z.findFile('manifest.json')!.content as List<int>)) as Map)['app'], 'WAIS');
    await finish(tester);
  });

  testWidgets('export: a failure is reported', (tester) async {
    final h = await bootApp(tester);
    h.sharer.fail = true;
    await openBackup(tester);
    await tester.tap(find.text('Export backup'));
    await settleUntil(tester, () => find.text("Couldn't create the backup. Please try again.").evaluate().isNotEmpty);
    expect(find.text("Couldn't create the backup. Please try again."), findsOneWidget);
    await finish(tester);
  });

  testWidgets('import: asks first, then replaces everything', (tester) async {
    final h = await bootApp(tester);
    await seedAccounts(tester, h.db); // Wallet and Bank
    h.picker.next = await otherBackup(tester);
    await openBackup(tester);
    await tester.tap(find.text('Import backup'));
    await settle(tester);

    expect(find.text('Replace all data?'), findsOneWidget);
    expect(find.textContaining('no photos'), findsOneWidget);
    expect((await real(tester, () => DriftAccountRepository(h.db).watchAccounts().first)).length, 2); // nothing changed yet

    await tester.tap(find.text('Replace'));
    await settleUntil(tester, () => find.text('Backup restored').evaluate().isNotEmpty);
    expect(find.text('Backup restored'), findsOneWidget);
    final names = (await real(tester, () => DriftAccountRepository(h.db).watchAccounts().first)).map((a) => a.name).toList();
    expect(names, ['From backup']);
    await finish(tester);
  });

  testWidgets('import: cancelling the question or the file picker changes nothing', (tester) async {
    final h = await bootApp(tester);
    await seedAccounts(tester, h.db);
    h.picker.next = await otherBackup(tester);
    await openBackup(tester);
    await tester.tap(find.text('Import backup'));
    await settle(tester);
    await tester.tap(find.descendant(of: find.byType(AlertDialog), matching: find.text('Cancel')));
    await settle(tester);
    expect((await real(tester, () => DriftAccountRepository(h.db).watchAccounts().first)).length, 2);

    h.picker.next = null; // the user backs out of the file picker
    await tester.tap(find.text('Import backup'));
    await settle(tester);
    expect(find.text('Replace all data?'), findsNothing);
    expect(h.picker.calls, 2);
    await finish(tester);
  });

  testWidgets('import: a file that is not a backup is refused with a clear message', (tester) async {
    final h = await bootApp(tester);
    await seedAccounts(tester, h.db);
    h.picker.next = utf8.encode('definitely not a zip');
    await openBackup(tester);
    await tester.tap(find.text('Import backup'));
    await settle(tester);
    expect(find.text("That file isn't a WAIS backup."), findsOneWidget);
    expect(find.text('Replace all data?'), findsNothing);
    expect((await real(tester, () => DriftAccountRepository(h.db).watchAccounts().first)).length, 2);
    await finish(tester);
  });

  testWidgets('reset needs the word RESET and then starts fresh', (tester) async {
    final h = await bootApp(tester);
    await seedAccounts(tester, h.db);
    await openBackup(tester);
    await tester.tap(find.text('Reset everything'));
    await settle(tester);

    TextButton confirm() => tester.widget<TextButton>(find.descendant(of: find.byType(AlertDialog), matching: find.widgetWithText(TextButton, 'Reset everything')));
    expect(confirm().onPressed, isNull);
    await tester.enterText(find.byType(TextField), 'reset me');
    await settle(tester);
    expect(confirm().onPressed, isNull);
    await tester.enterText(find.byType(TextField), 'RESET');
    await settle(tester);
    expect(confirm().onPressed, isNotNull);
    await tester.tap(find.descendant(of: find.byType(AlertDialog), matching: find.widgetWithText(TextButton, 'Reset everything')));
    await settleUntil(tester, () => find.text('Everything was reset').evaluate().isNotEmpty);

    expect(find.text('Everything was reset'), findsOneWidget);
    expect(await real(tester, () => DriftAccountRepository(h.db).watchAccounts().first), isEmpty);
    expect((await real(tester, () => DriftAccountRepository(h.db).watchGroups().first)).first.name, 'Cash');
    await finish(tester);
  });

  testWidgets('reset can be cancelled', (tester) async {
    final h = await bootApp(tester);
    await seedAccounts(tester, h.db);
    await openBackup(tester);
    await tester.tap(find.text('Reset everything'));
    await settle(tester);
    await tester.tap(find.descendant(of: find.byType(AlertDialog), matching: find.text('Cancel')));
    await settle(tester);
    expect((await real(tester, () => DriftAccountRepository(h.db).watchAccounts().first)).length, 2);
    await finish(tester);
  });
}
