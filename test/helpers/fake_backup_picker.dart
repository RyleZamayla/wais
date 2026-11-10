import 'package:cashcompass/core/services/backup_picker.dart';

class FakeBackupPicker implements BackupFilePicker {
  /// What the next call returns (null = the user cancelled).
  List<int>? next;
  int calls = 0;

  @override
  Future<List<int>?> pickBackup() async {
    calls++;
    return next;
  }
}
