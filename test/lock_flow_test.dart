import 'package:cashcompass/core/db/drift_repositories.dart';
import 'package:cashcompass/core/security/lock_service.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'helpers/app_harness.dart';
import 'helpers/fake_security.dart';

Future<void> code(WidgetTester tester, String digits) async {
  for (final d in digits.split('')) {
    await tester.tap(find.byKey(ValueKey('pad-$d')));
    await tester.pump(const Duration(milliseconds: 20));
  }
  await settle(tester);
}

/// A passcode already set, as it would be after restarting the app.
Future<void> withPasscode(dynamic db, FakeLockStore store, {bool biometrics = false}) async {
  await LockService(store).setPasscode('1234');
  await DriftSettingsRepository(db).set('lock_enabled', '1');
  if (biometrics) await DriftSettingsRepository(db).set('lock_biometrics', '1');
}

Future<void> background(WidgetTester tester) async {
  tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.inactive);
  tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.hidden);
  tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.paused);
  await tester.pump();
}

Future<void> foreground(WidgetTester tester) async {
  tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.hidden);
  tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.inactive);
  tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
  await settle(tester);
}

Future<void> openPasscode(WidgetTester tester) async {
  await tester.tap(find.text('More'));
  await settle(tester);
  await tester.tap(find.text('Passcode'));
  await settle(tester);
}

final lockScreen = find.text('Enter passcode');

