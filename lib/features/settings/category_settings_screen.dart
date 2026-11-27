import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/db/providers.dart';
import '../../core/db/repositories.dart';
import '../../core/db/tables.dart';
import '../../core/theme/app_theme.dart';
import '../../core/utils/category_icons.dart';
import '../../core/utils/list_utils.dart';
import '../../l10n/app_localizations.dart';

/// Income or expense category settings: CRUD, subcategories, icons, colours, reordering.
class CategorySettingsScreen extends ConsumerWidget {
  const CategorySettingsScreen({super.key, required this.type});
  final TxType type;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = AppLocalizations.of(context)!;
    final all = ref.watchCategories(type);
    final top = all.where((c) => c.parentId == null).toList();
    final repo = ref.read(categoryRepoProvider);
    return Scaffold(
      appBar: AppBar(
        title: Text(type == TxType.income ? l.incomeCategorySetting : l.expenseCategorySetting),
        actions: [
          IconButton(tooltip: l.addCategory, icon: const Icon(Icons.add), onPressed: () => showCategorySheet(context, ref, type: type)),
        ],
      ),
      body: ReorderableListView(
        buildDefaultDragHandles: false,
        padding: const EdgeInsets.only(bottom: 24),
        onReorder: (o, n) => repo.reorder([for (final c in reordered(top, o, n)) c.id]),
        children: [
          for (var i = 0; i < top.length; i++)
            Column(key: ValueKey('c${top[i].id}'), children: [
              ListTile(
                leading: _CatAvatar(top[i]),
                title: Text(top[i].name),
                onTap: () => showCategorySheet(context, ref, type: type, existing: top[i]),
                trailing: Row(mainAxisSize: MainAxisSize.min, children: [
                  IconButton(
                    tooltip: l.addSubcategory,
                    icon: const Icon(Icons.subdirectory_arrow_right),
                    onPressed: () => showCategorySheet(context, ref, type: type, parent: top[i]),
                  ),
                  ReorderableDragStartListener(index: i, child: const Padding(padding: EdgeInsets.all(8), child: Icon(Icons.drag_handle))),
                ]),
              ),
              _Subs(parent: top[i], subs: all.where((c) => c.parentId == top[i].id).toList(), type: type),
            ]),
        ],
      ),
    );
  }
}

class _Subs extends ConsumerWidget {
  const _Subs({required this.parent, required this.subs, required this.type});
  final CategoryInfo parent;
  final List<CategoryInfo> subs;
  final TxType type;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    if (subs.isEmpty) return const SizedBox.shrink();
    final repo = ref.read(categoryRepoProvider);
    return ReorderableListView(
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      buildDefaultDragHandles: false,
      onReorder: (o, n) => repo.reorder([for (final c in reordered(subs, o, n)) c.id]),
      children: [
        for (var i = 0; i < subs.length; i++)
          ListTile(
            key: ValueKey('s${subs[i].id}'),
            dense: true,
            contentPadding: const EdgeInsets.only(left: 56, right: 16),
            leading: _CatAvatar(subs[i], radius: 14),
            title: Text(subs[i].name),
            onTap: () => showCategorySheet(context, ref, type: type, existing: subs[i]),
            trailing: ReorderableDragStartListener(index: i, child: const Padding(padding: EdgeInsets.all(8), child: Icon(Icons.drag_handle))),
          ),
      ],
    );
  }
}

class _CatAvatar extends StatelessWidget {
  const _CatAvatar(this.c, {this.radius = 18});
  final CategoryInfo c;
  final double radius;

  @override
  Widget build(BuildContext context) => CircleAvatar(
        radius: radius,
        backgroundColor: Color(c.colorValue).withValues(alpha: 0.2),
        child: Icon(categoryIcon(c.iconIndex), size: radius, color: Color(c.colorValue)),
      );
}

/// Bottom sheet to add ([existing] == null) or edit a category. [parent] makes it a subcategory.
/// Returns the id of a category that was added, or null (cancelled, edited or deleted).
Future<int?> showCategorySheet(BuildContext context, WidgetRef ref,
    {required TxType type, CategoryInfo? existing, CategoryInfo? parent}) {
  return showModalBottomSheet<int>(
    context: context,
    isScrollControlled: true,
    showDragHandle: true,
    builder: (_) => _CategorySheet(type: type, existing: existing, parent: parent),
  );
}

class _CategorySheet extends ConsumerStatefulWidget {
  const _CategorySheet({required this.type, this.existing, this.parent});
  final TxType type;
  final CategoryInfo? existing, parent;

