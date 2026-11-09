import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/db/providers.dart';
import '../../core/db/repositories.dart';
import '../../core/db/tables.dart';
import '../../l10n/app_localizations.dart';

/// Create ([existing] == null) or edit an account group. Returns the saved group, or
/// null if cancelled. Shared by Accounts Setting and the add-account form.
Future<AccountGroupInfo?> showGroupDialog(BuildContext context, WidgetRef ref, {AccountGroupInfo? existing}) async {
  final result = await showDialog<({String name, AccountKind kind})>(
    context: context,
    builder: (_) => _GroupDialog(existing: existing),
  );
  if (result == null) return null;

  final repo = ref.read(accountRepoProvider);
  if (existing == null) {
    final id = await repo.addGroup(result.name, result.kind);
    return AccountGroupInfo(id: id, name: result.name, kind: result.kind, sortOrder: 0);
  }
  await repo.updateGroup(existing.id, result.name, result.kind);
  return AccountGroupInfo(id: existing.id, name: result.name, kind: result.kind, sortOrder: existing.sortOrder);
}

/// Owns its text controller so it is disposed only after the dialog has fully closed.
class _GroupDialog extends StatefulWidget {
  const _GroupDialog({this.existing});
  final AccountGroupInfo? existing;

  @override
  State<_GroupDialog> createState() => _GroupDialogState();
}

class _GroupDialogState extends State<_GroupDialog> {
  late final _ctrl = TextEditingController(text: widget.existing?.name ?? '');
  late AccountKind _kind = widget.existing?.kind ?? AccountKind.asset;
  bool _showError = false;

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  void _save() {
    final name = _ctrl.text.trim();
    if (name.isEmpty) {
      setState(() => _showError = true);
      return;
    }
    Navigator.pop(context, (name: name, kind: _kind));
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context)!;
    return AlertDialog(
      title: Text(widget.existing == null ? l.addGroup : l.renameGroup),
      content: Column(mainAxisSize: MainAxisSize.min, children: [
        TextField(
          controller: _ctrl,
          autofocus: true,
          textCapitalization: TextCapitalization.words,
          decoration: InputDecoration(labelText: l.name, errorText: _showError ? l.nameRequired : null),
          onSubmitted: (_) => _save(),
        ),
        const SizedBox(height: 12),
        DropdownButtonFormField<AccountKind>(
          initialValue: _kind,
          decoration: InputDecoration(labelText: l.groupType),
          items: [
            DropdownMenuItem(value: AccountKind.asset, child: Text(l.kindAsset)),
            DropdownMenuItem(value: AccountKind.card, child: Text(l.kindCard)),
          ],
          onChanged: (v) => setState(() => _kind = v ?? _kind),
        ),
      ]),
      actions: [
        TextButton(onPressed: () => Navigator.pop(context), child: Text(l.cancel)),
        TextButton(onPressed: _save, child: Text(l.save)),
      ],
    );
  }
}
