import 'dart:convert';
import 'dart:io';

import 'package:archive/archive.dart';
import 'package:drift/drift.dart';
import 'package:path/path.dart' as p;
import 'package:sqlite3/sqlite3.dart' as sql;

import '../constants.dart';
import '../db/database.dart';
import '../db/defaults.dart';
import '../services/attachment_files.dart';

/// Why a backup could not be used.
enum BackupProblem { notABackup, damaged, tooNew, tooLarge }

class BackupException implements Exception {
  const BackupException(this.problem);
  final BackupProblem problem;
  @override
  String toString() => 'BackupException($problem)';
}

class BackupInfo {
  const BackupInfo({required this.createdAt, required this.schemaVersion, required this.photoCount});
  final DateTime createdAt;
  final int schemaVersion;
  final int photoCount;
}

/// Settings that belong to this device, not to the data: they stay as they are on restore.
/// The passcode is per device, and so is permission to show notifications: a restored "reminder on"
/// would look switched on while the new phone has never been asked, and nothing would ever show.
const Set<String> kDeviceSettingKeys = {'lock_enabled', 'lock_biometrics', 'reminder_enabled', 'inactivity_enabled', 'plan_reminders_enabled'};

/// Tables in the order they can be filled without breaking references (parents first).
const List<String> _tableOrder = [
  'account_groups', 'accounts', 'categories', 'tags', 'events', 'event_items', 'recurring_rules', 'transactions',
  'transaction_tags', 'budgets', 'goals', 'goal_contributions', 'plans', 'plan_members', 'plan_entries', 'attachments', 'app_settings',
];

/// Backups are a zip: `manifest.json`, `database.sqlite` (a consistent snapshot) and the photos
/// in `attachments/`. Restoring copies the snapshot's rows into the open database inside one
/// transaction, so it either completes or changes nothing.
/// Backups made before the app was renamed carry this name in their manifest.
const _legacyAppName = 'CashCompass';

class BackupService {
  BackupService({required this.db, required this.files, Directory? tempDir}) : _tempDir = tempDir;

  final AppDatabase db;
  final AttachmentFiles files;
  final Directory? _tempDir;

  static const int _format = 1;
  static const int _maxBytes = 1024 * 1024 * 1024; // refuse anything that unpacks to more than 1 GB

  Future<Directory> _scratch() async => await (_tempDir ?? Directory.systemTemp).createTemp('cashcompass-backup');

  /// The zip file's bytes.
  Future<List<int>> createBackup({DateTime? now}) async {
    final scratch = await _scratch();
    try {
      final snapshot = p.join(scratch.path, 'database.sqlite');
      await db.customStatement('VACUUM INTO ?', [snapshot]);
      final archive = Archive();
      final dbBytes = await File(snapshot).readAsBytes();
      archive.addFile(ArchiveFile('database.sqlite', dbBytes.length, dbBytes));

      var photos = 0;
      final dir = await files.attachmentsDirectory();
      await for (final e in dir.list(recursive: true, followLinks: false)) {
        if (e is! File) continue;
        final bytes = await e.readAsBytes();
        archive.addFile(ArchiveFile('attachments/${p.relative(e.path, from: dir.path).replaceAll(r'\', '/')}', bytes.length, bytes));
        photos++;
      }
      final manifest = utf8.encode(jsonEncode({
        'app': kAppName, 'format': _format, 'schemaVersion': db.schemaVersion,
        'createdAt': (now ?? DateTime.now()).toUtc().toIso8601String(), 'photos': photos,
      }));
      archive.addFile(ArchiveFile('manifest.json', manifest.length, manifest));
      return ZipEncoder().encode(archive)!;
    } finally {
      await scratch.delete(recursive: true);
    }
  }

  /// Checks a backup without changing anything.
  Future<BackupInfo> inspect(List<int> zipBytes) async {
    final archive = _decode(zipBytes);
    return _check(archive).$1;
  }

  Archive _decode(List<int> bytes) {
    try {
      final archive = ZipDecoder().decodeBytes(bytes);
      final total = archive.files.fold<int>(0, (s, f) => s + f.size);
      if (total > _maxBytes) throw const BackupException(BackupProblem.tooLarge);
      return archive;
    } on BackupException {
      rethrow;
    } catch (_) {
      throw const BackupException(BackupProblem.notABackup);
    }
  }

  (BackupInfo, ArchiveFile) _check(Archive archive) {
    final manifestFile = archive.findFile('manifest.json');
    final dbFile = archive.findFile('database.sqlite');
    if (manifestFile == null || dbFile == null) throw const BackupException(BackupProblem.notABackup);
    final Map<String, dynamic> m;
    try {
      m = jsonDecode(utf8.decode(manifestFile.content as List<int>)) as Map<String, dynamic>;
    } catch (_) {
      throw const BackupException(BackupProblem.notABackup);
    }
    if ((m['app'] != kAppName && m['app'] != _legacyAppName) || m['format'] != _format) throw const BackupException(BackupProblem.notABackup);
    final version = m['schemaVersion'];
    if (version is! int) throw const BackupException(BackupProblem.notABackup);
    if (version > db.schemaVersion) throw const BackupException(BackupProblem.tooNew);
    final created = DateTime.tryParse('${m['createdAt']}');
    if (created == null) throw const BackupException(BackupProblem.notABackup);
    final photos = archive.files.where((f) => f.isFile && _isPhoto(f.name)).length;
    return (BackupInfo(createdAt: created.toLocal(), schemaVersion: version, photoCount: photos), dbFile);
  }

