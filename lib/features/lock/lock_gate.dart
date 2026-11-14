import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/db/providers.dart';
import '../../core/theme/app_theme.dart';
import '../../core/widgets/wais_mark.dart';
import '../../l10n/app_localizations.dart';
import 'passcode_pad.dart';

const int _maxAttempts = 5;
const Duration _cooldown = Duration(seconds: 30);

/// Wraps the whole app. While a passcode is set it
/// - covers the app with the lock screen until the code (or Face ID) is accepted,
/// - locks again whenever the app goes to the background,
/// - hides the app behind a plain cover while it is inactive, so the app switcher shows no data.
class LockGate extends ConsumerStatefulWidget {
  const LockGate({super.key, required this.child});
  final Widget child;

  @override
  ConsumerState<LockGate> createState() => _LockGateState();
}

class _LockGateState extends ConsumerState<LockGate> with WidgetsBindingObserver {
  bool _inactive = false;
  int _failures = 0;
  DateTime? _blockedUntil;
  Timer? _ticker;
  bool _biometricTried = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
  }

  @override
  void dispose() {
    _ticker?.cancel();
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  bool get _lockEnabled => flagOfOptIn(ref.read(settingsMapProvider).value, SettingKeys.lockEnabled);

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (!_lockEnabled) return;
    switch (state) {
      case AppLifecycleState.paused:
      case AppLifecycleState.hidden:
        ref.read(unlockedProvider.notifier).lock();
        _biometricTried = false;
        setState(() => _inactive = true);
      case AppLifecycleState.inactive:
        setState(() => _inactive = true);
      case AppLifecycleState.resumed:
        setState(() => _inactive = false);
      case AppLifecycleState.detached:
        break;
    }
  }

  DateTime _now() => ref.read(clockProvider)();

  int get _secondsLeft {
    final until = _blockedUntil;
    if (until == null) return 0;
    final s = until.difference(_now()).inSeconds + 1;
    return s > 0 ? s : 0;
  }

  Future<String?> _submit(String code, AppLocalizations l) async {
    if (_secondsLeft > 0) return null;
    if (await ref.read(lockServiceProvider).verify(code)) {
      _failures = 0;
      ref.read(unlockedProvider.notifier).unlock();
      return null;
    }
    _failures++;
    if (_failures >= _maxAttempts) {
      _failures = 0;
      _blockedUntil = _now().add(_cooldown);
      _ticker?.cancel();
      _ticker = Timer.periodic(const Duration(seconds: 1), (t) {
        if (!mounted) return t.cancel();
        if (_secondsLeft == 0) t.cancel();
        setState(() {});
      });
      setState(() {});
      return null;
    }
    return l.passcodeWrong;
  }

  Future<void> _biometric(AppLocalizations l) async {
    if (await ref.read(biometricAuthProvider).authenticate(l.biometricReason)) {
      ref.read(unlockedProvider.notifier).unlock();
    }
  }

  @override
  Widget build(BuildContext context) {
    final settings = ref.watch(settingsMapProvider);
    final l = AppLocalizations.of(context);
    // Until the settings are read we cannot tell whether a lock is needed, so show nothing.
    if (!settings.hasValue || l == null) return ColoredBox(color: Theme.of(context).scaffoldBackgroundColor);

    final enabled = flagOfOptIn(settings.value, SettingKeys.lockEnabled);
    final unlocked = ref.watch(unlockedProvider);
    final locked = enabled && !unlocked;
    final biometrics = flagOfOptIn(settings.value, SettingKeys.lockBiometrics);

    if (locked) FocusManager.instance.primaryFocus?.unfocus();
    if (locked && biometrics && !_biometricTried && !_inactive) {
      _biometricTried = true;
      WidgetsBinding.instance.addPostFrameCallback((_) => _biometric(l)); // offer Face ID straight away
    }
    if (!locked) _biometricTried = false;

    return Stack(children: [
      widget.child,
      if (locked) Positioned.fill(child: _LockScreen(onSubmit: (c) => _submit(c, l), onBiometric: biometrics ? () => _biometric(l) : null, waitSeconds: _secondsLeft)),
      if (enabled && _inactive) const Positioned.fill(child: _PrivacyCover(key: ValueKey('privacy-cover'))),
    ]);
  }
}

class _PrivacyCover extends StatelessWidget {
  const _PrivacyCover({super.key});

  @override
  Widget build(BuildContext context) => ColoredBox(color: Theme.of(context).scaffoldBackgroundColor, child: Center(child: Icon(Icons.lock_outline, size: 48, color: context.mc.muted)));
}

class _LockScreen extends StatelessWidget {
  const _LockScreen({required this.onSubmit, required this.onBiometric, required this.waitSeconds});
  final Future<String?> Function(String code) onSubmit;
  final VoidCallback? onBiometric;
  final int waitSeconds;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context)!;
    return Material(
      color: Theme.of(context).scaffoldBackgroundColor,
      child: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            child: Column(mainAxisSize: MainAxisSize.min, children: [
              const WaisMark(size: 72),
              const SizedBox(height: 16),
              Text(l.enterPasscode, style: Theme.of(context).textTheme.titleLarge),
              const SizedBox(height: 24),
              PasscodePad(onComplete: onSubmit, biometricButton: onBiometric, disabledMessage: waitSeconds > 0 ? l.passcodeWait(waitSeconds) : null),
            ]),
          ),
        ),
      ),
    );
  }
}
