import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';

import '../../core/db/providers.dart';
import '../../core/db/repositories.dart';
import '../../core/db/tables.dart';
import '../../core/theme/app_theme.dart';
import '../../core/utils/money.dart';
import '../../core/utils/period.dart';
import '../../core/widgets/money_text_field.dart';
import '../../l10n/app_localizations.dart';
import '../events/event_widgets.dart' show todayOf;
import 'plan_widgets.dart';

/// Sets up a coop membership: what you already hold and, if there is one, a regular contribution.
class CoopFormScreen extends ConsumerStatefulWidget {
  const CoopFormScreen({super.key});

  @override
  ConsumerState<CoopFormScreen> createState() => _CoopFormScreenState();
}

class _CoopFormScreenState extends ConsumerState<CoopFormScreen> {
  final _formKey = GlobalKey<FormState>();
  final _name = TextEditingController();
  final _coop = TextEditingController();
  final _note = TextEditingController();
  final _contribution = TextEditingController();
  final _share = TextEditingController();
  final _savings = TextEditingController();
  PlanFrequency _frequency = PlanFrequency.monthly;
  int _bucket = PlanBucket.shareCapital;
  DateTime? _first;
  int _icon = kIconCoop;
  int _color = AppColors.chart.first.toARGB32();
  bool _saving = false;

  @override
  void initState() {
    super.initState();
    _contribution.addListener(() => setState(() {}));
  }

  @override
  void dispose() {
    for (final c in [_name, _coop, _note, _contribution, _share, _savings]) {
      c.dispose();
    }
    super.dispose();
  }

  Future<void> _save() async {
    if (!_formKey.currentState!.validate() || _saving) return;
    _saving = true;
    try {
      final contribution = parseMinor(_contribution.text) ?? 0;
      final id = await ref.read(planRepoProvider).createCoop(CoopDraft(
            name: _name.text.trim(),
            coopName: _coop.text,
            contribution: contribution,
            contributionBucket: _bucket,
            frequency: _frequency,
            firstDate: _first ?? todayOf(ref),
            openingShare: parseMinor(_share.text) ?? 0,
            openingSavings: parseMinor(_savings.text) ?? 0,
            note: _note.text,
            iconIndex: _icon,
            colorValue: _color,
          ));
      if (mounted) context.pushReplacement('/plans/$id');
    } finally {
      _saving = false;
    }
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context)!;
    final mc = context.mc;
    final locale = Localizations.localeOf(context).toString();
    final symbol = ref.watchCurrency().symbol;
    final today = todayOf(ref);
    _first ??= today;
    final regular = (parseMinor(_contribution.text) ?? 0) > 0;
    InputDecoration money(String label, IconData icon) => InputDecoration(labelText: label, prefixText: '$symbol ', prefixIcon: Icon(icon));

    return Scaffold(
      appBar: AppBar(title: Text(l.coopNew)),
      body: Form(
        key: _formKey,
        child: ListView(
          keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 32),
          children: [
            TextFormField(
              key: const Key('coop-name'),
              controller: _name,
              autofocus: true,
              textCapitalization: TextCapitalization.sentences,
              decoration: InputDecoration(labelText: l.planName, prefixIcon: const Icon(Icons.account_balance_outlined)),
              validator: (v) => (v == null || v.trim().isEmpty) ? l.planNameRequired : null,
            ),
            const SizedBox(height: 12),
            TextFormField(
              controller: _coop,
              textCapitalization: TextCapitalization.words,
              decoration: InputDecoration(labelText: l.coopName, prefixIcon: const Icon(Icons.business_outlined)),
            ),
            const SizedBox(height: 16),
            Text(l.coopOpeningHelp, style: TextStyle(color: mc.muted, fontSize: 12)),
            const SizedBox(height: 8),
            MoneyTextField(key: const Key('coop-share'), controller: _share, decoration: money(l.coopOpeningShare, Icons.pie_chart_outline)),
            const SizedBox(height: 12),
            MoneyTextField(key: const Key('coop-savings'), controller: _savings, decoration: money(l.coopOpeningSavings, Icons.savings_outlined)),
            const SizedBox(height: 20),
            MoneyTextField(key: const Key('coop-contribution'), controller: _contribution, decoration: money(l.coopRegular, Icons.payments_outlined)),
            const SizedBox(height: 4),
            Text(l.coopRegularHelp, style: TextStyle(color: mc.muted, fontSize: 12)),
            if (regular) ...[
              const SizedBox(height: 12),
              Text(l.coopGoesTo, style: TextStyle(color: mc.muted, fontSize: 12)),
              const SizedBox(height: 6),
              SegmentedButton<int>(
                segments: [
                  ButtonSegment(value: PlanBucket.shareCapital, label: Text(l.bucketShare)),
                  ButtonSegment(value: PlanBucket.savings, label: Text(l.bucketSavings)),
                ],
                selected: {_bucket},
                onSelectionChanged: (s) => setState(() => _bucket = s.first),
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
                label: l.coopFirstDue,
                value: DateFormat.yMMMEd(locale).format(_first!),
                onTap: () async {
                  final d = await showDatePicker(context: context, initialDate: _first!, firstDate: DateTime(today.year - 5), lastDate: DateTime(today.year + 10));
                  if (d != null) setState(() => _first = dateOnly(d));
                },
              ),
            ],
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
            FilledButton(key: const Key('coop-save'), onPressed: _save, child: Padding(padding: const EdgeInsets.all(12), child: Text(l.save))),
          ],
        ),
      ),
    );
  }
}
