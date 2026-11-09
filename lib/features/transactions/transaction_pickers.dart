import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/db/providers.dart';
import '../../core/db/repositories.dart';
import '../../core/db/tables.dart';
import '../../core/theme/app_theme.dart';
import '../../core/utils/category_icons.dart';
import '../../core/utils/recurrence.dart';
import '../../l10n/app_localizations.dart';

String frequencyLabel(AppLocalizations l, Frequency f) => switch (f) {
      Frequency.daily => l.frequencyDaily,
      Frequency.weekly => l.frequencyWeekly,
      Frequency.monthly => l.frequencyMonthly,
      Frequency.yearly => l.frequencyYearly,
    };

/// Lets the user pick one account. Hidden accounts are offered only if already selected.
Future<AccountInfo?> showAccountSheet(BuildContext context, WidgetRef ref, {int? selectedId, int? excludeId}) {
  final l = AppLocalizations.of(context)!;
  final fmt = ref.read(moneyFormatterProvider);
  final groups = ref.read(groupsProvider).value ?? const <AccountGroupInfo>[];
  final accounts = (ref.read(accountsProvider).value ?? const <AccountInfo>[])
      .where((a) => a.id != excludeId && (!a.hidden || a.id == selectedId))
      .toList();
  return showModalBottomSheet<AccountInfo>(
    context: context,
    isScrollControlled: true,
    showDragHandle: true,
    builder: (ctx) => SafeArea(
      child: ConstrainedBox(
        constraints: BoxConstraints(maxHeight: MediaQuery.of(ctx).size.height * 0.7),
        child: ListView(shrinkWrap: true, children: [
          Padding(padding: const EdgeInsets.fromLTRB(16, 0, 16, 8), child: Text(l.selectAccount, style: Theme.of(ctx).textTheme.titleMedium)),
          for (final g in groups)
            if (accounts.any((a) => a.groupId == g.id)) ...[
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 12, 16, 4),
                child: Text(g.name, style: const TextStyle(color: AppColors.muted, fontSize: 12)),
              ),
              for (final a in accounts.where((a) => a.groupId == g.id))
                ListTile(
                  title: Text(a.name),
                  trailing: Text(fmt.withSymbol(a.balance), style: const TextStyle(color: AppColors.muted)),
                  selected: a.id == selectedId,
                  onTap: () => Navigator.pop(ctx, a),
                ),
            ],
        ]),
      ),
    ),
  );
}

/// Result of the category sheet: [id] is null when "No category" was chosen.
typedef CategoryChoice = ({int? id});

Future<CategoryChoice?> showCategorySheetPicker(BuildContext context, WidgetRef ref, {required TxType type, int? selectedId}) {
  final l = AppLocalizations.of(context)!;
  final all = ref.read(categoriesOfTypeProvider(type));
  final top = all.where((c) => c.parentId == null).toList();
  return showModalBottomSheet<CategoryChoice>(
    context: context,
    isScrollControlled: true,
    showDragHandle: true,
    builder: (ctx) => SafeArea(
      child: ConstrainedBox(
        constraints: BoxConstraints(maxHeight: MediaQuery.of(ctx).size.height * 0.7),
        child: ListView(shrinkWrap: true, children: [
          Padding(padding: const EdgeInsets.fromLTRB(16, 0, 16, 8), child: Text(l.selectCategory, style: Theme.of(ctx).textTheme.titleMedium)),
          ListTile(
            leading: const Icon(Icons.block, color: AppColors.muted),
            title: Text(l.noCategory),
            selected: selectedId == null,
            onTap: () => Navigator.pop(ctx, (id: null)),
          ),
          for (final c in top) ...[
            ListTile(
              leading: _icon(c),
              title: Text(c.name),
              selected: c.id == selectedId,
              onTap: () => Navigator.pop(ctx, (id: c.id)),
            ),
            for (final s in all.where((x) => x.parentId == c.id))
              ListTile(
                contentPadding: const EdgeInsets.only(left: 64, right: 16),
                dense: true,
                title: Text(s.name),
                selected: s.id == selectedId,
                onTap: () => Navigator.pop(ctx, (id: s.id)),
              ),
          ],
        ]),
      ),
    ),
  );
}

