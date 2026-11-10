import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';

import '../../core/db/providers.dart';
import '../../core/db/repositories.dart';
import '../../core/db/tables.dart';
import '../../core/theme/app_theme.dart';
import '../../core/widgets/money_input_formatter.dart';
import '../../core/utils/money.dart';
import '../../core/utils/period.dart';
import '../../core/utils/recurrence.dart';
import '../../l10n/app_localizations.dart';
import 'transaction_pickers.dart';

/// Add a transaction, edit one ([txId]), or add a copy of one ([copyFromId]).
class TransactionFormScreen extends ConsumerStatefulWidget {
  const TransactionFormScreen({super.key, this.txId, this.copyFromId});
  final int? txId;
  final int? copyFromId;

  @override
  ConsumerState<TransactionFormScreen> createState() => _TransactionFormScreenState();
}

class _TransactionFormScreenState extends ConsumerState<TransactionFormScreen> {
  final _formKey = GlobalKey<FormState>();
  final _amount = TextEditingController();
  final _fee = TextEditingController();
  final _note = TextEditingController();
  final _desc = TextEditingController();
  final _noteFocus = FocusNode();
  final _amountFocus = FocusNode();
  final _feeFocus = FocusNode();

  TxType _type = TxType.expense;
  DateTime _date = dateOnly(DateTime.now());
  int? _accountId, _toAccountId, _categoryId;
  int? _lastAccountId;
  final Set<int> _tagIds = {};
  List<String> _photos = [];
  RecurrenceDraft? _recurrence;
  TxDetail? _existing; // set when editing
  bool _bookmarked = false;
  bool _loading = false;
  bool _submitted = false;
  bool _saving = false;

  bool get _isEdit => widget.txId != null;

  @override
  void initState() {
    super.initState();
    _amountFocus.addListener(() => _tidyOnBlur(_amountFocus, _amount, allowZero: false));
    _amount.addListener(() => setState(() {})); // keeps the sub currency line in step with what is typed
    _feeFocus.addListener(() => _tidyOnBlur(_feeFocus, _fee, allowZero: true));
    final loadId = widget.txId ?? widget.copyFromId;
    if (loadId != null) {
      _loading = true;
      _load(loadId);
    } else {
      _loadLastAccount();
    }
  }

  @override
  void dispose() {
    for (final c in [_amount, _fee, _note, _desc]) {
      c.dispose();
    }
    _noteFocus.dispose();
    _amountFocus.dispose();
    _feeFocus.dispose();
    super.dispose();
  }

  /// When leaving a money field, show exactly what will be stored (e.g. "75" -> "75.00",
  /// "19.999" -> "19.99"). Invalid text is left alone so the validation message can explain it.
  void _tidyOnBlur(FocusNode node, TextEditingController ctrl, {required bool allowZero}) {
    if (node.hasFocus) return;
    final m = parseMinor(ctrl.text);
    if (m == null) return;
    if (m == 0 && allowZero) {
      ctrl.text = '';
    } else if (m > 0) {
      ctrl.text = _plain(m);
    }
  }

  Future<void> _loadLastAccount() async {
    final v = await ref.read(settingsRepoProvider).get(SettingKeys.lastAccountId);
    if (mounted) setState(() => _lastAccountId = int.tryParse(v ?? ''));
  }

