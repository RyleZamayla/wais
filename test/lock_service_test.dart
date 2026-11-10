import 'dart:math';

import 'package:cashcompass/core/security/lock_service.dart';
import 'package:flutter_test/flutter_test.dart';

import 'helpers/fake_security.dart';

void main() {
  late FakeLockStore store;
  late LockService service;
  setUp(() {
    store = FakeLockStore();
    service = LockService(store, random: Random(1));
  });

  test('no passcode until one is set', () async {
    expect(await service.hasPasscode, isFalse);
    expect(await service.verify('1234'), isFalse);
  });

  test('the right code is accepted and a wrong one is not', () async {
    await service.setPasscode('4821');
    expect(await service.hasPasscode, isTrue);
    expect(await service.verify('4821'), isTrue);
    expect(await service.verify('4822'), isFalse);
    expect(await service.verify('0000'), isFalse);
    expect(await service.verify(''), isFalse);
  });

  test('the code itself is never stored', () async {
    await service.setPasscode('4821');
    expect(store.value, startsWith('v1:'));
    expect(store.value!.contains('4821'), isFalse);
    expect(store.value!.split(':').length, 3);
  });

  test('each passcode gets its own salt, so the same code does not store the same value', () async {
    await service.setPasscode('4821');
    final first = store.value;
    await service.setPasscode('4821');
    expect(store.value, isNot(first));
    expect(await service.verify('4821'), isTrue);
  });

  test('only four digits are accepted', () async {
    for (final bad in ['', '123', '12345', 'abcd', '12a4', '12 4', '١٢٣٤']) {
      expect(() => service.setPasscode(bad), throwsArgumentError, reason: bad);
      expect(await service.verify(bad), isFalse, reason: bad);
    }
    expect(store.value, isNull);
  });

  test('changing the code replaces the old one', () async {
    await service.setPasscode('1111');
    await service.setPasscode('2222');
    expect(await service.verify('1111'), isFalse);
    expect(await service.verify('2222'), isTrue);
  });

  test('clearing removes the passcode', () async {
    await service.setPasscode('1111');
    await service.clear();
    expect(await service.hasPasscode, isFalse);
    expect(await service.verify('1111'), isFalse);
  });

  test('a damaged or unknown stored value never lets anyone in', () async {
    for (final broken in ['garbage', 'v1:only', 'v2:aaaa:bbbb', 'v1:!!!:???', 'v1::']) {
      store.value = broken;
      expect(await service.verify('1234'), isFalse, reason: broken);
    }
  });

  test('constantTimeEquals', () {
    expect(constantTimeEquals([1, 2, 3], [1, 2, 3]), isTrue);
    expect(constantTimeEquals([1, 2, 3], [1, 2, 4]), isFalse);
    expect(constantTimeEquals([1, 2, 3], [1, 2]), isFalse);
    expect(constantTimeEquals([], []), isTrue);
  });
}
