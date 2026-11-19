import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../utils/money.dart';

/// Keyboard for amount fields: numbers plus the operators needed for formulas like "12.5*3+4".
const moneyKeyboard = TextInputType.numberWithOptions(
  decimal: true,
  signed: true,
);

/// Turns a formula in [c] (e.g. "120+30/2") into its result ("135.00"). Leaves plain numbers and
/// invalid formulas untouched so validation can explain them.
void resolveAmountFormula(TextEditingController c) {
  if (!looksLikeFormula(c.text)) return;
  final m = parseMinor(c.text);
  if (m == null) return;
  final text = _formatMinor(m);
  c.value = TextEditingValue(
    text: text,
    selection: TextSelection.collapsed(offset: text.length),
  );
}

String _formatMinor(int minor) {
  final abs = minor.abs();
  final whole = (abs ~/ 100).toString();
  final g = StringBuffer();
  for (var i = 0; i < whole.length; i++) {
    if (i > 0 && (whole.length - i) % 3 == 0) g.write(',');
    g.write(whole[i]);
  }
  return '${minor < 0 ? '-' : ''}$g.${(abs % 100).toString().padLeft(2, '0')}';
}

/// Keeps a money field tidy while the user types: digits with thousands separators, at most one
/// decimal point and two decimals, and (optionally) a leading minus. The cursor stays where the
/// user is typing. [parseMinor] already ignores the commas. Formulas (+ - * / x ÷ brackets) are let
/// through untouched, and typing "=" turns the formula into its result.
class MoneyInputFormatter extends TextInputFormatter {
  const MoneyInputFormatter({this.allowNegative = false});
  final bool allowNegative;

  @override
  TextEditingValue formatEditUpdate(TextEditingValue oldValue, TextEditingValue newValue) {
    final raw = newValue.text;
    final bare = raw.replaceAll('=', '');
    if (raw.contains('=') && bare.trim().isNotEmpty || looksLikeFormula(bare)) {
      if (raw.contains('=')) {
        final m = parseMinor(bare);
        if (m != null && (m >= 0 || allowNegative)) {
          final t = _formatMinor(m);
          return TextEditingValue(
            text: t,
            selection: TextSelection.collapsed(offset: t.length),
          );
        }
        return oldValue;
      }
      // Still typing a formula: keep only formula characters.
      final f = bare.replaceAll(RegExp(r'[^0-9.+\-*/()x×÷,]'), '');
      return TextEditingValue(
        text: f,
        selection: TextSelection.collapsed(offset: f.length),
      );
    }
    final caret = newValue.selection.isValid
        ? newValue.selection.extentOffset.clamp(0, raw.length)
        : raw.length;

    // Keep only digits, one '.', and a leading '-'; remember how many kept characters sit before the caret.
    final kept = StringBuffer();
    var keptBeforeCaret = 0;
    var seenDot = false;
    var negative = false;
    for (var i = 0; i < raw.length; i++) {
      final ch = raw[i];
      var keep = false;
      if (ch == '-' && allowNegative && kept.isEmpty && !negative) {
        negative = true;
        keep = true;
      } else if (ch == '.' && !seenDot) {
        seenDot = true;
        keep = true;
      } else if (RegExp(r'[0-9]').hasMatch(ch)) {
        keep = true;
      }
      if (keep) {
        kept.write(ch);
        if (i < caret) keptBeforeCaret++;
      }
    }

    var text = kept.toString();
    final sign = text.startsWith('-') ? '-' : '';
    if (sign.isNotEmpty) text = text.substring(1);
    final dot = text.indexOf('.');
    var whole = dot < 0 ? text : text.substring(0, dot);
    var frac = dot < 0 ? null : text.substring(dot + 1);
    if (frac != null && frac.length > 2) frac = frac.substring(0, 2);
    if (whole.length > 1) whole = whole.replaceFirst(RegExp(r'^0+(?=\d)'), '');

    final grouped = StringBuffer();
    for (var i = 0; i < whole.length; i++) {
      if (i > 0 && (whole.length - i) % 3 == 0) grouped.write(',');
      grouped.write(whole[i]);
    }
    final out = '$sign$grouped${frac == null ? '' : '.$frac'}';

    // Put the caret after the same number of typed characters (commas do not count).
    var count = 0, offset = 0;
    while (offset < out.length && count < keptBeforeCaret) {
      if (out[offset] != ',') count++;
      offset++;
    }
    return TextEditingValue(text: out, selection: TextSelection.collapsed(offset: offset.clamp(0, out.length)));
  }
}
