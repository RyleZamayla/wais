import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';

import '../../core/db/providers.dart';
import '../../core/db/repositories.dart';
import '../../core/db/tables.dart';
import '../../core/utils/loan.dart';
import '../../core/utils/money.dart';
import '../../core/utils/period.dart';
import '../../core/theme/app_theme.dart';
import '../../core/widgets/money_text_field.dart';
import '../../l10n/app_localizations.dart';
import '../events/event_widgets.dart' show todayOf;
import '../transactions/transaction_pickers.dart' show showAccountSheet;
import 'plan_widgets.dart';

/// Sets up a loan plan: one you are paying ([PlanKind.loanBorrowed]) or one you gave ([PlanKind.loanLent]).
class LoanFormScreen extends ConsumerStatefulWidget {
  const LoanFormScreen({super.key, required this.kind, this.adoptAccountId});
  final PlanKind kind;

  /// An account from before plans existed, to set up as this loan (see [LoanDraft.adoptAccountId]).
  final int? adoptAccountId;

  @override
  ConsumerState<LoanFormScreen> createState() => _LoanFormScreenState();
}

class _LoanFormScreenState extends ConsumerState<LoanFormScreen> {
  final _formKey = GlobalKey<FormState>();
  final _name = TextEditingController();
  final _who = TextEditingController();
  final _note = TextEditingController();
  final _principal = TextEditingController();
  final _rate = TextEditingController();
  final _terms = TextEditingController(text: '12');
  final _fee = TextEditingController();
  final _paid = TextEditingController(text: '0');
  final _buildUp = TextEditingController();
  int? _coopId;
  String? _coopName;
  InterestType _interest = InterestType.none;
  PlanFrequency _frequency = PlanFrequency.monthly;
  DateTime? _first, _releaseDate;
  late bool _existing = widget.adoptAccountId != null; // an account being linked already has a loan under way
  bool _namePrefilled = false;
  int? _accountId;
  String? _accountName;
  bool _accountMissing = false;
  late int _icon = widget.kind == PlanKind.loanBorrowed ? kIconLoanBorrowed : kIconLoanLent;
  int _color = AppColors.chart.first.toARGB32();
  bool _saving = false;

  @override
  void initState() {
    super.initState();
    _principal.addListener(_refresh);
  }

  void _refresh() => setState(() {});

  bool get _borrowed => widget.kind == PlanKind.loanBorrowed;

  @override
  void dispose() {
    for (final c in [_name, _who, _note, _principal, _rate, _terms, _fee, _paid, _buildUp]) {
      c.dispose();
    }
    super.dispose();
  }

  Future<DateTime?> _pick(DateTime initial, {DateTime? first}) {
    final today = todayOf(ref);
    return showDatePicker(
      context: context,
      initialDate: initial,
      firstDate: first ?? DateTime(today.year - 30),
      lastDate: DateTime(today.year + 40),
    );
  }

  LoanSchedule? _schedule() {
    final principal = parseMinor(_principal.text);
    final terms = int.tryParse(_terms.text.trim());
    if (principal == null || principal <= 0 || terms == null || terms < 1 || terms > 600) return null;
    return buildLoanSchedule(
      principal: principal, terms: terms, frequency: _frequency, first: _first ?? todayOf(ref),
      interestType: _interest, annualRate: _interest == InterestType.none ? 0 : (double.tryParse(_rate.text.trim()) ?? 0),
    );
  }