Widget _icon(CategoryInfo c) => CircleAvatar(
      radius: 16,
      backgroundColor: Color(c.colorValue).withValues(alpha: 0.2),
      child: Icon(categoryIcon(c.iconIndex), size: 16, color: Color(c.colorValue)),
    );

/// Toggle existing tags or create new ones inline. Returns the chosen tag ids on "Done".
Future<Set<int>?> showTagSheet(BuildContext context, {required Set<int> selected}) => showModalBottomSheet<Set<int>>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      builder: (_) => _TagSheet(initial: selected),
    );

class _TagSheet extends ConsumerStatefulWidget {
  const _TagSheet({required this.initial});
  final Set<int> initial;

  @override
  ConsumerState<_TagSheet> createState() => _TagSheetState();
}

class _TagSheetState extends ConsumerState<_TagSheet> {
  late final Set<int> _selected = {...widget.initial};
  final _name = TextEditingController();

  @override
  void dispose() {
    _name.dispose();
    super.dispose();
  }

  Future<void> _create() async {
    final text = _name.text.trim();
    if (text.isEmpty) return;
    final id = await ref.read(tagRepoProvider).add(text);
    _name.clear();
    if (mounted) setState(() => _selected.add(id));
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context)!;
    final tags = ref.watch(tagsProvider).value ?? const <TagInfo>[];
    return Padding(
      padding: EdgeInsets.fromLTRB(16, 0, 16, MediaQuery.of(context).viewInsets.bottom + 16),
      child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.start, children: [
        Text(l.tagsTitle, style: Theme.of(context).textTheme.titleMedium),
        const SizedBox(height: 12),
        Wrap(spacing: 8, runSpacing: 4, children: [
          for (final t in tags)
            FilterChip(
              label: Text(t.name),
              selected: _selected.contains(t.id),
              onSelected: (on) => setState(() => on ? _selected.add(t.id) : _selected.remove(t.id)),
            ),
        ]),
        const SizedBox(height: 12),
        Row(children: [
          Expanded(
            child: TextField(
              controller: _name,
              textCapitalization: TextCapitalization.sentences,
              decoration: InputDecoration(labelText: l.newTagName),
              onSubmitted: (_) => _create(),
            ),
          ),
          IconButton(tooltip: l.add, icon: const Icon(Icons.add_circle_outline), onPressed: _create),
        ]),
        const SizedBox(height: 12),
        Align(alignment: Alignment.centerRight, child: FilledButton(onPressed: () => Navigator.pop(context, _selected), child: Text(l.done))),
      ]),
    );
  }
}

/// Repeat or installment. Returns null if dismissed; [RecurrenceChoice.none] clears the setting.
class RecurrenceChoice {
  const RecurrenceChoice(this.draft);
  static const none = RecurrenceChoice(null);
  final RecurrenceDraft? draft;
}

Future<RecurrenceChoice?> showRecurrenceSheet(BuildContext context, {RecurrenceDraft? current}) =>
    showModalBottomSheet<RecurrenceChoice>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      builder: (_) => _RecurrenceSheet(current: current),
    );

enum _Mode { none, repeat, installment }

class _RecurrenceSheet extends StatefulWidget {
  const _RecurrenceSheet({this.current});
  final RecurrenceDraft? current;

  @override
  State<_RecurrenceSheet> createState() => _RecurrenceSheetState();
}

class _RecurrenceSheetState extends State<_RecurrenceSheet> {
  late _Mode _mode = widget.current == null ? _Mode.none : (widget.current!.isInstallment ? _Mode.installment : _Mode.repeat);
  late Frequency _freq = widget.current?.frequency ?? Frequency.monthly;
  late final _count = TextEditingController(text: '${widget.current?.installments ?? 3}');
  String? _error;

  @override
  void dispose() {
    _count.dispose();
    super.dispose();
  }

