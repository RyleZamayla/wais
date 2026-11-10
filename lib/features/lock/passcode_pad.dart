import 'package:flutter/material.dart';

import '../../core/security/lock_service.dart';
import '../../core/theme/app_theme.dart';
import '../../l10n/app_localizations.dart';

/// Dots and a 0-9 keypad. Calls [onComplete] with the digits once [kPasscodeLength] are entered;
/// it returns an error message to show (the entry is cleared), or null if all is well.
class PasscodePad extends StatefulWidget {
  const PasscodePad({super.key, required this.onComplete, this.biometricButton, this.disabledMessage, this.errorText});

  final Future<String?> Function(String code) onComplete;

  /// Shown at the bottom left when set (Face ID / Touch ID).
  final VoidCallback? biometricButton;

  /// When set, input is blocked and this message is shown (e.g. a cooldown after wrong attempts).
  final String? disabledMessage;

  /// An error from the caller, shown under the dots.
  final String? errorText;

  @override
  State<PasscodePad> createState() => _PasscodePadState();
}

class _PasscodePadState extends State<PasscodePad> {
  String _digits = '';
  String? _error;
  bool _busy = false;

  Future<void> _press(String d) async {
    if (_busy || widget.disabledMessage != null || _digits.length >= kPasscodeLength) return;
    setState(() {
      _digits += d;
      _error = null;
    });
    if (_digits.length == kPasscodeLength) {
      _busy = true;
      final code = _digits;
      final err = await widget.onComplete(code);
      _busy = false;
      if (mounted) {
        setState(() {
          _digits = '';
          _error = err;
        });
      }
    }
  }

  void _back() {
    if (_busy || _digits.isEmpty) return;
    setState(() => _digits = _digits.substring(0, _digits.length - 1));
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context)!;
    final scheme = Theme.of(context).colorScheme;
    final message = widget.disabledMessage ?? widget.errorText ?? _error;

    Widget key(String label, {Key? k}) => SizedBox(
          width: 72,
          height: 72,
          child: TextButton(
            key: k,
            style: TextButton.styleFrom(shape: const CircleBorder(), backgroundColor: scheme.surfaceContainerHigh),
            onPressed: () => _press(label),
            child: Text(label, style: const TextStyle(fontSize: 26, fontWeight: FontWeight.w500)),
          ),
        );
    // No tooltips here: the lock screen sits above the app's Navigator, so there is no Overlay for
    // a tooltip to appear in. A semantics label keeps the buttons readable for screen readers.
    Widget icon(IconData i, String label, VoidCallback? onTap, {Key? k}) => SizedBox(
          width: 72,
          height: 72,
          child: onTap == null ? null : Semantics(label: label, button: true, excludeSemantics: true, child: IconButton(key: k, iconSize: 28, icon: Icon(i), onPressed: onTap)),
        );

    return Column(mainAxisSize: MainAxisSize.min, children: [
      Row(mainAxisAlignment: MainAxisAlignment.center, children: [
        for (var i = 0; i < kPasscodeLength; i++)
          Container(
            key: ValueKey('dot-$i-${i < _digits.length ? 'on' : 'off'}'),
            margin: const EdgeInsets.symmetric(horizontal: 10),
            width: 16,
            height: 16,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: i < _digits.length ? scheme.primary : Colors.transparent,
              border: Border.all(color: i < _digits.length ? scheme.primary : AppColors.muted, width: 1.5),
            ),
          ),
      ]),
      SizedBox(
        height: 44,
        child: Center(child: Text(message ?? '', textAlign: TextAlign.center, style: const TextStyle(color: AppColors.expenseRed, fontSize: 13))),
      ),
      for (final row in const [['1', '2', '3'], ['4', '5', '6'], ['7', '8', '9']])
        Padding(
          padding: const EdgeInsets.symmetric(vertical: 6),
          child: Row(mainAxisSize: MainAxisSize.min, children: [for (final n in row) Padding(padding: const EdgeInsets.symmetric(horizontal: 10), child: key(n, k: ValueKey('pad-$n')))]),
        ),
      Padding(
        padding: const EdgeInsets.symmetric(vertical: 6),
        child: Row(mainAxisSize: MainAxisSize.min, children: [
          Padding(padding: const EdgeInsets.symmetric(horizontal: 10), child: icon(Icons.fingerprint, l.useBiometricButton, widget.biometricButton, k: const ValueKey('pad-biometric'))),
          Padding(padding: const EdgeInsets.symmetric(horizontal: 10), child: key('0', k: const ValueKey('pad-0'))),
          Padding(padding: const EdgeInsets.symmetric(horizontal: 10), child: icon(Icons.backspace_outlined, l.passcodeBackspace, _digits.isEmpty ? null : _back, k: const ValueKey('pad-back'))),
        ]),
      ),
    ]);
  }
}