  /// A photo entry with a plain relative name: nothing that could escape the photos folder.
  bool _isPhoto(String name) =>
      name.startsWith('attachments/') && !name.contains('..') && !name.contains(r'\') && !name.startsWith('/') && !name.endsWith('/');

  /// Replaces all data with the backup's. Throws [BackupException] (and changes nothing) if the
  /// file is not usable.
  Future<BackupInfo> restore(List<int> zipBytes) async {
    final archive = _decode(zipBytes);
    final (info, dbEntry) = _check(archive);
    final scratch = await _scratch();
    try {
      final candidate = p.join(scratch.path, 'candidate.sqlite');
      await File(candidate).writeAsBytes(dbEntry.content as List<int>, flush: true);
      final columns = _readCandidate(candidate, info.schemaVersion);
      await _copyRows(candidate, columns);
      await _replacePhotos(archive);
      db.markTablesUpdated(db.allTables);
      return info;
    } finally {
      await scratch.delete(recursive: true);
    }
  }

  /// Opens the snapshot on its own to make sure it is a healthy database of ours, and returns the
  /// columns each of its tables has (older backups lack newer columns).
  Map<String, List<String>> _readCandidate(String path, int manifestVersion) {
    sql.Database? c;
    try {
      c = sql.sqlite3.open(path, mode: sql.OpenMode.readOnly);
      final check = c.select('PRAGMA integrity_check');
      if (check.isEmpty || check.first.values.first != 'ok') throw const BackupException(BackupProblem.damaged);
      final userVersion = c.select('PRAGMA user_version').first.values.first as int;
      if (userVersion > db.schemaVersion) throw const BackupException(BackupProblem.tooNew);
      final out = <String, List<String>>{};
      for (final t in _tableOrder) {
        final cols = [for (final r in c.select('PRAGMA table_info($t)')) r['name'] as String];
        if (cols.isEmpty && (t == 'transactions' || t == 'accounts')) throw const BackupException(BackupProblem.notABackup);
        if (cols.isNotEmpty) out[t] = cols;
      }
      return out;
    } on BackupException {
      rethrow;
    } catch (_) {
      throw const BackupException(BackupProblem.damaged);
    } finally {
      c?.dispose();
    }
  }

  /// Clears every table and fills it from the snapshot, columns the snapshot lacks taking their
  /// defaults. All or nothing.
  Future<void> _copyRows(String candidate, Map<String, List<String>> backupColumns) async {
    final keep = <String, String>{};
    for (final r in await db.customSelect("SELECT key, value FROM app_settings WHERE key IN (${kDeviceSettingKeys.map((_) => '?').join(',')})",
            variables: [for (final k in kDeviceSettingKeys) Variable<String>(k)]).get()) {
      keep[r.read<String>('key')] = r.read<String>('value');
    }

    await db.customStatement('ATTACH DATABASE ? AS bk', [candidate]);
    try {
      await db.transaction(() async {
        await db.customStatement('PRAGMA defer_foreign_keys = ON');
        for (final t in _tableOrder.reversed) {
          await db.customStatement('DELETE FROM $t');
        }
        for (final t in _tableOrder) {
          final theirs = backupColumns[t];
          if (theirs == null) continue;
          final mine = [for (final r in await db.customSelect('PRAGMA main.table_info($t)').get()) r.read<String>('name')];
          final shared = mine.where(theirs.contains).toList();
          if (shared.isEmpty) continue;
          final list = shared.join(', ');
          await db.customStatement('INSERT INTO main.$t ($list) SELECT $list FROM bk.$t');
        }
        // Settings that belong to this device are not taken from the backup.
        for (final k in kDeviceSettingKeys) {
          await db.customStatement('DELETE FROM app_settings WHERE key = ?', [k]);
        }
        for (final e in keep.entries) {
          await db.customStatement('INSERT OR REPLACE INTO app_settings (key, value) VALUES (?, ?)', [e.key, e.value]);
        }
      });
    } finally {
      await db.customStatement('DETACH DATABASE bk');
    }
  }

  Future<void> _replacePhotos(Archive archive) async {
    final dir = await files.attachmentsDirectory();
    await for (final e in dir.list(followLinks: false)) {
      await e.delete(recursive: true);
    }
    for (final f in archive.files) {
      if (!f.isFile || !_isPhoto(f.name)) continue;
      final target = File(p.join(dir.path, f.name.substring('attachments/'.length)));
      if (!p.isWithin(dir.path, target.path)) continue; // belt and braces against odd names
      await target.parent.create(recursive: true);
      await target.writeAsBytes(f.content as List<int>, flush: true);
    }
  }

  /// Deletes everything and puts the starting groups and categories back.
  Future<void> reset() async {
    await db.transaction(() async {
      await db.customStatement('PRAGMA defer_foreign_keys = ON');
      for (final t in _tableOrder.reversed) {
        await db.customStatement('DELETE FROM $t');
      }
    });
    final dir = await files.attachmentsDirectory();
    await for (final e in dir.list(followLinks: false)) {
      await e.delete(recursive: true);
    }
    await insertDefaultsIfNeeded(db);
    db.markTablesUpdated(db.allTables);
  }
}
