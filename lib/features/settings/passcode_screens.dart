import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/db/providers.dart';
import '../../core/theme/app_theme.dart';
import '../../l10n/app_localizations.dart';
import '../lock/passcode_pad.dart';

/// More > Passcode: turn the lock on or off, change the code, and choose Face ID / Touch ID.
class PasscodeScreen extends ConsumerStatefulWidget {
  const PasscodeScreen({super.key});

  @override
  ConsumerState<PasscodeScreen> createState() => _PasscodeScreenState();
}

class _PasscodeScreenState extends ConsumerState<PasscodeScreen> {
  bool? _biometricsAvailable;

  @override
  void initState() {
    super.initState();
    ref.read(biometricAuthProvider).isAvailable().then((v) {
      if (mounted) setState(() => _biometricsAvailable = v);
    });
  }

  Future<void> _flow(String mode, String doneMessage) async {
    final ok = await context.push<bool>('/more/passcode/flow?mode=$mode');
    if (ok == true && mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(doneMessage)));
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context)!;
    final settings = ref.watch(settingsMapProvider).value;
    final on = flagOfOptIn(settings, SettingKeys.lockEnabled);
    final biometrics = flagOfOptIn(settings, SettingKeys.lockBiometrics);

    return Scaffold(
      appBar: AppBar(title: Text(l.passcodeTitle)),
      body: ListView(children: [
        Padding(padding: const EdgeInsets.fromLTRB(16, 8, 16, 8), child: Text(l.passcodeIntro, style: const TextStyle(color: AppColors.muted))),
        if (!on)
          ListTile(leading: const Icon(Icons.lock_outline), title: Text(l.passcodeOn), onTap: () => _flow('set', l.passcodeSetDone))
        else ...[
          ListTile(leading: const Icon(Icons.password), title: Text(l.changePasscode), onTap: () => _flow('change', l.passcodeChangedDone)),
          SwitchListTile(
            secondary: const Icon(Icons.fingerprint),
            title: Text(l.useBiometrics),
            subtitle: _biometricsAvailable == false ? Text(l.biometricsUnavailable) : null,
            value: biometrics && _biometricsAvailable != false,
            onChanged: _biometricsAvailable == true ? (v) => ref.putSetting(SettingKeys.lockBiometrics, v ? '1' : '0') : null,
          ),
          ListTile(leading: const Icon(Icons.lock_open_outlined, color: AppColors.expenseRed), title: Text(l.passcodeOff, style: const TextStyle(color: AppColors.expenseRed)), onTap: () => _flow('off', l.passcodeOffDone)),
        ],
      ]),
    );
  }
}

/// Steps through setting, changing or removing the passcode. Pops with true when finished.
class PasscodeFlowScreen extends ConsumerStatefulWidget {
  const PasscodeFlowScreen({super.key, required this.mode});

  /// 'set', 'change' (check the old code, then set a new one) or 'off' (check the code, then remove it).
  final String mode;

  @override
  ConsumerState<PasscodeFlowScreen> createState() => _PasscodeFlowScreenState();
}

enum _Step { verifyOld, enterNew, confirmNew }

class _PasscodeFlowScreenState extends ConsumerState<PasscodeFlowScreen> {
  late _Step _step = widget.mode == 'set' ? _Step.enterNew : _Step.verifyOld;
  String? _first;
  int _round = 0; // changes the pad's key so it starts empty on each step
  String? _flowError; // kept here, not in the pad, because the pad is replaced between steps

  Future<String?> _onCode(String code, AppLocalizations l) async {
    final service = ref.read(lockServiceProvider);
    if (_flowError != null) setState(() => _flowError = null);
    switch (_step) {
      case _Step.verifyOld:
        if (!await service.verify(code)) return l.passcodeWrong;
        if (widget.mode == 'off') {
          await service.clear();
          await ref.putSetting(SettingKeys.lockEnabled, '0');
          await ref.putSetting(SettingKeys.lockBiometrics, '0');
          if (mounted) context.pop(true);
        } else {
          setState(() {
            _step = _Step.enterNew;
            _round++;
          });
        }
      case _Step.enterNew:
        _first = code;
        setState(() {
          _step = _Step.confirmNew;
          _round++;
        });
      case _Step.confirmNew:
        if (code != _first) {
          setState(() {
            _step = _Step.enterNew;
            _first = null;
            _round++;
            _flowError = l.passcodeMismatch;
          });
          return null;
        }
        await service.setPasscode(code);
        await ref.putSetting(SettingKeys.lockEnabled, '1');
        ref.read(unlockedProvider.notifier).unlock(); // the person who just set it is already in
        if (mounted) context.pop(true);
    }
    return null;
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context)!;
    final title = switch (_step) {
      _Step.verifyOld => l.currentPasscode,
      _Step.enterNew => l.newPasscode,
      _Step.confirmNew => l.confirmPasscode,
    };
    return Scaffold(
      appBar: AppBar(title: Text(l.passcodeTitle)),
      body: Center(
        child: SingleChildScrollView(
          child: Column(mainAxisSize: MainAxisSize.min, children: [
            Text(title, style: Theme.of(context).textTheme.titleMedium),
            const SizedBox(height: 24),
            PasscodePad(key: ValueKey('flow-pad-$_round'), errorText: _flowError, onComplete: (c) => _onCode(c, l)),
          ]),
        ),
      ),
    );
  }
}
