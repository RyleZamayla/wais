import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/db/providers.dart';
import '../../core/db/repositories.dart';
import '../../core/theme/app_theme.dart';
import '../../core/widgets/text_input_dialog.dart';
import '../../l10n/app_localizations.dart';
import '../transactions/transaction_widgets.dart';

/// More > Tag Settings: add, rename and delete tags.
class TagSettingsScreen extends ConsumerWidget {
  const TagSettingsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = AppLocalizations.of(context)!;
    final tags = ref.watch(tagsProvider).value ?? const <TagInfo>[];
    final repo = ref.read(tagRepoProvider);

    Future<void> delete(TagInfo t) async {
      final count = await repo.countUsage(t.id);
      if (!context.mounted) return;
      final ok = await showDialog<bool>(
        context: context,
        builder: (ctx) => AlertDialog(
          title: Text(l.deleteTagTitle),
          content: Text(l.deleteTagBody(t.name, count)),
          actions: [
            TextButton(onPressed: () => Navigator.pop(ctx, false), child: Text(l.cancel)),
            TextButton(onPressed: () => Navigator.pop(ctx, true), child: Text(l.delete, style: const TextStyle(color: AppColors.expenseRed))),
          ],
        ),
      );
      if (ok == true) await repo.delete(t.id);
    }

    return Scaffold(
      appBar: AppBar(
        title: Text(l.tagSettings),
        actions: [
          IconButton(
            tooltip: l.addTagTitle,
            icon: const Icon(Icons.add),
            onPressed: () async {
              final name = await showTextInputDialog(context, title: l.addTagTitle, label: l.name);
              if (name != null) await repo.add(name);
            },
          ),
        ],
      ),
      body: tags.isEmpty
          ? EmptyNote(l.tagsEmpty)
          : ListView(children: [
              for (final t in tags)
                ListTile(
                  leading: const Icon(Icons.sell_outlined),
                  title: Text(t.name),
                  onTap: () async {
                    final name = await showTextInputDialog(context, title: l.renameTag, label: l.name, initial: t.name);
                    if (name != null) await repo.rename(t.id, name);
                  },
                  trailing: IconButton(tooltip: l.delete, icon: const Icon(Icons.delete_outline), onPressed: () => delete(t)),
                ),
            ]),
    );
  }
}
