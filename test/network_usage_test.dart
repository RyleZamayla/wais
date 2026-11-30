import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

/// The privacy policy promises that the only thing WAIS looks up online is an exchange rate, and the
/// Android INTERNET permission is declared for that alone. Android cannot limit the permission to one
/// host, so this test is the guard: any other code that opens a network connection fails it, and
/// whoever adds one has to update the policy (site/privacy.html and the in-app screen) first.
void main() {
  const allowed = 'lib/core/services/fx_service.dart';
  final networkUse = RegExp(
    r'HttpClient\s*\(|package:http/|package:dio/|WebSocket|Socket\.connect|RawSocket|Uri\.https?\s*\(|launchUrl|canLaunchUrl|NetworkImage|Image\.network|loadString\(\s*.https?:',
  );

  test('only the exchange-rate lookup uses the network', () {
    final offenders = <String>[];
    for (final f in Directory('lib').listSync(recursive: true).whereType<File>()) {
      final path = f.path.replaceAll('\\', '/');
      if (!path.endsWith('.dart') || path == allowed) continue;
      final lines = f.readAsLinesSync();
      for (var i = 0; i < lines.length; i++) {
        final line = lines[i];
        if (line.trimLeft().startsWith('//')) continue; // a comment may mention a URL
        if (networkUse.hasMatch(line)) offenders.add('$path:${i + 1}: ${line.trim()}');
      }
    }
    expect(offenders, isEmpty, reason: 'Network use outside $allowed. Update the privacy policy before adding any.');
  });

  test('no networking package is a dependency', () {
    final pubspec = File('pubspec.yaml').readAsStringSync();
    final deps = pubspec.split('dev_dependencies:').first;
    for (final name in ['http:', 'dio:', 'web_socket_channel:', 'firebase_core:', 'firebase_analytics:', 'google_mobile_ads:']) {
      expect(deps.contains('\n  $name'), isFalse, reason: '$name would add network or tracking behaviour the policy says WAIS does not have.');
    }
  });
}