  void _done() {
    final l = AppLocalizations.of(context)!;
    switch (_mode) {
      case _Mode.none:
        Navigator.pop(context, RecurrenceChoice.none);
      case _Mode.repeat:
        Navigator.pop(context, RecurrenceChoice(RecurrenceDraft(frequency: _freq)));
      case _Mode.installment:
        final n = int.tryParse(_count.text.trim());
        if (n == null || n < 2 || n > 600) {
          setState(() => _error = l.invalidAmount);
          return;
        }
        Navigator.pop(context, RecurrenceChoice(RecurrenceDraft(frequency: _freq, installments: n)));
    }
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context)!;
    return Padding(
      padding: EdgeInsets.fromLTRB(16, 0, 16, MediaQuery.of(context).viewInsets.bottom + 16),
      child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.start, children: [
        Text(l.repeatInstall, style: Theme.of(context).textTheme.titleMedium),
        const SizedBox(height: 12),
        SegmentedButton<_Mode>(
          showSelectedIcon: false,
          segments: [
            ButtonSegment(value: _Mode.none, label: Text(l.repeatNone, overflow: TextOverflow.ellipsis)),
            ButtonSegment(value: _Mode.repeat, label: Text(l.repeatOption)),
            ButtonSegment(value: _Mode.installment, label: Text(l.installmentOption)),
          ],
          selected: {_mode},
          onSelectionChanged: (s) => setState(() => _mode = s.first),
        ),
        if (_mode != _Mode.none) ...[
          const SizedBox(height: 16),
          DropdownButtonFormField<Frequency>(
            initialValue: _freq,
            decoration: InputDecoration(labelText: l.frequency),
            items: [for (final f in Frequency.values) DropdownMenuItem(value: f, child: Text(frequencyLabel(l, f)))],
            onChanged: (v) => setState(() => _freq = v ?? _freq),
          ),
        ],
        if (_mode == _Mode.installment) ...[
          const SizedBox(height: 12),
          TextField(
            controller: _count,
            keyboardType: TextInputType.number,
            decoration: InputDecoration(labelText: l.installmentsCount, errorText: _error),
          ),
        ],
        const SizedBox(height: 16),
        Align(alignment: Alignment.centerRight, child: FilledButton(onPressed: _done, child: Text(l.done))),
      ]),
    );
  }
}

/// Take or choose a photo; returns the stored relative path or null.
Future<String?> pickPhoto(BuildContext context, WidgetRef ref) async {
  final l = AppLocalizations.of(context)!;
  final camera = await showModalBottomSheet<bool>(
    context: context,
    showDragHandle: true,
    builder: (ctx) => SafeArea(
      child: Column(mainAxisSize: MainAxisSize.min, children: [
        ListTile(leading: const Icon(Icons.photo_camera_outlined), title: Text(l.takePhoto), onTap: () => Navigator.pop(ctx, true)),
        ListTile(leading: const Icon(Icons.photo_library_outlined), title: Text(l.chooseFromLibrary), onTap: () => Navigator.pop(ctx, false)),
      ]),
    ),
  );
  if (camera == null) return null;
  return ref.read(attachmentFilesProvider).pick(camera: camera);
}

/// Thumbnail of a stored photo; falls back to an icon if the file is missing.
class PhotoThumb extends ConsumerWidget {
  const PhotoThumb({super.key, required this.relativePath, this.onRemove});
  final String relativePath;
  final VoidCallback? onRemove;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = AppLocalizations.of(context)!;
    final files = ref.watch(attachmentFilesProvider);
    return Stack(clipBehavior: Clip.none, children: [
      ClipRRect(
        borderRadius: BorderRadius.circular(10),
        child: SizedBox(
          width: 64,
          height: 64,
          child: FutureBuilder<File>(
            future: files.resolve(relativePath),
            builder: (context, snap) => snap.hasData
                ? Image.file(snap.data!, fit: BoxFit.cover, errorBuilder: (_, _, _) => const _MissingPhoto())
                : const _MissingPhoto(),
          ),
        ),
      ),
      if (onRemove != null)
        Positioned(
          right: -8,
          top: -8,
          child: IconButton(
            tooltip: l.removePhoto,
            visualDensity: VisualDensity.compact,
            style: IconButton.styleFrom(backgroundColor: AppColors.surfaceHigh),
            icon: const Icon(Icons.close, size: 14),
            onPressed: onRemove,
          ),
        ),
    ]);
  }
}

class _MissingPhoto extends StatelessWidget {
  const _MissingPhoto();
  @override
  Widget build(BuildContext context) => Container(color: AppColors.surfaceHigh, child: const Icon(Icons.image_outlined, color: AppColors.muted));
}
