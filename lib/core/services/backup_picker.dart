import 'dart:io';

import 'package:file_picker/file_picker.dart';

/// Lets the user choose a backup file. Faked in tests.
abstract class BackupFilePicker {
  /// The bytes of the chosen file, or null if the user cancelled.
  Future<List<int>?> pickBackup();
}

class DeviceBackupFilePicker implements BackupFilePicker {
  @override
  Future<List<int>?> pickBackup() async {
    final picked = await FilePicker.pickFiles(type: FileType.custom, allowedExtensions: const ['zip']);
    final path = picked.isEmpty ? null : picked.first.path;
    return path == null ? null : File(path).readAsBytes();
  }
}