  Future<void> _load(int id) async {
    final d = await ref.read(transactionRepoProvider).getDetail(id);
    if (!mounted) return;
    if (d == null) {
      context.pop();
      return;
    }
    final r = d.record;
    final isCopy = widget.copyFromId != null;
    setState(() {
      _type = r.type;
      _date = isCopy ? dateOnly(DateTime.now()) : dateOnly(r.date); // a copy is dated today
      _accountId = r.accountId;
      _toAccountId = r.toAccountId;
      // Copy-Paste Settings decide what a copy brings along; editing always shows everything.
      final settings = ref.read(settingsMapProvider).value;
      bool keep(String key) => !isCopy || flagOf(settings, key);
      _categoryId = keep(SettingKeys.copyCategory) ? r.categoryId : null;
      _amount.text = keep(SettingKeys.copyAmount) ? _plain(r.amount) : '';
      _fee.text = r.feeMinor > 0 && keep(SettingKeys.copyAmount) ? _plain(r.feeMinor) : '';
      _note.text = keep(SettingKeys.copyNote) ? (r.note ?? '') : '';
      _desc.text = keep(SettingKeys.copyDescription) ? (r.description ?? '') : '';
      if (keep(SettingKeys.copyTags)) _tagIds.addAll(d.tagIds);
      _bookmarked = !isCopy && r.bookmarked;
      if (!isCopy) {
        _photos = [...d.photoPaths]; // photos are not copied
        _existing = d;
      }
      _loading = false;
    });
  }

  String _plain(int minor) => MoneyFormatter(AppCurrency.php).plain(minor); // with thousands separators, as the field shows them

  int? _resolvedAccount(List<AccountInfo> accounts) {
    if (_accountId != null) return _accountId;
    final visible = accounts.where((a) => !a.hidden).toList();
    if (visible.any((a) => a.id == _lastAccountId)) return _lastAccountId;
    return visible.isEmpty ? null : visible.first.id;
  }

  void _setType(TxType t) {
    if (t == _type) return;
    setState(() {
      _type = t;
      final cat = (ref.read(allCategoriesProvider).value ?? const <CategoryInfo>[]).where((c) => c.id == _categoryId).firstOrNull;
      if (t == TxType.transfer || (cat != null && cat.type != t)) _categoryId = null;
      if (t != TxType.transfer) {
        _toAccountId = null;
        _fee.clear();
      }
    });
  }

  Color _typeColor(MoneyColors mc) => switch (_type) {
        TxType.income => mc.income,
        TxType.expense => mc.expense,
        TxType.transfer => Theme.of(context).colorScheme.primary,
      };

  Future<void> _pickDate() async {
    final d = await showDatePicker(
      context: context,
      initialDate: _date,
      firstDate: DateTime(2000),
      lastDate: DateTime(DateTime.now().year + 10),
    );
    if (d != null) setState(() => _date = dateOnly(d));
  }

  /// Picking a remembered note pre-fills the amount and category from the last time it was used.
  void _applyNote(String note) {
    final txs = ref.read(allTransactionsProvider).value ?? const <TxRecord>[];
    final last = txs.reversed.where((t) => t.note == note && t.type == _type).firstOrNull;
    if (last == null) return;
    setState(() {
      if (_amount.text.trim().isEmpty) _amount.text = _plain(last.amount);
      if (_categoryId == null && _type != TxType.transfer) {
        final exists = (ref.read(allCategoriesProvider).value ?? const <CategoryInfo>[]).any((c) => c.id == last.categoryId);
        if (exists) _categoryId = last.categoryId;
      }
    });
  }

  Iterable<String> _suggestions(String query) {
    final q = query.trim().toLowerCase();
    if (q.isEmpty) return const [];
    final seen = <String>{};
    final out = <String>[];
    for (final t in (ref.read(allTransactionsProvider).value ?? const <TxRecord>[]).reversed) {
      final n = t.note?.trim();
      if (n == null || n.isEmpty || n.toLowerCase() == q || !n.toLowerCase().contains(q)) continue;
      if (seen.add(n.toLowerCase())) out.add(n);
      if (out.length == 5) break;
    }
    return out;
  }

