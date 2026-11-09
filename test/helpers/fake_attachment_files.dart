import 'dart:io';

import 'package:cashcompass/core/services/attachment_files.dart';

/// In-memory stand-in for photo storage: no camera, no disk.
class FakeAttachmentFiles implements AttachmentFiles {
  /// Relative paths that the next calls to [pick] will return, in order.
  final List<String> toPick = [];
  final List<String> deleted = [];

  @override
  Future<String?> pick({required bool camera}) async => toPick.isEmpty ? null : toPick.removeAt(0);

  @override
  Future<void> delete(String relativePath) async => deleted.add(relativePath);

  @override
  Future<File> resolve(String relativePath) async => File('/nonexistent/$relativePath');
}
