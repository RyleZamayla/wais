import 'dart:convert';
import 'dart:math';

import 'package:crypto/crypto.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:local_auth/local_auth.dart';

/// Digits in a passcode.
const int kPasscodeLength = 4;

/// Where the passcode hash is kept. The device implementation uses the iOS Keychain.
abstract class LockStore {
  Future<String?> read();
  Future<void> write(String value);
  Future<void> delete();
}

class SecureLockStore implements LockStore {
  static const _key = 'passcode_hash_v1';
  final _storage = const FlutterSecureStorage();

  @override
  Future<String?> read() => _storage.read(key: _key);
  @override
  Future<void> write(String value) => _storage.write(key: _key, value: value);
  @override
  Future<void> delete() => _storage.delete(key: _key);
}

/// Compares without stopping at the first difference.
bool constantTimeEquals(List<int> a, List<int> b) {
  if (a.length != b.length) return false;
  var diff = 0;
  for (var i = 0; i < a.length; i++) {
    diff |= a[i] ^ b[i];
  }
  return diff == 0;
}

/// Sets and checks the passcode. The code itself is never stored, only a salted, repeatedly
/// hashed digest of it.
class LockService {
  LockService(this._store, {Random? random}) : _random = random ?? Random.secure();

  final LockStore _store;
  final Random _random;
  static const _rounds = 10000;

  Future<bool> get hasPasscode async => (await _store.read()) != null;

  List<int> _digest(String code, List<int> salt) {
    var h = sha256.convert([...salt, ...utf8.encode(code)]).bytes;
    for (var i = 0; i < _rounds; i++) {
      h = sha256.convert([...h, ...salt]).bytes;
    }
    return h;
  }

  bool isValidFormat(String code) => RegExp('^\\d{$kPasscodeLength}\$').hasMatch(code);

  Future<void> setPasscode(String code) async {
    if (!isValidFormat(code)) throw ArgumentError('A passcode is $kPasscodeLength digits');
    final salt = List<int>.generate(16, (_) => _random.nextInt(256));
    await _store.write('v1:${base64.encode(salt)}:${base64.encode(_digest(code, salt))}');
  }

  Future<bool> verify(String code) async {
    final stored = await _store.read();
    if (stored == null || !isValidFormat(code)) return false;
    final parts = stored.split(':');
    if (parts.length != 3 || parts[0] != 'v1') return false;
    try {
      return constantTimeEquals(_digest(code, base64.decode(parts[1])), base64.decode(parts[2]));
    } on FormatException {
      return false;
    }
  }

  Future<void> clear() => _store.delete();
}

/// Face ID / Touch ID. Faked in tests.
abstract class BiometricAuth {
  Future<bool> isAvailable();
  Future<bool> authenticate(String reason);
}

class DeviceBiometricAuth implements BiometricAuth {
  final _auth = LocalAuthentication();

  @override
  Future<bool> isAvailable() async {
    try {
      return await _auth.isDeviceSupported() && await _auth.canCheckBiometrics;
    } catch (_) {
      return false;
    }
  }

  @override
  Future<bool> authenticate(String reason) async {
    try {
      return await _auth.authenticate(localizedReason: reason, biometricOnly: true);
    } catch (_) {
      return false; // cancelled, locked out or unavailable: fall back to the passcode
    }
  }
}
