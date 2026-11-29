import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/db/providers.dart';
import '../../core/db/repositories.dart';
import '../../core/db/tables.dart';
import '../../core/theme/app_theme.dart';
import '../../core/utils/category_icons.dart';
import '../../core/utils/money.dart';
import '../../core/widgets/money_text_field.dart';
import 'category_settings_screen.dart' show showCategorySheet;
import '../../l10n/app_localizations.dart';

/// The monthly budget: one overall amount and, optionally, an amount per expense category.
class BudgetSettingScreen extends ConsumerStatefulWidget {
  const BudgetSettingScreen({super.key});

  @override
  ConsumerState<BudgetSettingScreen> createState() =>
      _BudgetSettingScreenState();
}

class _BudgetSettingScreenState extends ConsumerState<BudgetSettingScreen> {
  final _formKey = GlobalKey<FormState>();
  final _overall = TextEditingController();
  final Map<int, TextEditingController> _byCategory = {};
  bool _loaded = false;
  bool _saving = false;

  @override
  void dispose() {
    _overall.dispose();
    for (final c in _byCategory.values) {
      c.dispose();
    }
    super.dispose();
  }

  String _plain(int minor) => MoneyFormatter(AppCurrency.php).plain(minor);

  TextEditingController _controllerFor(int categoryId) =>
      _byCategory.putIfAbsent(categoryId, () => TextEditingController());

  void _load(List<BudgetInfo> budgets) {
    _loaded = true;
    for (final b in budgets) {
      if (b.categoryId == null) {
        _overall.text = _plain(b.amount);
      } else {
        _controllerFor(b.categoryId!).text = _plain(b.amount);
      }
    }
  }

  /// Empty means "no budget". Returns null for invalid text (the validator reports it).
  int _amountOf(TextEditingController c) =>
      c.text.trim().isEmpty ? 0 : (parseMinor(c.text) ?? 0);

  String? _validate(String? v, AppLocalizations l) {
    if (v == null || v.trim().isEmpty) return null;
    final m = parseMinor(v);
    return (m == null || m < 0) ? l.invalidAmount : null;
  }

  Future<void> _save() async {
    if (!_formKey.currentState!.validate() || _saving) return;
    _saving = true;
    final l = AppLocalizations.of(context)!;
    final existing = {
      for (final c
          in ref.read(allCategoriesProvider).value ?? const <CategoryInfo>[])
        c.id,
    };
    final messenger = ScaffoldMessenger.of(context);
    final router = GoRouter.of(context);
    try {
      await ref
          .read(budgetRepoProvider)
          .replaceAll(
            overall: _amountOf(_overall),
            // Only categories that still exist (one may have been deleted from this screen).
            perCategory: {
              for (final e in _byCategory.entries)
                if (existing.contains(e.key)) e.key: _amountOf(e.value),
            },
          );
      messenger.showSnackBar(SnackBar(content: Text(l.budgetSaved)));
      router.pop();
    } finally {
      _saving = false;
    }
  }

  /// "Includes Dining, Groceries": what a category's budget also covers, or null with no subcategories.
  String? _coversText(
    AppLocalizations l,
    List<CategoryInfo> all,
    CategoryInfo c,
  ) {
    final subs = all
        .where((s) => s.parentId == c.id)
        .map((s) => s.name)
        .toList();
    return subs.isEmpty ? null : l.budgetCovers(subs.join(', '));
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context)!;
    final mc = Theme.of(context).extension<MoneyColors>()!;
    final symbol = ref.watchCurrency().symbol;
    final budgetsAsync = ref.watch(budgetsProvider);
    final allExpense = ref.watchCategories(TxType.expense);
    final categories = allExpense.where((c) => c.parentId == null).toList();
    if (!budgetsAsync.hasValue) {
      return Scaffold(
        appBar: AppBar(title: Text(l.budgetSetting)),
        body: const Center(child: CircularProgressIndicator()),
      );
    }
    if (!_loaded) _load(budgetsAsync.value!);

    return Scaffold(
      appBar: AppBar(
        title: Text(l.budgetSetting),
        actions: [
          IconButton(
            tooltip: l.addCategory,
            icon: const Icon(Icons.add),
            onPressed: () =>
                showCategorySheet(context, ref, type: TxType.expense),
          ),
        ],
      ),
      body: Form(
        key: _formKey,
        child: ListView(
          keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 32),
          children: [
            MoneyTextField(
              controller: _overall,
              decoration: InputDecoration(
                labelText: l.overallBudget,
                prefixText: '$symbol ',
                prefixIcon: const Icon(Icons.price_check_outlined),
              ),
              validator: (v) => _validate(v, l),
            ),
            const SizedBox(height: 8),
            Text(l.budgetHelp, style: TextStyle(color: mc.muted, fontSize: 12)),
            const SizedBox(height: 24),
            Text(
              l.categoryBudgets,
              style: Theme.of(context).textTheme.titleMedium,
            ),
            const SizedBox(height: 8),
            if (categories.isEmpty)
              Text(l.budgetNoCategories, style: TextStyle(color: mc.muted)),
            for (final c in categories)
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 6),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(
                      child: MoneyTextField(
                        controller: _controllerFor(c.id),
                        decoration: InputDecoration(
                          labelText: c.name,
                          helperText: _coversText(l, allExpense, c),
                          helperMaxLines: 2,
                          prefixText: '$symbol ',
                          prefixIcon: Icon(
                            categoryIcon(c.iconIndex),
                            color: Color(c.colorValue),
                          ),
                        ),
                        validator: (v) => _validate(v, l),
                      ),
                    ),
                    IconButton(
                      tooltip: l.editCategory,
                      icon: const Icon(Icons.edit_outlined),
                      onPressed: () => showCategorySheet(
                        context,
                        ref,
                        type: TxType.expense,
                        existing: c,
                      ),
                    ),
                  ],
                ),
              ),
            const SizedBox(height: 4),
            Align(
              alignment: Alignment.centerLeft,
              child: TextButton.icon(
                onPressed: () =>
                    showCategorySheet(context, ref, type: TxType.expense),
                icon: const Icon(Icons.add),
                label: Text(l.addCategory),
              ),
            ),
            const SizedBox(height: 20),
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
