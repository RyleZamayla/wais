import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../l10n/app_localizations.dart';
import 'money_input_formatter.dart';

/// Use on a money field that is driven by [MoneyKeypad]: the system keyboard never opens (on
/// Android or iOS), but the field still takes focus, shows a caret and accepts paste. Whatever is
/// pasted still goes through the field's [MoneyInputFormatter].
const moneyKeypadInputType = TextInputType.none;

/// An in-app calculator keypad for amount and fee fields: digits, ".", + - × ÷, "=" and delete.
/// Nothing else can be typed, and it looks and behaves the same on Android and iOS.
///
/// Dock it at the bottom of the screen (e.g. Scaffold.bottomNavigationBar) while a money field has
/// focus. Every key goes through [formatter], the same one the field uses, so the rules are shared.
class MoneyKeypad extends StatelessWidget {
  const MoneyKeypad({
    super.key,
    required this.controller,
    this.formatter = const MoneyInputFormatter(),
    this.onDone,
  });

  final TextEditingController controller;
  final MoneyInputFormatter formatter;

  /// Called after the Done key has worked out any formula in the field.
  final VoidCallback? onDone;

  void _insert(String s) {
    final v = controller.value;
    final sel = v.selection.isValid
        ? v.selection
        : TextSelection.collapsed(offset: v.text.length);
    var start = sel.start.clamp(0, v.text.length);
    final end = sel.end.clamp(0, v.text.length);
    if ('+×÷-'.contains(s)) {
      final before = v.text.substring(0, start).trimRight();
      // An operator needs a number before it, and a second operator replaces the first.
      if (before.isEmpty && s != '-') return;
      if (before.isNotEmpty && '+×÷-'.contains(before[before.length - 1])) {
        if (before.length == 1 && s != '-') return;
        start = before.length - 1;
      }
    }
    final text = v.text.replaceRange(start, end, s);
    _apply(
      v,
      TextEditingValue(
        text: text,
        selection: TextSelection.collapsed(offset: start + s.length),
      ),
    );
  }

  void _backspace() {
    final v = controller.value;
    final sel = v.selection.isValid
        ? v.selection
        : TextSelection.collapsed(offset: v.text.length);
    var start = sel.start.clamp(0, v.text.length);
    final end = sel.end.clamp(0, v.text.length);
    if (start == end) {
      if (start == 0) return;
      start--;
      // A thousands comma is put back by the formatter, so remove the digit before it as well.
      if (v.text[start] == ',' && start > 0) start--;
    }
    _apply(
      v,
      TextEditingValue(
        text: v.text.replaceRange(start, end, ''),
        selection: TextSelection.collapsed(offset: start),
      ),
    );
  }

  void _apply(TextEditingValue old, TextEditingValue next) {
    HapticFeedback.selectionClick();
    controller.value = formatter.formatEditUpdate(old, next);
  }

  void _done() {
    resolveAmountFormula(controller);
    onDone?.call();
  }

  @override
  Widget build(BuildContext context) {
    // Slightly shorter keys on a short screen (an iPhone SE), so more of the form stays visible above.
    final keyHeight = MediaQuery.sizeOf(context).height < 700 ? 42.0 : 48.0;
    final cs = Theme.of(context).colorScheme;

    Widget key(
      String label, {
      VoidCallback? onTap,
      bool op = false,
      String? semantics,
      Widget? child,
    }) {
      return Expanded(
        child: Padding(
          padding: const EdgeInsets.all(3),
          child: Material(
            color: op ? cs.secondaryContainer : cs.surfaceContainerHighest,
            borderRadius: BorderRadius.circular(12),
            child: InkWell(
              canRequestFocus:
                  false, // tapping a key must never take focus away from the field
              borderRadius: BorderRadius.circular(12),
              onTap: onTap ?? () => _insert(label),
              child: Semantics(
                button: true,
                label: semantics ?? label,
                excludeSemantics: true,
                child: SizedBox(
                  height: keyHeight,
                  child: Center(
                    child:
                        child ??
                        Text(
                          label,
                          style: TextStyle(
                            fontSize: 22,
                            fontWeight: FontWeight.w600,
                            color: op ? cs.onSecondaryContainer : cs.onSurface,
                          ),
                        ),
                  ),
                ),
              ),
            ),
          ),
        ),
      );
    }

    Widget row(List<Widget> keys) => Row(children: keys);

    return Material(
      color: cs.surfaceContainer,
      elevation: 8,
      child: SafeArea(
        top: false,
        // Taps in the gaps between keys must not reach the app-wide "tap to dismiss keyboard".
        child: GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTap: () {},
          child: Padding(
            padding: const EdgeInsets.fromLTRB(8, 8, 8, 8),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                row([
                  key('7'),
                  key('8'),
                  key('9'),
                  key('÷', op: true, semantics: 'divide'),
                ]),
                row([
                  key('4'),
                  key('5'),
                  key('6'),
                  key('×', op: true, semantics: 'multiply'),
                ]),
                row([
                  key('1'),
                  key('2'),
                  key('3'),
                  key('-', op: true, semantics: 'minus'),
                ]),
                row([
                  key('.', semantics: 'decimal point'),
                  key('0'),
                  key(
                    '',
                    onTap: _backspace,
                    semantics: 'delete',
                    child: Icon(Icons.backspace_outlined, color: cs.onSurface),
                  ),
                  key('+', op: true, semantics: 'plus'),
                ]),
                row([
                  key(
                    '=',
                    op: true,
                    onTap: () => _insert('='),
                    semantics: 'equals',
                  ),
                  Expanded(
                    flex: 3,
                    child: Padding(
                      padding: const EdgeInsets.all(3),
                      child: SizedBox(
                        height: keyHeight,
                        child: FilledButton(
                          onPressed: _done,
                          style: FilledButton.styleFrom(
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(12),
                            ),
                          ),
                          child: Text(AppLocalizations.of(context)?.done ?? 'Done'),
                        ),
                      ),
                    ),
                  ),
                ]),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