  Future<void> _save() async {
    final ok = _formKey.currentState!.validate();
    final needsAccount = !_existing; // a loan already under way posts nothing, so no account is asked for
    if (needsAccount && _accountId == null) setState(() => _accountMissing = true);
    if (!ok || (needsAccount && _accountId == null) || _saving) return;
    _saving = true;
    try {
      final today = todayOf(ref);
      final draft = LoanDraft(
        kind: widget.kind,
        name: _name.text.trim(),
        counterparty: _who.text,
        note: _note.text,
        principal: parseMinor(_principal.text)!,
        terms: int.parse(_terms.text.trim()),
        frequency: _frequency,
        firstDueDate: _first ?? today,
        interestType: _interest,
        annualRate: _interest == InterestType.none ? 0 : double.parse(_rate.text.trim()),
        upfrontFee: _borrowed && !_existing ? (parseMinor(_fee.text) ?? 0) : 0,
        coopPlanId: _borrowed && !_existing ? _coopId : null,
        capitalBuildUp: _borrowed && !_existing && _coopId != null ? (parseMinor(_buildUp.text) ?? 0) : 0,
        iconIndex: _icon,
        colorValue: _color,
        existing: _existing,
        adoptAccountId: widget.adoptAccountId,
        paidCount: _existing ? int.parse(_paid.text.trim()) : 0,
        releaseAccountId: _existing ? null : _accountId,
        releaseDate: _releaseDate ?? today,
      );
      final id = await ref.read(planRepoProvider).createLoan(draft);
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
    ref.watch(groupsProvider); // keeps the groups loaded: the account sheet reads them when it opens
    final coops = (ref.watch(plansProvider).value ?? const <PlanInfo>[]).where((p) => p.isCoop && p.accountId != null).toList();
    final today = todayOf(ref);
    _first ??= DateTime(today.year, today.month + 1, today.day);
    _releaseDate ??= today;
    final schedule = _schedule();
    final adopting = widget.adoptAccountId != null;
    final adopted = adopting ? (ref.watch(accountsProvider).value ?? const <AccountInfo>[]).where((a) => a.id == widget.adoptAccountId).firstOrNull : null;
    if (adopted != null && !_namePrefilled) {
      _namePrefilled = true;
      _name.text = adopted.name;
    }
    // What the schedule says is still to pay, against what the account actually shows.
    final paidNow = int.tryParse(_paid.text.trim()) ?? 0;
    final scheduleLeft = schedule?.steps.skip(paidNow.clamp(0, schedule.steps.length)).fold<int>(0, (s, e) => s + e.principal);
    final accountOwes = adopted?.balance.abs();
    String dateText(DateTime d) => DateFormat.yMMMEd(locale).format(d);

    return Scaffold(
      appBar: AppBar(title: Text(adopting ? l.loanAdoptTitle : (_borrowed ? l.loanNewBorrowed : l.loanNewLent))),
      body: Form(
        key: _formKey,
        child: ListView(
          keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 32),
          children: [
            if (adopting && adopted != null) ...[
              Container(
                key: const Key('loan-adopt-note'),
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(color: Theme.of(context).colorScheme.surfaceContainer, borderRadius: BorderRadius.circular(12)),
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text(l.loanAdoptNote(adopted.name)),
                  const SizedBox(height: 6),
                  Text(l.loanAdoptBalance(fmt.withSymbol(adopted.balance.abs())), style: const TextStyle(fontWeight: FontWeight.w600)),
                ]),
              ),
              const SizedBox(height: 12),
            ],
            TextFormField(
              key: const Key('loan-name'),
              controller: _name,
              autofocus: true,
              textCapitalization: TextCapitalization.sentences,
              decoration: InputDecoration(labelText: l.planName, prefixIcon: const Icon(Icons.account_balance_outlined)),
              validator: (v) => (v == null || v.trim().isEmpty) ? l.planNameRequired : null,
            ),
            const SizedBox(height: 12),
            TextFormField(
              controller: _who,
              textCapitalization: TextCapitalization.words,
              decoration: InputDecoration(labelText: _borrowed ? l.planLenderOptional : l.planBorrowerOptional, prefixIcon: const Icon(Icons.person_outline)),
            ),
            const SizedBox(height: 12),
            MoneyTextField(
              key: const Key('loan-principal'),
              controller: _principal,
              decoration: InputDecoration(labelText: l.loanPrincipal, prefixText: '$symbol ', prefixIcon: const Icon(Icons.payments_outlined)),
              validator: (v) {
                final m = parseMinor(v ?? '');
                return (m == null || m <= 0) ? l.loanAmountRequired : null;
              },
            ),
            const SizedBox(height: 16),
            Text(l.loanInterest, style: TextStyle(color: mc.muted, fontSize: 12)),
            const SizedBox(height: 6),
            SegmentedButton<InterestType>(
              segments: [
                ButtonSegment(value: InterestType.none, label: Text(l.interestNone)),
                ButtonSegment(value: InterestType.flat, label: Text(l.interestFlat)),
                ButtonSegment(value: InterestType.reducing, label: Text(l.interestReducing)),
              ],
              selected: {_interest},
              onSelectionChanged: (s) => setState(() => _interest = s.first),
            ),
            if (_interest != InterestType.none) ...[
              const SizedBox(height: 6),
              Text(_interest == InterestType.flat ? l.interestFlatHelp : l.interestReducingHelp, style: TextStyle(color: mc.muted, fontSize: 12)),
              const SizedBox(height: 12),
              TextFormField(
                key: const Key('loan-rate'),
                controller: _rate,
                keyboardType: const TextInputType.numberWithOptions(decimal: true),
                onChanged: (_) => setState(() {}),
                decoration: InputDecoration(labelText: l.loanRate, suffixText: '%', prefixIcon: const Icon(Icons.percent)),
                validator: (v) {
                  final r = double.tryParse((v ?? '').trim());
                  return (r == null || r <= 0 || r > 1000) ? l.loanRateRequired : null;
                },
              ),
            ],
            const SizedBox(height: 16),
            TextFormField(
              key: const Key('loan-terms'),
              controller: _terms,
              keyboardType: TextInputType.number,
              onChanged: (_) => setState(() {}),
              decoration: InputDecoration(labelText: l.loanTerms, prefixIcon: const Icon(Icons.format_list_numbered)),
              validator: (v) {
                final n = int.tryParse((v ?? '').trim());
                return (n == null || n < 1 || n > 600) ? l.loanTermsRequired : null;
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
              label: l.loanFirstDue,
              value: dateText(_first!),
              onTap: () async {
                final d = await _pick(_first!);
                if (d != null) setState(() => _first = dateOnly(d));
              },
            ),
            if (schedule != null && schedule.steps.isNotEmpty)
              Padding(
                padding: const EdgeInsets.only(top: 10),
                child: Text(
                  schedule.totalInterest > 0
                      ? l.loanPreview(fmt.withSymbol(schedule.regularPayment), fmt.withSymbol(schedule.totalInterest))
                      : l.loanPreviewNoInterest(fmt.withSymbol(schedule.regularPayment)),
                  key: const Key('loan-preview'),
                  style: const TextStyle(fontWeight: FontWeight.w600),
                ),
              ),
            const SizedBox(height: 16),
            if (!adopting)
            SwitchListTile(
              key: const Key('loan-existing'),
              contentPadding: EdgeInsets.zero,
              title: Text(l.loanAlreadyRunning),
              subtitle: Text(l.loanAlreadyRunningHelp),
              value: _existing,
              onChanged: (v) => setState(() => _existing = v),
            ),
            if (_existing)
              TextFormField(
                key: const Key('loan-paid'),
                controller: _paid,
                keyboardType: TextInputType.number,
                decoration: InputDecoration(labelText: l.loanPaidSoFar, prefixIcon: const Icon(Icons.check_circle_outline)),
                validator: (v) {
                  final n = int.tryParse((v ?? '').trim());
                  final terms = int.tryParse(_terms.text.trim()) ?? 0;
                  return (n == null || n < 0 || n >= terms) ? l.loanPaidSoFarInvalid : null;
                },
                onChanged: (_) => setState(() {}),
              )
            else ...[
              if (_borrowed) ...[
                MoneyTextField(
                  controller: _fee,
                  decoration: InputDecoration(labelText: l.loanUpfrontFee, prefixText: '$symbol ', prefixIcon: const Icon(Icons.receipt_long_outlined)),
                  validator: (v) {
                    final fee = (parseMinor(v ?? '') ?? 0) + (_coopId == null ? 0 : (parseMinor(_buildUp.text) ?? 0));
                    final principal = parseMinor(_principal.text) ?? 0;
                    return fee >= principal && fee > 0 ? l.loanBuildUpTooBig : null;
                  },
                ),
                const SizedBox(height: 12),
                if (coops.isNotEmpty) ...[
                  PickerTile(
                    key: const Key('loan-coop'),
                    icon: Icons.diversity_3,
                    label: l.loanCoop,
                    value: _coopName ?? l.loanCoopNone,
                    onTap: () async {
                      final id = await showModalBottomSheet<int>(
                        context: context,
                        showDragHandle: true,
                        builder: (ctx) => SafeArea(
                          child: Column(mainAxisSize: MainAxisSize.min, children: [
                            ListTile(title: Text(l.loanCoopNone), selected: _coopId == null, onTap: () => Navigator.pop(ctx, -1)),
                            for (final c in coops) ListTile(key: Key('loan-coop-${c.id}'), title: Text(c.name), selected: c.id == _coopId, onTap: () => Navigator.pop(ctx, c.id)),
                          ]),
                        ),
                      );
                      if (id == null) return;
                      setState(() {
                        final c = coops.where((c) => c.id == id).firstOrNull;
                        _coopId = c?.id;
                        _coopName = c?.name;
                        if (c != null && _who.text.trim().isEmpty) _who.text = c.counterparty ?? c.name;
                      });
                    },
                  ),
                  if (_coopId != null) ...[
                    const SizedBox(height: 12),
                    MoneyTextField(
                      key: const Key('loan-buildup'),
                      controller: _buildUp,
                      decoration: InputDecoration(
                        labelText: l.loanBuildUp, prefixText: '$symbol ', prefixIcon: const Icon(Icons.pie_chart_outline),
                        helperText: l.loanBuildUpHelp, helperMaxLines: 2,
                      ),
                    ),
                  ],
                  const SizedBox(height: 12),
                ],
              ],
              PickerTile(
                key: const Key('loan-account'),
                icon: Icons.account_balance_wallet_outlined,
                label: _borrowed ? l.loanReceivedInto : l.loanPaidOutOf,
                value: _accountName ?? l.loanChooseAccount,
                errorText: _accountMissing && _accountId == null ? l.loanAccountRequired : null,
                onTap: () async {
                  final a = await showAccountSheet(context, ref, selectedId: _accountId);
                  if (a != null) setState(() { _accountId = a.id; _accountName = a.name; _accountMissing = false; });
                },
              ),
              const SizedBox(height: 12),
              PickerTile(
                icon: Icons.event_available_outlined,
                label: l.loanReleaseDate,
                value: dateText(_releaseDate!),
                onTap: () async {
                  final d = await _pick(_releaseDate!);
                  if (d != null) setState(() => _releaseDate = dateOnly(d));
                },
              ),
            ],
            if (adopting && scheduleLeft != null && accountOwes != null && (scheduleLeft - accountOwes).abs() > 100)
              Padding(
                padding: const EdgeInsets.only(top: 8),
                child: Text(
                  l.loanAdoptMismatch(fmt.withSymbol(scheduleLeft), fmt.withSymbol(accountOwes)),
                  key: const Key('loan-adopt-mismatch'),
                  style: TextStyle(color: mc.expense, fontSize: 12),
                ),
              ),
            const SizedBox(height: 8),
            if (!adopting) Text(l.loanAccountNote, style: TextStyle(color: mc.muted, fontSize: 12)),
            const SizedBox(height: 16),
            TextFormField(
              controller: _note,
              textCapitalization: TextCapitalization.sentences,
              decoration: InputDecoration(labelText: l.planNote, prefixIcon: const Icon(Icons.notes)),
            ),
            const SizedBox(height: 20),
            IconColorPicker(icon: _icon, color: _color, onIcon: (i) => setState(() => _icon = i), onColor: (c) => setState(() => _color = c)),
            const SizedBox(height: 24),
            FilledButton(key: const Key('loan-save'), onPressed: _save, child: Padding(padding: const EdgeInsets.all(12), child: Text(l.save))),
          ],
        ),
      ),
    );
  }
}