  @override
  ConsumerState<_CategorySheet> createState() => _CategorySheetState();
}

class _CategorySheetState extends ConsumerState<_CategorySheet> {
  late final _name = TextEditingController(text: widget.existing?.name ?? '');
  late int _icon = widget.existing?.iconIndex ?? widget.parent?.iconIndex ?? 21;
  late int _color = widget.existing?.colorValue ?? widget.parent?.colorValue ?? AppColors.chart.first.toARGB32();
  bool _showError = false;

  @override
  void dispose() {
    _name.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    final name = _name.text.trim();
    if (name.isEmpty) {
      setState(() => _showError = true);
      return;
    }
    final repo = ref.read(categoryRepoProvider);
    final draft = CategoryDraft(name: name, type: widget.type, parentId: widget.parent?.id ?? widget.existing?.parentId, iconIndex: _icon, colorValue: _color);
    int? addedId;
    if (widget.existing == null) {
      addedId = await repo.add(draft);
    } else {
      await repo.update(widget.existing!.id, draft);
    }
    if (mounted) Navigator.pop(context, addedId);
  }

  Future<void> _delete() async {
    final l = AppLocalizations.of(context)!;
    final e = widget.existing!;
    final repo = ref.read(categoryRepoProvider);
    final count = await repo.countUsage(e.id);
    final hasSubs = (ref.read(allCategoriesProvider).value ?? []).any((c) => c.parentId == e.id);
    if (!mounted) return;
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(l.deleteCategoryTitle),
        content: Text('${l.deleteCategoryBody(e.name, count)}${hasSubs ? '\n${l.categoryHasSubs}' : ''}'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: Text(l.cancel)),
          TextButton(onPressed: () => Navigator.pop(ctx, true), child: Text(l.delete, style: TextStyle(color: context.mc.expense))),
        ],
      ),
    );
    if (ok == true) {
      await repo.delete(e.id);
      if (mounted) Navigator.pop(context);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context)!;
    final title = widget.existing != null ? l.editCategory : (widget.parent != null ? l.addSubcategory : l.addCategory);
    return Padding(
      padding: EdgeInsets.fromLTRB(16, 0, 16, MediaQuery.of(context).viewInsets.bottom + 16),
      child: SingleChildScrollView(
        child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text(title, style: Theme.of(context).textTheme.titleMedium),
          const SizedBox(height: 12),
          TextField(
            controller: _name,
            autofocus: widget.existing == null,
            textCapitalization: TextCapitalization.words,
            decoration: InputDecoration(labelText: l.name, errorText: _showError ? l.nameRequired : null),
          ),
          const SizedBox(height: 16),
          Text(l.color, style: TextStyle(color: context.mc.muted)),
          const SizedBox(height: 8),
          Wrap(spacing: 10, runSpacing: 10, children: [
            for (final c in AppColors.chart)
              GestureDetector(
                onTap: () => setState(() => _color = c.toARGB32()),
                child: CircleAvatar(
                  radius: 16,
                  backgroundColor: c,
                  child: _color == c.toARGB32() ? const Icon(Icons.check, size: 18, color: Colors.black87) : null,
                ),
              ),
          ]),
          const SizedBox(height: 16),
          Text(l.icon, style: TextStyle(color: context.mc.muted)),
          const SizedBox(height: 8),
          Wrap(spacing: 8, runSpacing: 8, children: [
            for (var i = 0; i < kCategoryIcons.length; i++)
              GestureDetector(
                onTap: () => setState(() => _icon = i),
                child: Container(
                  width: 44,
                  height: 44,
                  decoration: BoxDecoration(
                    color: _icon == i ? Color(_color).withValues(alpha: 0.25) : context.mc.surfaceHigh,
                    borderRadius: BorderRadius.circular(12),
                    border: _icon == i ? Border.all(color: Color(_color)) : null,
                  ),
                  child: Icon(kCategoryIcons[i], color: _icon == i ? Color(_color) : context.mc.muted),
                ),
              ),
          ]),
          const SizedBox(height: 20),
          Row(children: [
            if (widget.existing != null)
              TextButton.icon(
                onPressed: _delete,
                icon: Icon(Icons.delete_outline, color: context.mc.expense),
                label: Text(l.delete, style: TextStyle(color: context.mc.expense)),
              ),
            const Spacer(),
            FilledButton(onPressed: _save, child: Text(l.save)),
          ]),
        ]),
      ),
    );
  }
}
