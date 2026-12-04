import 'dart:convert';
import 'dart:io';

import 'package:archive/archive.dart';
import 'package:wais/core/backup/backup_service.dart';
import 'package:wais/core/db/database.dart';
import 'package:wais/core/db/drift_repositories.dart';
import 'package:wais/core/db/repositories.dart';
import 'package:wais/core/db/tables.dart';
import 'package:wais/core/utils/recurrence.dart';
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:path/path.dart' as p;
import 'package:sqlite3/sqlite3.dart' as sql;

import 'helpers/fake_attachment_files.dart';

/// A database with some data, and a photo on disk.
class World {
  World._(this.db, this.files, this.service);
  final AppDatabase db;
  final FakeAttachmentFiles files;
  final BackupService service;

  static Future<World> create({String account = 'Wallet', int amount = 5000, String photo = 'a.jpg', String? photoText}) async {
    final db = AppDatabase(NativeDatabase.memory());
    final files = FakeAttachmentFiles();
    final accounts = DriftAccountRepository(db);
    final group = (await accounts.watchGroups().first).first;
    final acct = await accounts.addAccount(AccountDraft(groupId: group.id, name: account, openingBalance: 100000));
    final tag = await DriftTagRepository(db).add('Work');
    final photoFile = File(p.join((await files.attachmentsDirectory()).path, photo));
    await photoFile.writeAsString(photoText ?? 'photo of $account');
    await DriftTransactionRepository(db, files).add(TxDraft(
      type: TxType.expense, date: DateTime(2026, 11, 3), amount: amount, accountId: acct, note: 'Lunch',
      tagIds: [tag], photoPaths: ['attachments/$photo'], recurrence: const RecurrenceDraft(frequency: Frequency.monthly),
    ));
    await DriftBudgetRepository(db).replaceAll(overall: 900000, perCategory: {});
    await DriftSettingsRepository(db).set('currency', 'AUD');
    return World._(db, files, BackupService(db: db, files: files));
  }

  Future<void> dispose() async {
    await db.close();
    final dir = await files.attachmentsDirectory();
    if (await dir.exists()) await dir.delete(recursive: true);
  }

  Future<Set<String>> photoNames() async => {
        await for (final e in (await files.attachmentsDirectory()).list(recursive: true))
          if (e is File) p.basename(e.path),
      };
}

Archive unzip(List<int> bytes) => ZipDecoder().decodeBytes(bytes);
List<int> zip(Archive a) => ZipEncoder().encode(a)!;
ArchiveFile entry(String name, List<int> bytes) => ArchiveFile(name, bytes.length, bytes);
List<int> manifest({String app = 'WAIS', int format = 1, int version = 3, String created = '2026-11-10T01:00:00Z'}) =>
    utf8.encode(jsonEncode({'app': app, 'format': format, 'schemaVersion': version, 'createdAt': created}));

