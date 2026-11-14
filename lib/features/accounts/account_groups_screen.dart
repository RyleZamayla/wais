import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/db/providers.dart';
import '../../core/db/repositories.dart';
import '../../core/db/tables.dart';
import '../../core/theme/app_theme.dart';
import '../../core/utils/list_utils.dart';
import '../../l10n/app_localizations.dart';
import 'group_dialog.dart';

/// More > Accounts Setting: add, rename, reorder and delete account groups.
class AccountGroupsScreen extends ConsumerWidget {
  const AccountGroupsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = AppLocalizations.of(context)!;
    final groups = ref.watch(groupsProvider).value ?? const <AccountGroupInfo>[];
    final repo = ref.read(accountRepoProvider);
    return Scaffold(
      appBar: AppBar(
        title: Text(l.accountGroups),
        actions: [IconButton(tooltip: l.addGroup, icon: const Icon(Icons.add), onPressed: () => showGroupDialog(context, ref))],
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
              onTap: () => showGroupDialog(context, ref, existing: groups[i]),
              trailing: Row(mainAxisSize: MainAxisSize.min, children: [
                IconButton(
                  tooltip: l.delete,
                  icon: const Icon(Icons.delete_outline),
                  onPressed: () async {
                    final messenger = ScaffoldMessenger.of(context);
                    final bg = context.mc.surfaceHigh;
                    if (!await repo.deleteGroup(groups[i].id)) {
                      messenger.showSnackBar(SnackBar(content: Text(l.groupNotEmpty), backgroundColor: bg));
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