  Future<void> _save(List<AccountInfo> accounts) async {
    setState(() => _submitted = true);
    final valid = _formKey.currentState!.validate();
    final accountId = _resolvedAccount(accounts);
    final isTransfer = _type == TxType.transfer;
    if (!valid || accountId == null || (isTransfer && (_toAccountId == null || _toAccountId == accountId))) return;
    if (_saving) return;
    _saving = true;
    try {
      final note = _note.text.trim();
      final desc = _desc.text.trim();
      final draft = TxDraft(
        type: _type,
        date: _date,
        amount: parseMinor(_amount.text)!,
        accountId: accountId,
        toAccountId: isTransfer ? _toAccountId : null,
        categoryId: isTransfer ? null : _categoryId,
        feeMinor: isTransfer ? (parseMinor(_fee.text) ?? 0) : 0,
        note: note.isEmpty ? null : note,
        description: desc.isEmpty ? null : desc,
        tagIds: _tagIds.toList(),
        photoPaths: _photos,
        recurrence: _recurrence,
      );
      final repo = ref.read(transactionRepoProvider);
      if (_isEdit) {
        await repo.update(widget.txId!, draft);
      } else {
        await repo.add(draft);
      }
      await ref.read(settingsRepoProvider).set(SettingKeys.lastAccountId, '$accountId');
      if (mounted) context.pop();
    } finally {
      _saving = false;
    }
  }

