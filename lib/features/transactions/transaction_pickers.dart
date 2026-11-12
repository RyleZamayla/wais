import 'package:intl/intl.dart';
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
  final fmt = ref.readMoney();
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
  final all = ref.readCategories(type);
  final top = all.where((c) => c.parentId == null).toList();
  return showModalBottomSheet<CategoryChoice>(
    context: context,
    isScrollControlled: true,
    showDragHandle: true,
    builder: (ctx) => SafeArea(
      child: ConstrainedBox(
        constraints: BoxConstraints(maxHeight: MediaQuery.of(ctx).size.height * 0.7),
        child: ListView(shrinkWrap: true, children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(l.selectCategory, style: Theme.of(ctx).textTheme.titleMedium),
              const SizedBox(height: 2),
              Text(l.categoryPickHint, style: const TextStyle(color: AppColors.muted, fontSize: 12)),
            ]),
          ),
          ListTile(
            leading: const Icon(Icons.block, color: AppColors.muted),
            title: Text(l.noCategory),
            trailing: selectedId == null ? const Icon(Icons.check_circle, key: Key('category-selected')) : null,
            selected: selectedId == null,
            onTap: () => Navigator.pop(ctx, (id: null)),
          ),
          for (final c in top) ...[
            Builder(builder: (_) {
              final subs = all.where((x) => x.parentId == c.id).toList();
              final selected = c.id == selectedId;
              // A main category: its icon, a stronger name and how many subcategories it has.
              return ListTile(
                leading: _icon(c),
                title: Text(c.name, style: const TextStyle(fontWeight: FontWeight.w600)),
                subtitle: subs.isEmpty ? null : Text(l.categorySubCount(subs.length), style: const TextStyle(fontSize: 12)),
                trailing: selected ? const Icon(Icons.check_circle, key: Key('category-selected')) : null,
                selected: selected,
                onTap: () => Navigator.pop(ctx, (id: c.id)),
              );
            }),
            for (final s in all.where((x) => x.parentId == c.id))
              // A subcategory: indented under its parent with an arrow in the parent's colour.
              ListTile(
                contentPadding: const EdgeInsets.only(left: 28, right: 16),
                dense: true,
                leading: Icon(Icons.subdirectory_arrow_right, color: Color(c.colorValue).withValues(alpha: 0.8)),
                title: Text(s.name),
                trailing: s.id == selectedId ? const Icon(Icons.check_circle, key: Key('category-selected')) : null,
                selected: s.id == selectedId,
                onTap: () => Navigator.pop(ctx, (id: s.id)),
              ),
            const SizedBox(height: 4),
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

Future<RecurrenceChoice?> showRecurrenceSheet(BuildContext context, {RecurrenceDraft? current, DateTime? from}) =>
    showModalBottomSheet<RecurrenceChoice>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      builder: (_) => _RecurrenceSheet(current: current, from: from),
    );

/// "First", "Second"... "Last" for a [WeekdayPattern.nth].
String ordinalLabel(AppLocalizations l, int nth) => switch (nth) {
      1 => l.ordinalFirst,
      2 => l.ordinalSecond,
      3 => l.ordinalThird,
      4 => l.ordinalFourth,
      _ => l.ordinalLast,
    };

/// Localised weekday name, [weekday] 1 = Monday.
String weekdayName(BuildContext context, int weekday) =>
    DateFormat.EEEE(Localizations.localeOf(context).toString()).format(DateTime(2024, 1, weekday)); // 1 Jan 2024 is a Monday

enum _Mode { none, repeat, installment }

class _RecurrenceSheet extends StatefulWidget {
  const _RecurrenceSheet({this.current, this.from});
  final RecurrenceDraft? current;
  final DateTime? from;

  @override
  State<_RecurrenceSheet> createState() => _RecurrenceSheetState();
}

class _RecurrenceSheetState extends State<_RecurrenceSheet> {
  late _Mode _mode = widget.current == null ? _Mode.none : (widget.current!.isInstallment ? _Mode.installment : _Mode.repeat);
  late Frequency _freq = widget.current?.frequency ?? Frequency.monthly;
  late bool _byWeekday = widget.current?.weekdayPattern != null;
  late int _nth = widget.current?.weekdayPattern?.nth ?? ((widget.from?.day ?? 1) - 1) ~/ 7 + 1;
  late int _weekday = widget.current?.weekdayPattern?.weekday ?? widget.from?.weekday ?? DateTime.monday;
  late final _count = TextEditingController(text: '${widget.current?.installments ?? 3}');
  String? _error;

  @override
  void dispose() {
    _count.dispose();
    super.dispose();
  }

  WeekdayPattern? get _pattern => _freq != Frequency.daily && _byWeekday ? WeekdayPattern(nth: _nth, weekday: _weekday) : null;

  void _done() {
    final l = AppLocalizations.of(context)!;
    switch (_mode) {
      case _Mode.none:
        Navigator.pop(context, RecurrenceChoice.none);
      case _Mode.repeat:
        Navigator.pop(context, RecurrenceChoice(RecurrenceDraft(frequency: _freq, weekdayPattern: _pattern)));
      case _Mode.installment:
        final n = int.tryParse(_count.text.trim());
        if (n == null || n < 2 || n > 600) {
          setState(() => _error = l.invalidAmount);
          return;
        }
        Navigator.pop(context, RecurrenceChoice(RecurrenceDraft(frequency: _freq, installments: n, weekdayPattern: _pattern)));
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
        if (_mode != _Mode.none && _freq != Frequency.daily) ...[
          const SizedBox(height: 12),
          SegmentedButton<bool>(
            showSelectedIcon: false,
            segments: [
              ButtonSegment(value: false, label: Text(_freq == Frequency.weekly ? l.repeatOnSameWeekday : l.repeatOnDate, overflow: TextOverflow.ellipsis)),
              ButtonSegment(value: true, label: Text(_freq == Frequency.weekly ? l.repeatOnOtherWeekday : l.repeatOnWeekday, overflow: TextOverflow.ellipsis)),
            ],
            selected: {_byWeekday},
            onSelectionChanged: (s) => setState(() => _byWeekday = s.first),
          ),
          if (_byWeekday) ...[
            const SizedBox(height: 12),
            Row(children: [
              if (_freq != Frequency.weekly) ...[
                Expanded(
                  child: DropdownButtonFormField<int>(
                    initialValue: _nth,
                    decoration: InputDecoration(labelText: l.weekdayWhich),
                    items: [for (var n = 1; n <= WeekdayPattern.last; n++) DropdownMenuItem(value: n, child: Text(ordinalLabel(l, n)))],
                    onChanged: (v) => setState(() => _nth = v ?? _nth),
                  ),
                ),
                const SizedBox(width: 12),
              ],
              Expanded(
                child: DropdownButtonFormField<int>(
                  initialValue: _weekday,
                  decoration: InputDecoration(labelText: l.weekdayDay),
                  items: [for (var d = 1; d <= 7; d++) DropdownMenuItem(value: d, child: Text(weekdayName(context, d)))],
                  onChanged: (v) => setState(() => _weekday = v ?? _weekday),
                ),
              ),
            ]),
          ],
          const SizedBox(height: 8),
          Text(
            _byWeekday ? l.repeatOnWeekdayHint : l.repeatOnDateHint,
            style: Theme.of(context).textTheme.bodySmall,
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
        if (_mode != _Mode.none && widget.from != null) ...[
          const SizedBox(height: 16),
          Text(
            l.repeatNext(DateFormat.yMMMEd(Localizations.localeOf(context).toString()).format(
                nextOccurrence(widget.from!, _freq, anchorDay: widget.from!.day, weekdayPattern: _pattern))),
            style: Theme.of(context).textTheme.bodyMedium?.copyWith(color: Theme.of(context).colorScheme.primary),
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