void main() {
  late World a, b;
  setUp(() async {
    a = await World.create();
    b = await World.create(account: 'Other', amount: 111, photo: 'b.jpg');
  });
  tearDown(() async {
    await a.dispose();
    await b.dispose();
  });

  group('creating a backup', () {
    test('a zip with a manifest, a database snapshot and the photos', () async {
      final bytes = await a.service.createBackup(now: DateTime.utc(2026, 11, 10, 1));
      final z = unzip(bytes);
      expect(z.files.map((f) => f.name).toSet(), {'manifest.json', 'database.sqlite', 'attachments/a.jpg'});
      final m = jsonDecode(utf8.decode(z.findFile('manifest.json')!.content as List<int>)) as Map;
      expect((m['app'], m['format'], m['schemaVersion'], m['photos']), ('WAIS', 1, 15, 1));
      expect(utf8.decode(z.findFile('attachments/a.jpg')!.content as List<int>), 'photo of Wallet');
      expect(z.findFile('database.sqlite')!.size, greaterThan(1000));
    });

    test('inspect reads the manifest without changing anything', () async {
      final info = await a.service.inspect(await a.service.createBackup(now: DateTime.utc(2026, 11, 10, 1)));
      expect((info.schemaVersion, info.photoCount), (15, 1));
      expect(info.createdAt.toUtc(), DateTime.utc(2026, 11, 10, 1));
    });
  });

  group('restoring', () {
    test('everything comes back: accounts, transactions, tags, budgets, repeats, settings and photos', () async {
      final backup = await a.service.createBackup();
      await b.service.restore(backup);

      final accounts = await DriftAccountRepository(b.db).watchAccounts().first;
      expect(accounts.map((x) => x.name), ['Wallet']); // B's own "Other" account is gone
      final tx = (await DriftTransactionRepository(b.db, b.files).watchAll().first).single;
      expect((tx.amount, tx.note), (5000, 'Lunch'));
      final detail = (await DriftTransactionRepository(b.db, b.files).getDetail(tx.id))!;
      expect(detail.photoPaths, ['attachments/a.jpg']);
      expect(detail.tagIds.length, 1);
      expect(detail.frequency, Frequency.monthly);
      expect((await DriftTagRepository(b.db).watchAll().first).single.name, 'Work');
      expect((await DriftBudgetRepository(b.db).watchAll().first).single.amount, 900000);
      expect(await DriftSettingsRepository(b.db).get('currency'), 'AUD');
      expect((await DriftRecurringRepository(b.db).watchAll().first).single.occurrences, 1);
      expect(await b.photoNames(), {'a.jpg'}); // B's own photo was replaced
      expect(await File(p.join((await b.files.attachmentsDirectory()).path, 'a.jpg')).readAsString(), 'photo of Wallet');
    });

    test('the app\'s streams see the restored data', () async {
      final seen = <int>[];
      final sub = DriftAccountRepository(b.db).watchAccounts().listen((l) => seen.add(l.length));
      await Future<void>.delayed(const Duration(milliseconds: 50));
      await b.service.restore(await a.service.createBackup());
      await Future<void>.delayed(const Duration(milliseconds: 100));
      await sub.cancel();
      expect(seen.last, 1);
      expect((await DriftAccountRepository(b.db).watchAccounts().first).single.name, 'Wallet');
    });

    test('settings that belong to the device are kept', () async {
      await DriftSettingsRepository(b.db).set('lock_enabled', '1');
      await DriftSettingsRepository(b.db).set('lock_biometrics', '1');
      await DriftSettingsRepository(a.db).set('lock_enabled', '0'); // in the backup, but must not be restored
      await b.service.restore(await a.service.createBackup());
      expect(await DriftSettingsRepository(b.db).get('lock_enabled'), '1');
      expect(await DriftSettingsRepository(b.db).get('lock_biometrics'), '1');
      expect(await DriftSettingsRepository(b.db).get('currency'), 'AUD'); // ordinary settings do come back
    });

    test('notification switches belong to the device: permission was never asked on a restored phone', () async {
      await DriftSettingsRepository(a.db).set('reminder_enabled', '1');
      await DriftSettingsRepository(a.db).set('inactivity_enabled', '1');
      await DriftSettingsRepository(a.db).set('inactivity_hour', '8');
      await b.service.restore(await a.service.createBackup());
      expect(await DriftSettingsRepository(b.db).get('reminder_enabled'), isNull); // stays off here until switched on
      expect(await DriftSettingsRepository(b.db).get('inactivity_enabled'), isNull);
      expect(await DriftSettingsRepository(b.db).get('inactivity_hour'), '8'); // the chosen time does come back
    });

    test('a backup made before repeat rules had paused/anchor/fee columns still restores', () async {
      final z = unzip(await a.service.createBackup());
      final scratch = await Directory.systemTemp.createTemp('old-backup');
      final path = p.join(scratch.path, 'old.sqlite');
      await File(path).writeAsBytes(z.findFile('database.sqlite')!.content as List<int>);
      final old = sql.sqlite3.open(path);
      for (final c in ['anchor_day', 'paused', 'fee_minor', 'occurrences']) {
        old.execute('ALTER TABLE recurring_rules DROP COLUMN $c');
      }
      old.execute('PRAGMA user_version = 2');
      old.dispose();
      final bytes = zip(Archive()
        ..addFile(entry('manifest.json', manifest(version: 2)))
        ..addFile(entry('database.sqlite', await File(path).readAsBytes())));
      await scratch.delete(recursive: true);

      await b.service.restore(bytes);
      final r = (await DriftRecurringRepository(b.db).watchAll().first).single;
      expect((r.paused, r.occurrences, r.feeMinor), (false, 1, 0)); // the new columns take their defaults
      expect((await DriftTransactionRepository(b.db, b.files).watchAll().first).length, 1);
    });

    test('a version 8 backup (descriptions, goals with no linked account) restores, and the old descriptions survive', () async {
      await DriftGoalRepository(a.db).add(GoalDraft(name: 'Trip', target: 100000));
      final z = unzip(await a.service.createBackup());
      final scratch = await Directory.systemTemp.createTemp('v8-backup');
      final path = p.join(scratch.path, 'v8.sqlite');
      await File(path).writeAsBytes(z.findFile('database.sqlite')!.content as List<int>);
      final old = sql.sqlite3.open(path);
      old.execute("UPDATE transactions SET description = 'Old description'");
      old.execute('ALTER TABLE goals DROP COLUMN account_id');
      old.execute('PRAGMA user_version = 8');
      old.execute("INSERT INTO app_settings (key, value) VALUES ('copy_description', '1'), ('last_account_id', '1')");
      old.dispose();
      final bytes = zip(Archive()
        ..addFile(entry('manifest.json', manifest(version: 8)))
        ..addFile(entry('database.sqlite', await File(path).readAsBytes())));
      await scratch.delete(recursive: true);

      await b.service.restore(bytes);
      final t = (await DriftTransactionRepository(b.db, b.files).watchAll().first).single;
      expect(t.description, 'Old description'); // no longer editable, but not lost
      expect(t.note, 'Lunch');
      final g = (await DriftGoalRepository(b.db).watchAll().first).single;
      expect(g.accountId, isNull); // old goals stay on manual contributions
    });

    test('a backup made before the rename (manifest says CashCompass) still restores', () async {
      final z = unzip(await a.service.createBackup(now: DateTime.utc(2026, 11, 10, 1)));
      final old = zip(Archive()
        ..addFile(entry('manifest.json', manifest(app: 'CashCompass')))
        ..addFile(entry('database.sqlite', z.findFile('database.sqlite')!.content as List<int>)));
      await b.service.restore(old);
      expect((await DriftAccountRepository(b.db).watchAccounts().first).single.name, isNot('Other'));
    });
  });

  group('a bad file changes nothing', () {
    Future<void> expectUntouched() async {
      expect((await DriftAccountRepository(b.db).watchAccounts().first).single.name, 'Other');
      expect(await b.photoNames(), {'b.jpg'});
    }

    Future<void> expectRejected(List<int> bytes, BackupProblem problem) async {
      await expectLater(b.service.restore(bytes), throwsA(isA<BackupException>().having((e) => e.problem, 'problem', problem)));
      await expectUntouched();
    }

    test('not a zip at all', () async => expectRejected(utf8.encode('hello'), BackupProblem.notABackup));
    test('a zip of something else', () async => expectRejected(zip(Archive()..addFile(entry('notes.txt', [1, 2, 3]))), BackupProblem.notABackup));
    test('a manifest from another app or format', () async {
      final db = unzip(await a.service.createBackup()).findFile('database.sqlite')!.content as List<int>;
      await expectRejected(zip(Archive()..addFile(entry('manifest.json', manifest(app: 'Other')))..addFile(entry('database.sqlite', db))), BackupProblem.notABackup);
      await expectRejected(zip(Archive()..addFile(entry('manifest.json', manifest(format: 99)))..addFile(entry('database.sqlite', db))), BackupProblem.notABackup);
      await expectRejected(zip(Archive()..addFile(entry('manifest.json', utf8.encode('{oops')))..addFile(entry('database.sqlite', db))), BackupProblem.notABackup);
    });
    test('made by a newer version of the app', () async {
      final db = unzip(await a.service.createBackup()).findFile('database.sqlite')!.content as List<int>;
      await expectRejected(zip(Archive()..addFile(entry('manifest.json', manifest(version: 99)))..addFile(entry('database.sqlite', db))), BackupProblem.tooNew);
    });
    test('a damaged database', () async {
      final junk = List<int>.generate(5000, (i) => i % 251);
      await expectRejected(zip(Archive()..addFile(entry('manifest.json', manifest()))..addFile(entry('database.sqlite', junk))), BackupProblem.damaged);
    });
    test('a database that is not ours', () async {
      final scratch = await Directory.systemTemp.createTemp('foreign');
      final path = p.join(scratch.path, 'x.sqlite');
      final foreign = sql.sqlite3.open(path)..execute('CREATE TABLE notes (id INTEGER)');
      foreign.dispose();
      final bytes = await File(path).readAsBytes();
      await scratch.delete(recursive: true);
      await expectRejected(zip(Archive()..addFile(entry('manifest.json', manifest()))..addFile(entry('database.sqlite', bytes))), BackupProblem.notABackup);
    });
  });

  test('photo names that try to escape the photos folder are ignored', () async {
    final z = unzip(await a.service.createBackup());
    final bytes = zip(Archive()
      ..addFile(entry('manifest.json', z.findFile('manifest.json')!.content as List<int>))
      ..addFile(entry('database.sqlite', z.findFile('database.sqlite')!.content as List<int>))
      ..addFile(entry('attachments/../escaped.txt', [1, 2, 3]))
      ..addFile(entry('/etc/escaped2.txt', [1, 2, 3]))
      ..addFile(entry('attachments/ok.jpg', [9, 9])));
    await b.service.restore(bytes);
    final dir = await b.files.attachmentsDirectory();
    expect(await b.photoNames(), {'ok.jpg'});
    expect(File(p.join(dir.parent.path, 'escaped.txt')).existsSync(), isFalse);
  });

  test('reset deletes everything, removes the photos and brings back the starting groups and categories', () async {
    await a.service.reset();
    expect(await DriftAccountRepository(a.db).watchAccounts().first, isEmpty);
    expect(await DriftTransactionRepository(a.db, a.files).watchAll().first, isEmpty);
    expect(await DriftTagRepository(a.db).watchAll().first, isEmpty);
    expect(await DriftBudgetRepository(a.db).watchAll().first, isEmpty);
    expect(await DriftSettingsRepository(a.db).get('currency'), isNull);
    expect(await a.photoNames(), isEmpty);
    expect((await DriftAccountRepository(a.db).watchGroups().first).first.name, 'Cash');
    expect((await DriftCategoryRepository(a.db).watchAll().first), isNotEmpty);
    // and it can be used again straight away
    final g = (await DriftAccountRepository(a.db).watchGroups().first).first;
    expect(await DriftAccountRepository(a.db).addAccount(AccountDraft(groupId: g.id, name: 'Fresh')), greaterThan(0));
  });
}
