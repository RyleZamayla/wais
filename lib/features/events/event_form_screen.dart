import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/db/providers.dart';
import '../../core/db/repositories.dart';
import '../../core/theme/app_theme.dart';
import '../../core/utils/period.dart';
import '../../l10n/app_localizations.dart';
import '../tour/tour_controller.dart';
import '../tour/tour_targets.dart';
import 'event_widgets.dart';

/// Create an event, or edit one ([eventId]). A new event opens its detail screen afterwards,
/// where the budget items are added. With [pickMode] (opened from a picker) it instead closes and
/// hands back the new event's id, so the caller can use it straight away.
class EventFormScreen extends ConsumerStatefulWidget {
  const EventFormScreen({super.key, this.eventId, this.pickMode = false});
  final int? eventId;
  final bool pickMode;

  @override
  ConsumerState<EventFormScreen> createState() => _EventFormScreenState();
}

class _EventFormScreenState extends ConsumerState<EventFormScreen> {
  final _formKey = GlobalKey<FormState>();
  final _name = TextEditingController();
  late DateTime _start = todayOf(ref);
  late DateTime _end = _start;
  int _icon = 0;
  int _color = AppColors.chart.first.toARGB32();
  bool _exclude = false;
  bool _loaded = false;
  bool _saving = false;

  bool get _isEdit => widget.eventId != null;

  @override
  void dispose() {
    _name.dispose();
    super.dispose();
  }

  void _load(EventInfo e) {
    _loaded = true;
    _name.text = e.name;
    _start = e.startDate;
    _end = e.endDate;
    _icon = e.iconIndex;
    _color = e.colorValue;
    _exclude = e.excludeFromMonthly;
  }

  Future<void> _pickDates() async {
    final picked = await showDateRangePicker(
      context: context,
      firstDate: DateTime(2000),
      lastDate: DateTime(DateTime.now().year + 10),
      initialDateRange: DateTimeRange(start: _start, end: _end),
    );
    if (picked != null) {
      setState(() {
        _start = dateOnly(picked.start);
        _end = dateOnly(picked.end);
      });
    }
  }

  Future<void> _save() async {
    if (!_formKey.currentState!.validate() || _saving) return;
    _saving = true;
    try {
      final draft = EventDraft(
        name: _name.text.trim(),
        startDate: _start,
        endDate: _end,
        iconIndex: _icon,
        colorValue: _color,
        excludeFromMonthly: _exclude,
      );
      final repo = ref.read(eventRepoProvider);
      if (_isEdit) {
        await repo.update(widget.eventId!, draft);
        if (mounted) context.pop();
      } else {
        final id = await repo.add(draft);
        if (mounted) {
          if (widget.pickMode) {
            context.pop(id);
          } else {
            context.pushReplacement('/events/$id');
          }
        }
      }
    } finally {
      _saving = false;
    }
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context)!;
    final mc = Theme.of(context).extension<MoneyColors>()!;
    final eventsAsync = ref.watch(eventsProvider);
    if (_isEdit && !_loaded) {
      final e = (eventsAsync.value ?? const <EventInfo>[])
          .where((e) => e.id == widget.eventId)
          .firstOrNull;
      if (e == null) {
        return Scaffold(
          appBar: AppBar(title: Text(l.editEvent)),
          body: const Center(child: CircularProgressIndicator()),
        );
      }
      _load(e);
    }
    final preview = EventInfo(
      id: 0,
      name: '',
      startDate: _start,
      endDate: _end,
      iconIndex: _icon,
      colorValue: _color,
      excludeFromMonthly: _exclude,
    );
    final days = daysBetween(_start, _end) + 1;
    // Global keys for the tour, only while it runs: two forms can be open at once.
    final touring = ref.watch(tourProvider) != null;

    return Scaffold(
      appBar: AppBar(title: Text(_isEdit ? l.editEvent : l.newEvent)),
      body: Form(
        key: _formKey,
        child: ListView(
          keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 32),
          children: [
            TextFormField(
              key: touring ? tourKey(TourTarget.eventName) : null,
              controller: _name,
              autofocus: !_isEdit,
              textCapitalization: TextCapitalization.words,
              decoration: InputDecoration(
                labelText: l.eventName,
                prefixIcon: const Icon(Icons.celebration_outlined),
              ),
              validator: (v) {
                final name = (v ?? '').trim();
                if (name.isEmpty) return l.eventNameRequired;
                // Two events with one name are easy to mix up when tagging an expense.
                final taken = (eventsAsync.value ?? const <EventInfo>[])
                    .any((e) => e.id != widget.eventId && e.name.trim().toLowerCase() == name.toLowerCase());
                return taken ? l.eventNameTaken : null;
              },
            ),
            const SizedBox(height: 12),
            Material(
              color: Theme.of(context).colorScheme.surfaceContainer,
              borderRadius: BorderRadius.circular(14),
              child: InkWell(
                borderRadius: BorderRadius.circular(14),
                onTap: _pickDates,
                child: Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 14,
                    vertical: 12,
                  ),
                  child: Row(
                    children: [
                      Icon(Icons.date_range_outlined, color: mc.muted),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              l.eventDates,
                              style: TextStyle(color: mc.muted, fontSize: 12),
                            ),
                            const SizedBox(height: 2),
                            Text(
                              eventDatesLabel(context, preview),
                              style: const TextStyle(fontSize: 16),
                            ),
                          ],
                        ),
                      ),
                      Text(
                        l.eventOnDays(days),
                        style: TextStyle(color: mc.muted, fontSize: 13),
                      ),
                      Icon(Icons.chevron_right, color: mc.muted),
                    ],
                  ),
                ),
              ),
            ),
            const SizedBox(height: 20),
            Wrap(
              spacing: 10,
              runSpacing: 10,
              children: [
                for (var i = 0; i < kEventIcons.length; i++)
                  InkResponse(
                    onTap: () => setState(() => _icon = i),
                    child: Container(
                      width: 44,
                      height: 44,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        color: i == _icon
                            ? Color(_color).withValues(alpha: 0.25)
                            : context.mc.surfaceHigh,
                        border: i == _icon
                            ? Border.all(color: Color(_color), width: 2)
                            : null,
                      ),
                      child: Icon(
                        kEventIcons[i],
                        color: i == _icon ? Color(_color) : mc.muted,
                      ),
                    ),
                  ),
              ],
            ),
            const SizedBox(height: 16),
            Text(l.eventColor, style: TextStyle(color: mc.muted, fontSize: 12)),
            const SizedBox(height: 8),
            Wrap(
              spacing: 10,
              runSpacing: 10,
              children: [
                for (final c in AppColors.chart)
                  InkResponse(
                    onTap: () => setState(() => _color = c.toARGB32()),
                    child: Container(
                      width: 34,
                      height: 34,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        color: c,
                        border: c.toARGB32() == _color
                            ? Border.all(
                                color: Theme.of(context).colorScheme.onSurface,
                                width: 2.5,
                              )
                            : null,
                      ),
                    ),
                  ),
              ],
            ),
            const SizedBox(height: 12),
            SwitchListTile(
              key: touring ? tourKey(TourTarget.eventSeparate) : null,
              contentPadding: EdgeInsets.zero,
              title: Text(l.eventExcludeMonthly),
              subtitle: Text(l.eventExcludeMonthlyHelp),
              value: _exclude,
              onChanged: (v) => setState(() => _exclude = v),
            ),
            const SizedBox(height: 16),
            FilledButton(
              onPressed: _save,
              child: Padding(
                padding: const EdgeInsets.all(12),
                child: Text(l.save),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
