import 'dart:io';

import 'package:integration_test/integration_test_driver_extended.dart';

/// Saves each screenshot the test takes into the folder named by SHOTS_DIR.
Future<void> main() async {
  final dir = Directory(Platform.environment['SHOTS_DIR'] ?? 'build/shots')..createSync(recursive: true);
  await integrationDriver(
    onScreenshot: (name, bytes, [args]) async {
      File('${dir.path}/$name.png').writeAsBytesSync(bytes);
      return true;
    },
  );
}
