import 'dart:ui';

import 'package:cashcompass/core/services/file_sharer.dart';

class SharedFile {
  SharedFile(this.name, this.bytes, this.mimeType);
  final String name;
  final List<int> bytes;
  final String mimeType;
}

/// Records what would have gone to the share sheet.
class FakeFileSharer implements FileSharer {
  final List<SharedFile> shared = [];

  /// Make the next calls fail, as if the file could not be written.
  bool fail = false;

  @override
  Future<void> shareFile({required String fileName, required List<int> bytes, required String mimeType, Rect? origin}) async {
    if (fail) throw StateError('could not share');
    shared.add(SharedFile(fileName, bytes, mimeType));
  }
}