void main() {
  group('turning it on', () {
    testWidgets('set a passcode, confirm it, and the app stays unlocked for now', (tester) async {
      final h = await bootApp(tester);
      await openPasscode(tester);
      await tester.tap(find.text('Turn on passcode'));
      await settle(tester);
      expect(find.text('Enter a new passcode'), findsOneWidget);
      await code(tester, '1234');
      expect(find.text('Enter it again to confirm'), findsOneWidget);
      await code(tester, '1234');

      expect(find.text('Passcode turned on'), findsOneWidget);
      expect(lockScreen, findsNothing);
      expect(h.lockStore.value, startsWith('v1:'));
      expect(h.lockStore.value!.contains('1234'), isFalse);
      expect(await real(tester, () => DriftSettingsRepository(h.db).get('lock_enabled')), '1');
      await tester.tap(find.byTooltip('Back'));
      await settle(tester);
      expect(find.text('On'), findsOneWidget); // More shows the state
      await finish(tester);
    });

    testWidgets('a confirmation that does not match starts again', (tester) async {
      final h = await bootApp(tester);
      await openPasscode(tester);
      await tester.tap(find.text('Turn on passcode'));
      await settle(tester);
      await code(tester, '1234');
      await code(tester, '4321');
      expect(find.text("The passcodes didn't match. Try again."), findsOneWidget);
      expect(find.text('Enter a new passcode'), findsOneWidget);
      expect(h.lockStore.value, isNull);
      await finish(tester);
    });
  });

  group('locking', () {
    testWidgets('a set passcode locks the app when it opens', (tester) async {
      await bootApp(tester, beforeLaunch: (db, store) => withPasscode(db, store));
      expect(lockScreen, findsOneWidget);
      await finish(tester);
    });

    testWidgets('the right code unlocks it, a wrong one does not', (tester) async {
      await bootApp(tester, beforeLaunch: (db, store) => withPasscode(db, store));
      await code(tester, '9999');
      expect(find.text('Wrong passcode'), findsOneWidget);
      expect(lockScreen, findsOneWidget);
      await code(tester, '1234');
      expect(lockScreen, findsNothing);
      await finish(tester);
    });

    testWidgets('going to the background locks it again', (tester) async {
      await bootApp(tester, beforeLaunch: (db, store) => withPasscode(db, store));
      await code(tester, '1234');
      expect(lockScreen, findsNothing);
      await background(tester);
      await foreground(tester);
      expect(lockScreen, findsOneWidget);
      await code(tester, '1234');
      expect(lockScreen, findsNothing);
      await finish(tester);
    });

    testWidgets('with no passcode nothing ever locks', (tester) async {
      await bootApp(tester);
      await background(tester);
      await foreground(tester);
      expect(lockScreen, findsNothing);
      expect(find.byKey(const ValueKey('privacy-cover')), findsNothing);
      await finish(tester);
    });

    testWidgets('while inactive the app is hidden by a cover, so the app switcher shows nothing', (tester) async {
      await bootApp(tester, beforeLaunch: (db, store) => withPasscode(db, store));
      await code(tester, '1234');
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.inactive);
      await tester.pump();
      expect(find.byKey(const ValueKey('privacy-cover')), findsOneWidget);
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
      await tester.pump();
      expect(find.byKey(const ValueKey('privacy-cover')), findsNothing);
      expect(lockScreen, findsNothing); // a brief interruption (e.g. a system dialog) does not lock
      await finish(tester);
    });

    testWidgets('five wrong codes block entry for 30 seconds', (tester) async {
      final h = await bootApp(tester, beforeLaunch: (db, store) => withPasscode(db, store));
      for (var i = 0; i < 5; i++) {
        await code(tester, '0000');
      }
      expect(find.textContaining('Too many attempts'), findsOneWidget);

      await code(tester, '1234'); // ignored while blocked
      expect(lockScreen, findsOneWidget);

      h.clock.advance(const Duration(seconds: 31));
      await tester.pump(const Duration(seconds: 2));
      await settle(tester);
      expect(find.textContaining('Too many attempts'), findsNothing);
      await code(tester, '1234');
      expect(lockScreen, findsNothing);
      await finish(tester);
    });
  });

  group('Face ID / Touch ID', () {
    testWidgets('is offered as soon as the app locks, and a pass unlocks it', (tester) async {
      final h = await bootApp(tester, beforeLaunch: (db, store) => withPasscode(db, store, biometrics: true));
      expect(h.biometrics.attempts, 1);
      expect(lockScreen, findsNothing); // the (fake) Face ID passed
      await finish(tester);
    });

    testWidgets('if it fails the passcode still works, and the button tries again', (tester) async {
      final h = await bootApp(tester, beforeLaunch: (db, store) => withPasscode(db, store, biometrics: true));
      h.biometrics.result = false;
      await background(tester);
      await foreground(tester);
      expect(lockScreen, findsOneWidget);
      expect(h.biometrics.attempts, 2); // it tried again when the app came back
      await tester.tap(find.byKey(const ValueKey('pad-biometric')));
      await settle(tester);
      expect(h.biometrics.attempts, 3);
      expect(lockScreen, findsOneWidget);
      await code(tester, '1234');
      expect(lockScreen, findsNothing);
      await finish(tester);
    });

    testWidgets('no button when it is switched off', (tester) async {
      await bootApp(tester, beforeLaunch: (db, store) => withPasscode(db, store));
      expect(find.byKey(const ValueKey('pad-biometric')), findsNothing);
      await finish(tester);
    });

    testWidgets('the switch is only usable when the device supports it', (tester) async {
      final h = await bootApp(tester, beforeLaunch: (db, store) => withPasscode(db, store));
      h.biometrics.available = false;
      await code(tester, '1234');
      await openPasscode(tester);
      expect(find.text('Not available on this device'), findsOneWidget);
      expect(tester.widget<SwitchListTile>(find.byType(SwitchListTile)).onChanged, isNull);
      await finish(tester);
    });

    testWidgets('the switch turns it on', (tester) async {
      final h = await bootApp(tester, beforeLaunch: (db, store) => withPasscode(db, store));
      await code(tester, '1234');
      await openPasscode(tester);
      await tester.tap(find.byType(SwitchListTile));
      await settle(tester);
      expect(await real(tester, () => DriftSettingsRepository(h.db).get('lock_biometrics')), '1');
      await finish(tester);
    });
  });

  group('changing and turning off', () {
    testWidgets('change: the old code is checked, then the new one replaces it', (tester) async {
      final h = await bootApp(tester, beforeLaunch: (db, store) => withPasscode(db, store));
      await code(tester, '1234');
      await openPasscode(tester);
      await tester.tap(find.text('Change passcode'));
      await settle(tester);
      expect(find.text('Enter your current passcode'), findsOneWidget);
      await code(tester, '0000');
      expect(find.text('Wrong passcode'), findsOneWidget);
      await code(tester, '1234');
      expect(find.text('Enter a new passcode'), findsOneWidget);
      await code(tester, '5678');
      await code(tester, '5678');
      expect(find.text('Passcode changed'), findsOneWidget);

      final service = LockService(h.lockStore);
      expect(await service.verify('1234'), isFalse);
      expect(await service.verify('5678'), isTrue);
      await finish(tester);
    });

    testWidgets('turn off: needs the code, then nothing locks any more', (tester) async {
      final h = await bootApp(tester, beforeLaunch: (db, store) => withPasscode(db, store));
      await code(tester, '1234');
      await real(tester, () => DriftSettingsRepository(h.db).set('lock_biometrics', '1'));
      await openPasscode(tester);
      await tester.tap(find.text('Turn off passcode'));
      await settle(tester);
      await code(tester, '1111');
      expect(find.text('Wrong passcode'), findsOneWidget);
      expect(h.lockStore.value, isNotNull);
      await code(tester, '1234');

      expect(find.text('Passcode turned off'), findsOneWidget);
      expect(h.lockStore.value, isNull);
      expect(await real(tester, () => DriftSettingsRepository(h.db).get('lock_enabled')), '0');
      expect(await real(tester, () => DriftSettingsRepository(h.db).get('lock_biometrics')), '0');
      await background(tester);
      await foreground(tester);
      expect(lockScreen, findsNothing);
      await finish(tester);
    });
  });

  testWidgets('resetting everything also removes the passcode', (tester) async {
    final h = await bootApp(tester, beforeLaunch: (db, store) => withPasscode(db, store));
    await code(tester, '1234');
    await tester.tap(find.text('More'));
    await settle(tester);
    await tester.tap(find.text('Backup'));
    await settle(tester);
    await tester.tap(find.text('Reset everything'));
    await settle(tester);
    await tester.enterText(find.byType(TextField), 'RESET');
    await settle(tester);
    await tester.tap(find.descendant(of: find.byType(AlertDialog), matching: find.widgetWithText(TextButton, 'Reset everything')));
    await settleUntil(tester, () => find.text('Everything was reset').evaluate().isNotEmpty);
    expect(h.lockStore.value, isNull);
    await background(tester);
    await foreground(tester);
    expect(lockScreen, findsNothing);
    await finish(tester);
  });
}
