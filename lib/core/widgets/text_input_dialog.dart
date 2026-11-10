import 'package:flutter/material.dart';

import '../../l10n/app_localizations.dart';

/// Asks for a line of text. Returns it trimmed, or null if cancelled or left empty.
Future<String?> showTextInputDialog(BuildContext context, {required String title, required String label, String initial = ''}) =>
    showDialog<String>(context: context, builder: (_) => _TextInputDialog(title: title, label: label, initial: initial));

/// Owns its controller so it is disposed only after the dialog has fully closed.
class _TextInputDialog extends StatefulWidget {
  const _TextInputDialog({required this.title, required this.label, required this.initial});
  final String title, label, initial;

  @override
  State<_TextInputDialog> createState() => _TextInputDialogState();
}

class _TextInputDialogState extends State<_TextInputDialog> {
  late final _ctrl = TextEditingController(text: widget.initial);
  bool _error = false;

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  void _save() {
    final v = _ctrl.text.trim();
    if (v.isEmpty) {
      setState(() => _error = true);
    } else {
      Navigator.pop(context, v);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context)!;
    return AlertDialog(
      title: Text(widget.title),
      content: TextField(
        controller: _ctrl,
        autofocus: true,
        textCapitalization: TextCapitalization.sentences,
        decoration: InputDecoration(labelText: widget.label, errorText: _error ? l.nameRequired : null),
        onSubmitted: (_) => _save(),
      ),
      actions: [
        TextButton(onPressed: () => Navigator.pop(context), child: Text(l.cancel)),
        TextButton(onPressed: _save, child: Text(l.save)),
      ],
    );
  }
}