  Future<void> _delete() async {
    final l = AppLocalizations.of(context)!;
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(l.deleteTxTitle),
        content: Text(l.deleteTxBody),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: Text(l.cancel)),
          TextButton(onPressed: () => Navigator.pop(ctx, true), child: Text(l.delete, style: const TextStyle(color: AppColors.expenseRed))),
        ],
      ),
    );
    if (ok != true) return;
    await ref.read(transactionRepoProvider).delete(widget.txId!);
    if (mounted) context.pop();
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context)!;
    final mc = Theme.of(context).extension<MoneyColors>()!;
    final accounts = ref.watch(accountsProvider).value ?? const <AccountInfo>[];
    // The account picker also needs the groups; watch them here so they are loaded when the sheet opens.
    final accountsLoaded = ref.watch(accountsProvider).hasValue && ref.watch(groupsProvider).hasValue;
    final typeColor = _typeColor(mc);
    final locale = Localizations.localeOf(context).toString();

    final appBar = AppBar(
      title: Text(_isEdit ? l.editTransaction : l.newTransaction),
      actions: _isEdit
          ? [
              IconButton(
                tooltip: _bookmarked ? l.removeBookmark : l.bookmark,
                icon: Icon(_bookmarked ? Icons.star : Icons.star_border, color: _bookmarked ? AppColors.chart[3] : null),
                onPressed: () async {
                  await ref.read(transactionRepoProvider).setBookmarked(widget.txId!, !_bookmarked);
                  if (mounted) setState(() => _bookmarked = !_bookmarked);
                },
              ),
              IconButton(
                tooltip: l.copy,
                icon: const Icon(Icons.copy_outlined),
                onPressed: () => context.pushReplacement('/transactions/new?copy=${widget.txId}'),
              ),
              IconButton(tooltip: l.delete, icon: const Icon(Icons.delete_outline), onPressed: _delete),
            ]
          : null,
    );

    if (_loading || !accountsLoaded) {
      return Scaffold(appBar: appBar, body: const Center(child: CircularProgressIndicator()));
    }
    if (accounts.isEmpty) {
      return Scaffold(
        appBar: appBar,
        body: Center(
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Column(mainAxisSize: MainAxisSize.min, children: [
              Text(l.noAccountsYet, textAlign: TextAlign.center),
              const SizedBox(height: 16),
              FilledButton(onPressed: () => context.push('/accounts/add'), child: Text(l.addAccount)),
            ]),
          ),
        ),
      );
    }

    final accountId = _resolvedAccount(accounts);
    AccountInfo? acct(int? id) => accounts.where((a) => a.id == id).firstOrNull;
    final categories = ref.watch(allCategoriesProvider).value ?? const <CategoryInfo>[];
    final category = categories.where((c) => c.id == _categoryId).firstOrNull;
    final parent = category?.parentId == null ? null : categories.where((c) => c.id == category!.parentId).firstOrNull;
    final categoryLabel = category == null ? l.noCategory : (parent == null ? category.name : '${parent.name} › ${category.name}');
    final isTransfer = _type == TxType.transfer;
    final tags = ref.watch(tagsProvider).value ?? const <TagInfo>[];
    final hasRule = _existing?.record.recurringRuleId != null;
    final subCurrency = ref.watchSubCurrency();
    final typed = parseMinor(_amount.text);
    final convertedAmount = (subCurrency == null || typed == null || typed <= 0) ? null : ref.watchConverter().convert(typed, ref.watchCurrency(), subCurrency);
    const decimal = TextInputType.numberWithOptions(decimal: true);
    const moneyChars = MoneyInputFormatter();

    return Scaffold(
      appBar: appBar,
      body: Form(
        key: _formKey,
        child: ListView(keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag, padding: const EdgeInsets.fromLTRB(16, 4, 16, 32), children: [
          SegmentedButton<TxType>(
            showSelectedIcon: false,
            style: SegmentedButton.styleFrom(
              selectedBackgroundColor: typeColor.withValues(alpha: 0.2),
              selectedForegroundColor: typeColor,
            ),
            segments: [
              ButtonSegment(value: TxType.income, label: Text(l.typeIncome)),
              ButtonSegment(value: TxType.expense, label: Text(l.typeExpense)),
              ButtonSegment(value: TxType.transfer, label: Text(l.typeTransfer)),
            ],
            selected: {_type},
            onSelectionChanged: (s) => _setType(s.first),
          ),
          const SizedBox(height: 16),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
            decoration: BoxDecoration(color: Theme.of(context).colorScheme.surfaceContainer, borderRadius: BorderRadius.circular(16)),
            child: TextFormField(
              controller: _amount,
              focusNode: _amountFocus,
              autofocus: !_isEdit,
              keyboardType: decimal,
              inputFormatters: [moneyChars],
              textAlign: TextAlign.center,
              style: TextStyle(fontSize: 38, fontWeight: FontWeight.w700, color: typeColor),
              decoration: InputDecoration(
                labelText: l.amount,
                hintText: '0.00',
                hintStyle: TextStyle(fontSize: 38, fontWeight: FontWeight.w700, color: AppColors.muted.withValues(alpha: 0.4)),
                floatingLabelBehavior: FloatingLabelBehavior.always, // the currency symbol and 0.00 show before anything is typed
                prefixText: '${ref.watchCurrency().symbol} ',
                prefixStyle: TextStyle(fontSize: 38, fontWeight: FontWeight.w700, color: typeColor),
                border: InputBorder.none,
                filled: false,
                floatingLabelAlignment: FloatingLabelAlignment.center,
              ),
              validator: (v) {
                final m = parseMinor(v ?? '');
                return (m == null || m <= 0) ? l.amountRequired : null;
              },
            ),
          ),
          if (subCurrency != null && convertedAmount != null)
            Padding(
              padding: const EdgeInsets.only(top: 6),
              child: Center(child: Text(l.approx(MoneyFormatter(subCurrency).withSymbol(convertedAmount)), style: const TextStyle(color: AppColors.muted, fontSize: 13))),
            ),
          const SizedBox(height: 12),
          _FieldTile(
            icon: Icons.event_outlined,
            label: l.date,
            value: DateFormat.yMMMEd(locale).format(_date),
            onTap: _pickDate,
          ),
          if (!isTransfer) ...[
            _FieldTile(
              icon: Icons.account_balance_wallet_outlined,
              label: l.account,
              value: acct(accountId)?.name ?? l.selectAccount,
              error: _submitted && accountId == null ? l.accountRequired : null,
              onTap: () async {
                final a = await showAccountSheet(context, ref, selectedId: accountId);
                if (a != null) setState(() => _accountId = a.id);
              },
            ),
            _FieldTile(
              icon: Icons.sell_outlined,
              label: l.category,
              value: categoryLabel,
              dimValue: category == null,
              onTap: () async {
                final c = await showCategorySheetPicker(context, ref, type: _type, selectedId: _categoryId);
                if (c != null) setState(() => _categoryId = c.id);
              },
            ),
          ] else ...[
            _FieldTile(
              icon: Icons.call_made,
              label: l.fromAccount,
              value: acct(accountId)?.name ?? l.selectAccount,
              onTap: () async {
                final a = await showAccountSheet(context, ref, selectedId: accountId);
                if (a != null) setState(() => _accountId = a.id);
              },
            ),
            Center(
              child: IconButton(
                tooltip: l.swapAccounts,
                icon: const Icon(Icons.swap_vert),
                onPressed: () => setState(() {
                  final from = accountId;
                  _accountId = _toAccountId;
                  _toAccountId = from;
                }),
              ),
            ),
            _FieldTile(
              icon: Icons.call_received,
              label: l.toAccount,
              value: acct(_toAccountId)?.name ?? l.selectAccount,
              dimValue: _toAccountId == null,
              error: !_submitted
                  ? null
                  : _toAccountId == null
                      ? l.accountRequired
                      : (_toAccountId == accountId ? l.sameAccountError : null),
              onTap: () async {
                final a = await showAccountSheet(context, ref, selectedId: _toAccountId, excludeId: accountId);
                if (a != null) setState(() => _toAccountId = a.id);
              },
            ),
            const SizedBox(height: 4),
            TextFormField(
              controller: _fee,
              focusNode: _feeFocus,
              keyboardType: decimal,
              inputFormatters: [moneyChars],
              decoration: InputDecoration(labelText: l.fee, helperText: l.feeHelper, prefixIcon: const Icon(Icons.receipt_long_outlined)),
              validator: (v) {
                if (v == null || v.trim().isEmpty) return null;
                final m = parseMinor(v);
                return (m == null || m < 0) ? l.invalidAmount : null;
              },
            ),
            const SizedBox(height: 8),
          ],
          LayoutBuilder(
            builder: (context, box) => RawAutocomplete<String>(
              textEditingController: _note,
              focusNode: _noteFocus,
              optionsBuilder: (v) => _suggestions(v.text),
              onSelected: _applyNote,
              fieldViewBuilder: (context, ctrl, focus, onSubmit) => TextField(
                controller: ctrl,
                focusNode: focus,
                textCapitalization: TextCapitalization.sentences,
                decoration: InputDecoration(labelText: l.note, prefixIcon: const Icon(Icons.notes_outlined)),
              ),
              optionsViewBuilder: (context, onSelected, options) => Align(
                alignment: Alignment.topLeft,
                child: Material(
                  elevation: 4,
                  borderRadius: BorderRadius.circular(12),
                  color: AppColors.surfaceHigh,
                  child: SizedBox(
                    width: box.maxWidth,
                    child: ListView(
                      padding: EdgeInsets.zero,
                      shrinkWrap: true,
                      children: [for (final o in options) ListTile(dense: true, leading: const Icon(Icons.history, size: 18), title: Text(o), onTap: () => onSelected(o))],
                    ),
                  ),
                ),
              ),
            ),
          ),
          const SizedBox(height: 24),
          Text(l.moreDetails, style: const TextStyle(color: AppColors.muted, fontSize: 12)),
          const SizedBox(height: 8),
          Wrap(spacing: 8, runSpacing: 4, crossAxisAlignment: WrapCrossAlignment.center, children: [
            for (final t in tags.where((t) => _tagIds.contains(t.id)))
              InputChip(label: Text(t.name), onDeleted: () => setState(() => _tagIds.remove(t.id))),
            ActionChip(
              avatar: const Icon(Icons.add, size: 16),
              label: Text(l.addTag),
              onPressed: () async {
                final chosen = await showTagSheet(context, selected: _tagIds);
                if (chosen != null) {
                  setState(() {
                    _tagIds
                      ..clear()
                      ..addAll(chosen);
                  });
                }
              },
            ),
          ]),
          const SizedBox(height: 12),
          TextField(
            controller: _desc,
            minLines: 2,
            maxLines: 5,
            textCapitalization: TextCapitalization.sentences,
            decoration: InputDecoration(labelText: l.descriptionHint, alignLabelWithHint: true),
          ),
          const SizedBox(height: 12),
          Wrap(spacing: 12, runSpacing: 12, children: [
            for (final p in _photos)
              PhotoThumb(relativePath: p, onRemove: () => setState(() => _photos = _photos.where((x) => x != p).toList())),
            Tooltip(
              message: l.attachPhoto,
              child: InkWell(
                borderRadius: BorderRadius.circular(10),
                onTap: () async {
                  final path = await pickPhoto(context, ref);
                  if (path != null && mounted) setState(() => _photos = [..._photos, path]);
                },
                child: Container(
                  width: 64,
                  height: 64,
                  decoration: BoxDecoration(color: AppColors.surfaceHigh, borderRadius: BorderRadius.circular(10)),
                  child: const Icon(Icons.add_a_photo_outlined, color: AppColors.muted),
                ),
              ),
            ),
          ]),
          const SizedBox(height: 12),
          _FieldTile(
            icon: Icons.repeat,
            label: l.repeatInstall,
            value: hasRule
                ? _ruleSummary(l, _existing!.frequency!, _existing!.installmentsTotal)
                : (_recurrence == null ? l.repeatNone : _ruleSummary(l, _recurrence!.frequency, _recurrence!.installments)),
            dimValue: !hasRule && _recurrence == null,
            helper: hasRule ? l.repeatLocked : null,
            onTap: hasRule
                ? null
                : () async {
                    final c = await showRecurrenceSheet(context, current: _recurrence);
                    if (c != null) setState(() => _recurrence = c.draft);
                  },
          ),
          const SizedBox(height: 20),
          FilledButton(
            style: FilledButton.styleFrom(backgroundColor: typeColor, foregroundColor: Colors.black87, padding: const EdgeInsets.all(16)),
            onPressed: () => _save(accounts),
            child: Text(l.save),
          ),
        ]),
      ),
    );
  }

  String _ruleSummary(AppLocalizations l, Frequency f, int? installments) {
    final label = frequencyLabel(l, f).toLowerCase();
    return installments == null ? l.repeatSummaryRepeat(label) : l.repeatSummaryInstallment(installments, label);
  }
}

