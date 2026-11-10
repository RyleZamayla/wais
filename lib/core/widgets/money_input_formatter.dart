import 'package:flutter/services.dart';

/// Keeps a money field tidy while the user types: digits with thousands separators, at most one
/// decimal point and two decimals, and (optionally) a leading minus. The cursor stays where the
/// user is typing. [parseMinor] already ignores the commas.
class MoneyInputFormatter extends TextInputFormatter {
  const MoneyInputFormatter({this.allowNegative = false});
  final bool allowNegative;

  @override
  TextEditingValue formatEditUpdate(TextEditingValue oldValue, TextEditingValue newValue) {
    final raw = newValue.text;
    final caret = newValue.selection.isValid ? newValue.selection.extentOffset.clamp(0, raw.length) : raw.length;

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
