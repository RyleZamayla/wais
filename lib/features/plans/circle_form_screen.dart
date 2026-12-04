import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';

import '../../core/db/providers.dart';
import '../../core/db/repositories.dart';
import '../../core/db/tables.dart';
import '../../core/theme/app_theme.dart';
import '../../core/utils/circle.dart';
import '../../core/utils/money.dart';
import '../../core/utils/period.dart';
import '../../core/widgets/money_text_field.dart';
import '../../l10n/app_localizations.dart';
import '../events/event_widgets.dart' show todayOf;
import 'plan_widgets.dart';

/// Sets up a savings circle (paluwagan): yours as a member, or one you run.
class CircleFormScreen extends ConsumerStatefulWidget {
  const CircleFormScreen({super.key});

  @override
  ConsumerState<CircleFormScreen> createState() => _CircleFormScreenState();
}

class _CircleFormScreenState extends ConsumerState<CircleFormScreen> {
  final _formKey = GlobalKey<FormState>();
  final _name = TextEditingController();
  final _organiser = TextEditingController();
  final _note = TextEditingController();
  final _members = TextEditingController(text: '10');
  final _contribution = TextEditingController();
  final _turn = TextEditingController(text: '1');
  final _done = TextEditingController(text: '0');
  final _memberNames = <int, TextEditingController>{};
  PlanFrequency _frequency = PlanFrequency.monthly;
  DateTime? _first;
  bool _runIt = false, _receiverPays = true, _existing = false;
  int _icon = kIconCircle;
  int _color = AppColors.chart.first.toARGB32();
  bool _saving = false;

  @override
  void initState() {
    super.initState();
    _contribution.addListener(_refresh);
    _members.addListener(_refresh);
  }

  void _refresh() => setState(() {});

  @override
  void dispose() {
    for (final c in [_name, _organiser, _note, _members, _contribution, _turn, _done, ..._memberNames.values]) {
      c.dispose();
    }
    super.dispose();
  }

  int? get _n {
    final n = int.tryParse(_members.text.trim());
    return n == null || n < 2 || n > 60 ? null : n;
  }

  Future<void> _save() async {
    if (!_formKey.currentState!.validate() || _saving) return;
    _saving = true;
    try {
      final n = _n!;
      final myTurn = int.parse(_turn.text.trim());
      final draft = CircleDraft(
        name: _name.text.trim(),
        members: n,
        contribution: parseMinor(_contribution.text)!,
        frequency: _frequency,
        firstDate: _first ?? todayOf(ref),
        myTurn: myTurn,
        receiverPays: _receiverPays,
        isOrganiser: _runIt,
        memberNames: _runIt ? {for (final e in _memberNames.entries) if (e.key <= n) e.key: e.value.text} : const {},
        organiser: _runIt ? null : _organiser.text,
        note: _note.text,
        iconIndex: _icon,
        colorValue: _color,
        existing: _existing,
        doneRounds: _existing ? int.parse(_done.text.trim()) : 0,
      );
      final id = await ref.read(planRepoProvider).createCircle(draft);
      if (mounted) context.pushReplacement('/plans/$id');
    } finally {
      _saving = false;
    }
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context)!;
    final mc = context.mc;
    final fmt = ref.watchMoney();
    final locale = Localizations.localeOf(context).toString();
    final symbol = ref.watchCurrency().symbol;
    final today = todayOf(ref);
    _first ??= DateTime(today.year, today.month + 1, today.day);
    final n = _n;
    final contribution = parseMinor(_contribution.text);
    final myTurn = int.tryParse(_turn.text.trim());
    final rounds = n != null && contribution != null && contribution > 0 && myTurn != null
        ? buildCircleRounds(members: n, contribution: contribution, myTurn: myTurn, receiverPays: _receiverPays, frequency: _frequency, first: _first!)
        : const <CircleRound>[];

