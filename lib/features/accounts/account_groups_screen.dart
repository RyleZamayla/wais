import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/db/providers.dart';
import '../../core/db/repositories.dart';
import '../../core/db/tables.dart';
import '../../core/theme/app_theme.dart';
import '../../core/utils/list_utils.dart';
import '../../l10n/app_localizations.dart';

/// More > Accounts Setting: add, rename, reorder and delete account groups.
class AccountGroupsScreen extends ConsumerWidget {
  const AccountGroupsScreen({super.key});

  Future<void> _edit(BuildContext context, WidgetRef ref, AccountGroupInfo? g) async {
    final l = AppLocalizations.of(context)!;
    final ctrl = TextEditingController(text: g?.name ?? '');
    var kind = g?.kind ?? AccountKind.asset;
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setState) => AlertDialog(
          title: Text(g == null ? l.addGroup : l.renameGroup),
          content: Column(mainAxisSize: MainAxisSize.min, children: [
            TextField(controller: ctrl, autofocus: true, textCapitalization: TextCapitalization.words, decoration: InputDecoration(labelText: l.name)),
            if (g == null) ...[
              const SizedBox(height: 12),
              DropdownButtonFormField<AccountKind>(
                initialValue: kind,
                decoration: InputDecoration(labelText: l.groupType),
                items: [
                  DropdownMenuItem(value: AccountKind.asset, child: Text(l.kindAsset)),
                  DropdownMenuItem(value: AccountKind.card, child: Text(l.kindCard)),
                ],
                onChanged: (v) => setState(() => kind = v ?? kind),
              ),
            ],
          ]),
          actions: [
            TextButton(onPressed: () => Navigator.pop(ctx, false), child: Text(l.cancel)),
            TextButton(onPressed: () => Navigator.pop(ctx, true), child: Text(l.save)),
          ],
        ),
      ),
    );
    final name = ctrl.text.trim();
    ctrl.dispose();
    if (ok != true || name.isEmpty) return;
    final repo = ref.read(accountRepoProvider);
    if (g == null) {
      await repo.addGroup(name, kind);
    } else {
      await repo.renameGroup(g.id, name);
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = AppLocalizations.of(context)!;
    final groups = ref.watch(groupsProvider).value ?? const <AccountGroupInfo>[];
    final repo = ref.read(accountRepoProvider);
    return Scaffold(
      appBar: AppBar(
        title: Text(l.accountGroups),
        actions: [IconButton(tooltip: l.addGroup, icon: const Icon(Icons.add), onPressed: () => _edit(context, ref, null))],
      ),
      body: ReorderableListView(
        buildDefaultDragHandles: false,
        onReorder: (o, n) => repo.reorderGroups([for (final g in reordered(groups, o, n)) g.id]),
        children: [
          for (var i = 0; i < groups.length; i++)
            ListTile(
              key: ValueKey(groups[i].id),
              title: Text(groups[i].name),
              subtitle: Text(groups[i].kind == AccountKind.card ? l.kindCard : l.kindAsset),
              onTap: () => _edit(context, ref, groups[i]),
              trailing: Row(mainAxisSize: MainAxisSize.min, children: [
                IconButton(
                  tooltip: l.delete,
                  icon: const Icon(Icons.delete_outline),
                  onPressed: () async {
                    final messenger = ScaffoldMessenger.of(context);
                    if (!await repo.deleteGroup(groups[i].id)) {
                      messenger.showSnackBar(SnackBar(content: Text(l.groupNotEmpty), backgroundColor: AppColors.surfaceHigh));
                    }
                  },
                ),
                ReorderableDragStartListener(index: i, child: const Padding(padding: EdgeInsets.all(8), child: Icon(Icons.drag_handle))),
              ]),
            ),
        ],
      ),
    );
  }
}
