import 'package:flutter/material.dart';

/// Wrap the whole app with this (MaterialApp.builder): tapping anywhere that isn't a
/// control dismisses the on-screen keyboard. Needed because iOS number pads have no
/// Return/Done key. Controls (buttons, tiles, fields) still receive their own taps.
class TapToDismissKeyboard extends StatelessWidget {
  const TapToDismissKeyboard({super.key, required this.child});
  final Widget child;

  @override
  Widget build(BuildContext context) => GestureDetector(
        behavior: HitTestBehavior.translucent,
        onTap: () => FocusManager.instance.primaryFocus?.unfocus(),
        child: child,
      );
}
