import 'dart:io';

import 'package:image_picker/image_picker.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';

/// Photos attached to transactions live in the app's documents folder. Only the
/// relative path (attachments/NAME) is stored in the database, because the
/// absolute app folder can change between installs and updates on iOS.
abstract class AttachmentFiles {
  /// Takes or picks a photo and copies it into app storage. Returns the relative path, or null if cancelled.
  Future<String?> pick({required bool camera});

  /// Deletes a stored photo. Never throws.
  Future<void> delete(String relativePath);

  /// The file for a stored relative path.
  Future<File> resolve(String relativePath);

  /// The folder photos are stored in (created if needed). Used by backup and restore.
  Future<Directory> attachmentsDirectory();
}

class DeviceAttachmentFiles implements AttachmentFiles {
  Future<Directory> _root() async => getApplicationDocumentsDirectory();

  @override
  Future<String?> pick({required bool camera}) async {
    final picked = await ImagePicker().pickImage(
      source: camera ? ImageSource.camera : ImageSource.gallery,
      maxWidth: 1600,
      imageQuality: 80,
    );
    if (picked == null) return null;
    final root = await _root();
    final dir = Directory(p.join(root.path, 'attachments'));
    await dir.create(recursive: true);
    final name = '${DateTime.now().microsecondsSinceEpoch}${p.extension(picked.path)}';
    await File(picked.path).copy(p.join(dir.path, name));
    return p.join('attachments', name);
  }

  @override
  Future<void> delete(String relativePath) async {
    try {
      final f = await resolve(relativePath);
      if (await f.exists()) await f.delete();
    } catch (_) {
      // Best effort: a missing or locked file must never block deleting a transaction.
    }
  }

  @override
  Future<File> resolve(String relativePath) async => File(p.join((await _root()).path, relativePath));

  @override
  Future<Directory> attachmentsDirectory() async {
    final dir = Directory(p.join((await _root()).path, 'attachments'));
    await dir.create(recursive: true);
    return dir;
  }
}
