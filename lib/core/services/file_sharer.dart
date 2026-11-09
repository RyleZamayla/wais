import 'dart:io';
import 'dart:ui';

import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';
import 'package:share_plus/share_plus.dart';

/// Hands a generated file to the system share sheet. Faked in tests.
abstract class FileSharer {
  /// [origin] is where an iPad popover should point; it is ignored on phones.
  Future<void> shareFile({required String fileName, required List<int> bytes, required String mimeType, Rect? origin});
}

class DeviceFileSharer implements FileSharer {
  @override
  Future<void> shareFile({required String fileName, required List<int> bytes, required String mimeType, Rect? origin}) async {
    final dir = await getTemporaryDirectory();
    final file = File(p.join(dir.path, fileName));
    await file.writeAsBytes(bytes, flush: true);
    try {
      await SharePlus.instance.share(ShareParams(
        files: [XFile(file.path, mimeType: mimeType)],
        subject: fileName,
        sharePositionOrigin: origin,
      ));
    } finally {
      // The file holds financial data: don't leave a copy lying around once sharing is done.
      try {
        if (await file.exists()) await file.delete();
      } catch (_) {}
    }
  }
}