    return Scaffold(
      appBar: AppBar(title: Text(l.circleNew)),
      body: Form(
        key: _formKey,
        child: ListView(
          keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 32),
          children: [
            TextFormField(
              key: const Key('circle-name'),
              controller: _name,
              autofocus: true,
              textCapitalization: TextCapitalization.sentences,
              decoration: InputDecoration(labelText: l.planName, prefixIcon: const Icon(Icons.groups_outlined)),
              validator: (v) => (v == null || v.trim().isEmpty) ? l.planNameRequired : null,
            ),
            const SizedBox(height: 4),
            SwitchListTile(
              key: const Key('circle-run'),
              contentPadding: EdgeInsets.zero,
              title: Text(l.circleRunIt),
              subtitle: Text(l.circleRunItHelp),
              value: _runIt,
              onChanged: (v) => setState(() => _runIt = v),
            ),
            if (!_runIt) ...[
              TextFormField(
                controller: _organiser,
                textCapitalization: TextCapitalization.words,
                decoration: InputDecoration(labelText: l.circleOrganiserOptional, prefixIcon: const Icon(Icons.person_outline)),
              ),
              const SizedBox(height: 12),
            ],
            TextFormField(
              key: const Key('circle-members'),
              controller: _members,
              keyboardType: TextInputType.number,
              decoration: InputDecoration(labelText: l.circleMembers, prefixIcon: const Icon(Icons.group_outlined)),
              validator: (v) {
                final x = int.tryParse((v ?? '').trim());
                return (x == null || x < 2 || x > 60) ? l.circleMembersInvalid : null;
              },
            ),
            const SizedBox(height: 12),
            MoneyTextField(
              key: const Key('circle-contribution'),
              controller: _contribution,
              decoration: InputDecoration(labelText: l.circleContribution, prefixText: '$symbol ', prefixIcon: const Icon(Icons.payments_outlined)),
              validator: (v) {
                final m = parseMinor(v ?? '');
                return (m == null || m <= 0) ? l.loanAmountRequired : null;
              },
            ),
            const SizedBox(height: 12),
            Text(l.loanFrequency, style: TextStyle(color: mc.muted, fontSize: 12)),
            const SizedBox(height: 6),
            SegmentedButton<PlanFrequency>(
              segments: [
                ButtonSegment(value: PlanFrequency.weekly, label: Text(l.freqWeekly)),
                ButtonSegment(value: PlanFrequency.biweekly, label: Text(l.freqBiweekly)),
                ButtonSegment(value: PlanFrequency.monthly, label: Text(l.freqMonthly)),
              ],
              selected: {_frequency},
              onSelectionChanged: (s) => setState(() => _frequency = s.first),
            ),
            const SizedBox(height: 12),
            PickerTile(
              icon: Icons.event_outlined,
              label: l.circleFirstRound,
              value: DateFormat.yMMMEd(locale).format(_first!),
              onTap: () async {
                final d = await showDatePicker(context: context, initialDate: _first!, firstDate: DateTime(today.year - 5), lastDate: DateTime(today.year + 10));
                if (d != null) setState(() => _first = dateOnly(d));
              },
            ),
            const SizedBox(height: 12),
            TextFormField(
              key: const Key('circle-turn'),
              controller: _turn,
              keyboardType: TextInputType.number,
              onChanged: (_) => setState(() {}),
              decoration: InputDecoration(labelText: l.circleMyTurn, prefixIcon: const Icon(Icons.looks_one_outlined)),
              validator: (v) {
                final x = int.tryParse((v ?? '').trim());
                final members = _n ?? 0;
                return (x == null || x < 1 || x > members) ? l.circleMyTurnInvalid : null;
              },
            ),
            SwitchListTile(
              contentPadding: EdgeInsets.zero,
              title: Text(l.circleReceiverPays),
              value: _receiverPays,
              onChanged: (v) => setState(() => _receiverPays = v),
            ),
            if (rounds.isNotEmpty)
              Padding(
                padding: const EdgeInsets.only(bottom: 8),
                child: Text(
                  l.circlePreview(
                    fmt.withSymbol(rounds.firstWhere((r) => r.payout > 0).payout),
                    fmt.withSymbol(rounds.fold<int>(0, (s, r) => s + r.myContribution)),
                  ),
                  key: const Key('circle-preview'),
                  style: const TextStyle(fontWeight: FontWeight.w600),
                ),
              ),
            if (_runIt && n != null) ...[
              const SizedBox(height: 8),
              Text(l.circleMemberNames, style: TextStyle(color: mc.muted, fontSize: 12)),
              const SizedBox(height: 6),
              for (var k = 1; k <= n; k++)
                if (k != myTurn)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 8),
                    child: TextFormField(
                      key: Key('circle-member-$k'),
                      controller: _memberNames.putIfAbsent(k, TextEditingController.new),
                      textCapitalization: TextCapitalization.words,
                      decoration: InputDecoration(labelText: l.circleMemberRound(k), prefixIcon: const Icon(Icons.person_outline)),
                    ),
                  ),
            ],
            const SizedBox(height: 8),
            SwitchListTile(
              key: const Key('circle-existing'),
              contentPadding: EdgeInsets.zero,
              title: Text(l.circleAlreadyRunning),
              subtitle: Text(l.circleAlreadyRunningHelp),
              value: _existing,
              onChanged: (v) => setState(() => _existing = v),
            ),
            if (_existing)
              TextFormField(
                key: const Key('circle-done'),
                controller: _done,
                keyboardType: TextInputType.number,
                decoration: InputDecoration(labelText: l.circleRoundsDone, prefixIcon: const Icon(Icons.check_circle_outline)),
                validator: (v) {
                  final x = int.tryParse((v ?? '').trim());
                  return (x == null || x < 0 || x >= (_n ?? 0)) ? l.circleRoundsDoneInvalid : null;
                },
              ),
            const SizedBox(height: 8),
            Text(l.loanAccountNote, style: TextStyle(color: mc.muted, fontSize: 12)),
            const SizedBox(height: 16),
            TextFormField(
              controller: _note,
              textCapitalization: TextCapitalization.sentences,
              decoration: InputDecoration(labelText: l.planNote, prefixIcon: const Icon(Icons.notes)),
            ),
            const SizedBox(height: 20),
            IconColorPicker(icon: _icon, color: _color, onIcon: (i) => setState(() => _icon = i), onColor: (c) => setState(() => _color = c)),
            const SizedBox(height: 24),
            FilledButton(key: const Key('circle-save'), onPressed: _save, child: Padding(padding: const EdgeInsets.all(12), child: Text(l.save))),
          ],
        ),
      ),
    );
  }
}