class _FieldTile extends StatelessWidget {
  const _FieldTile({required this.icon, required this.label, required this.value, this.onTap, this.error, this.helper, this.dimValue = false});
  final IconData icon;
  final String label, value;
  final VoidCallback? onTap;
  final String? error, helper;
  final bool dimValue;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Material(
        color: Theme.of(context).colorScheme.surfaceContainer,
        borderRadius: BorderRadius.circular(14),
        child: InkWell(
          borderRadius: BorderRadius.circular(14),
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Row(children: [
                Icon(icon, color: AppColors.muted, size: 22),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    Text(label, style: const TextStyle(color: AppColors.muted, fontSize: 12)),
                    const SizedBox(height: 2),
                    Text(value, style: TextStyle(fontSize: 16, color: dimValue ? AppColors.muted : null)),
                  ]),
                ),
                if (onTap != null) const Icon(Icons.chevron_right, color: AppColors.muted),
              ]),
              if (helper != null) Padding(padding: const EdgeInsets.only(top: 6), child: Text(helper!, style: const TextStyle(color: AppColors.muted, fontSize: 12))),
              if (error != null) Padding(padding: const EdgeInsets.only(top: 6), child: Text(error!, style: const TextStyle(color: AppColors.expenseRed, fontSize: 12))),
            ]),
          ),
        ),
      ),
    );
  }
}
