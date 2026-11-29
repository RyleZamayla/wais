import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/db/providers.dart';
import '../../core/db/repositories.dart';
import '../../core/db/tables.dart';
import '../../core/theme/app_theme.dart';
import '../../core/utils/category_icons.dart';
import '../../core/utils/event_budget.dart';
import '../../core/utils/money.dart';
import '../../core/utils/period.dart';
import '../../core/widgets/money_text_field.dart';
import '../../l10n/app_localizations.dart';
import '../transactions/transaction_pickers.dart';
import '../transactions/transaction_widgets.dart';
import 'event_widgets.dart';

/// One event: its dates, how the budget is going, the budget items and the spending linked to it.
class EventDetailScreen extends ConsumerWidget {
  const EventDetailScreen({super.key, required this.eventId});
  final int eventId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = AppLocalizations.of(context)!;
    final fmt = ref.watchMoney();
    final mc = Theme.of(context).extension<MoneyColors>()!;
    final scheme = Theme.of(context).colorScheme;
    final eventsAsync = ref.watch(eventsProvider);
    final event = (eventsAsync.value ?? const <EventInfo>[])
        .where((e) => e.id == eventId)
        .firstOrNull;
    if (event == null) {
      return Scaffold(
        appBar: AppBar(title: Text(l.eventsTitle)),
        body: eventsAsync.hasValue
            ? const SizedBox()
            : const Center(child: CircularProgressIndicator()),
      );
    }
    final categories = {
      for (final c
          in ref.watch(allCategoriesProvider).value ?? const <CategoryInfo>[])
        c.id: c,
    };
    final p = computeEventProgress(
      event: event,
      items: ref.watch(eventItemsProvider).value ?? const <EventItemInfo>[],
      allTxs: ref.watch(allTransactionsProvider).value ?? const <TxRecord>[],
      categories: categories,
    );
    final color = Color(event.colorValue);
    final days = daysBetween(event.startDate, event.endDate) + 1;

    Widget sectionTitle(String text) => Padding(
      padding: const EdgeInsets.fromLTRB(16, 20, 16, 4),
      child: Text(text, style: TextStyle(color: mc.muted, fontSize: 12)),
    );

    Widget itemRow(EventItemProgress r) {
      final cat = categories[r.item.categoryId];
      final itemColor = cat == null ? color : Color(cat.colorValue);
      return InkWell(
        onTap: () =>
            showEventItemDialog(context, ref, eventId: eventId, item: r.item),
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 10, 16, 10),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  if (cat != null) ...[
                    Icon(
                      categoryIcon(cat.iconIndex),
                      size: 20,
                      color: itemColor,
                    ),
                    const SizedBox(width: 8),
                  ],
                  // The name gets the whole row, so a long category name wraps by words.
                  Expanded(
                    child: Text(
                      r.item.name,
                      style: const TextStyle(fontSize: 16),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              EventBar(fraction: r.fraction, over: r.isOver, color: itemColor),
              const SizedBox(height: 6),
              // Spent and remaining sit on top of each other, so amounts never squeeze the name.
              Text(
                l.eventSpentOfBudget(
                  fmt.withSymbol(r.spent),
                  fmt.withSymbol(r.item.amount),
                ),
                style: TextStyle(
                  color: r.isOver ? mc.expense : mc.muted,
                  fontSize: 13,
                ),
              ),
              const SizedBox(height: 2),
              Text(
                r.isOver
                    ? '${l.budgetOver} ${fmt.withSymbol(-r.remaining)}'
                    : '${l.budgetRemaining} ${fmt.withSymbol(r.remaining)}',
                style: TextStyle(
                  fontSize: 12,
                  color: r.isOver ? mc.expense : mc.muted,
                ),
              ),
            ],
          ),
        ),
      );
    }

    // The transactions of one block, set in from the left with a line in the category's colour.
    Widget txBlock(List<TxRecord> txs, Color lineColor) => Container(
      margin: const EdgeInsets.only(left: 28),
      decoration: BoxDecoration(
        border: Border(left: BorderSide(color: lineColor.withValues(alpha: 0.5), width: 2)),
      ),
      child: Column(
        children: [
          for (final t in txs) TransactionTile(tx: t, showDate: true, showChevron: true),
        ],
      ),
    );

    Widget subHeader(EventSpendSub g, Color parentColor) => Padding(
      padding: const EdgeInsets.fromLTRB(28, 6, 16, 0),
      child: Row(
        children: [
          Icon(Icons.subdirectory_arrow_right, size: 18, color: parentColor.withValues(alpha: 0.8)),
          const SizedBox(width: 6),
          Expanded(child: Text(g.category.name, style: const TextStyle(fontSize: 14))),
          Text(fmt.withSymbol(g.spent), style: TextStyle(color: mc.muted, fontSize: 13)),
        ],
      ),
    );

    // A category (or "uncategorized") with spending but no budget item: just its name and total.
    Widget plainHeader(EventSpendGroup g) {
      final cat = g.category;
      final lineColor = cat == null ? mc.muted : Color(cat.colorValue);
      return Padding(
        padding: const EdgeInsets.fromLTRB(16, 14, 16, 4),
        child: Row(
          children: [
            Icon(cat == null ? Icons.help_outline : categoryIcon(cat.iconIndex), size: 20, color: lineColor),
            const SizedBox(width: 8),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(cat?.name ?? l.eventUncategorized, style: const TextStyle(fontSize: 16)),
                  if (cat != null) Text(l.eventNoBudgetSet, style: TextStyle(color: mc.muted, fontSize: 12)),
                ],
              ),
            ),
            Text(fmt.withSymbol(g.spent), style: TextStyle(color: mc.expense, fontWeight: FontWeight.w600)),
          ],
        ),
      );
    }

    Widget spendGroup(EventSpendGroup g) {
      final cat = g.category;
      final lineColor = cat == null ? mc.muted : Color(cat.colorValue);
      return Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          g.item != null ? itemRow(g.item!) : plainHeader(g),
          if (g.direct.isNotEmpty) txBlock(g.direct, lineColor),
          for (final sg in g.subs) ...[subHeader(sg, lineColor), txBlock(sg.txs, lineColor)],
        ],
      );
    }

    final spendGroups = groupEventSpending(p, categories);

    return Scaffold(
      appBar: AppBar(
        title: Text(event.name),
        actions: [
          IconButton(
            key: const Key('event-finish'),
            tooltip: event.finished ? l.eventReopen : l.eventMarkFinished,
            icon: Icon(event.finished ? Icons.replay : Icons.check_circle_outline),
            onPressed: () async {
              final messenger = ScaffoldMessenger.of(context);
              await ref.read(eventRepoProvider).setFinished(eventId, !event.finished);
              messenger.showSnackBar(SnackBar(content: Text(event.finished ? l.eventReopened : l.eventMarkedFinished)));
            },
          ),
          IconButton(
            tooltip: l.editEvent,
            icon: const Icon(Icons.edit_outlined),
            onPressed: () => context.push('/events/$eventId/edit'),
          ),
          IconButton(
            tooltip: l.eventDeleteTitle,
            icon: const Icon(Icons.delete_outline),
            onPressed: () =>
                showEventDeleteSheet(context, ref, event, p.txs.length),
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton(
        tooltip: l.add,
        onPressed: () => showEventAddSheet(context, ref, eventId),
        child: const Icon(Icons.add),
      ),
      body: ListView(
        padding: const EdgeInsets.only(bottom: 110),
        children: [
          Container(
            margin: const EdgeInsets.fromLTRB(16, 8, 16, 0),
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: scheme.surfaceContainer,
              borderRadius: BorderRadius.circular(16),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    EventAvatar(
                      iconIndex: event.iconIndex,
                      colorValue: event.colorValue,
                      radius: 22,
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            eventDatesLabel(context, event),
                            style: const TextStyle(fontSize: 15),
                          ),
                          Text(
                            l.eventOnDays(days),
                            style: TextStyle(color: mc.muted, fontSize: 12),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
                if (event.excludeFromMonthly)
                  Padding(
                    padding: const EdgeInsets.only(top: 10),
                    child: Row(
                      children: [
                        Icon(
                          Icons.visibility_off_outlined,
                          size: 16,
                          color: mc.muted,
                        ),
                        const SizedBox(width: 6),
                        Expanded(
                          child: Text(
                            l.eventExcludedBadge,
                            style: TextStyle(color: mc.muted, fontSize: 12),
                          ),
                        ),
                      ],
                    ),
                  ),
                const SizedBox(height: 16),
                Text(
                  p.isOver ? l.budgetOver : l.budgetRemaining,
                  style: TextStyle(color: mc.muted, fontSize: 12),
                ),
                Text(
                  fmt.withSymbol(p.isOver ? -p.remaining : p.remaining),
                  style: TextStyle(
                    fontSize: 28,
                    fontWeight: FontWeight.w700,
                    color: p.isOver ? mc.expense : null,
                  ),
                ),
                const SizedBox(height: 10),
                EventBar(fraction: p.fraction, over: p.isOver, color: color),
                const SizedBox(height: 6),
                Text(
                  l.eventSpentOfBudget(
                    fmt.withSymbol(p.spent),
                    fmt.withSymbol(p.budget),
                  ),
                  style: TextStyle(color: mc.muted, fontSize: 13),
                ),
              ],
            ),
          ),
          sectionTitle(l.eventBudgetAndSpending),
          if (p.items.isEmpty)
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 4, 16, 4),
              child: Text(l.eventNoItems, style: TextStyle(color: mc.muted)),
            ),
          for (final g in spendGroups) spendGroup(g),
          if (p.txs.isEmpty && p.items.isNotEmpty) EmptyNote(l.eventNoTransactions),
        ],
      ),
    );
  }
}

/// What the + button on an event offers: a budget item, or an expense for the event.
Future<void> showEventAddSheet(
  BuildContext context,
  WidgetRef ref,
  int eventId,
) {
  final l = AppLocalizations.of(context)!;
  return showModalBottomSheet<void>(
    context: context,
    showDragHandle: true,
    builder: (ctx) => SafeArea(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          ListTile(
            key: const Key('event-add-item'),
            leading: const Icon(Icons.checklist_outlined),
            title: Text(l.eventAddItem),
            onTap: () {
              Navigator.pop(ctx);
              showEventItemDialog(context, ref, eventId: eventId);
            },
          ),
          ListTile(
            key: const Key('event-add-expense'),
            leading: const Icon(Icons.receipt_long_outlined),
            title: Text(l.eventAddExpense),
            onTap: () {
              final router = GoRouter.of(context);
              Navigator.pop(ctx);
              router.push('/transactions/new?event=$eventId');
            },
          ),
        ],
      ),
    ),
  );
}

/// Add a budget item, or edit one ([item]). Editing also offers to delete it.
Future<void> showEventItemDialog(
  BuildContext context,
  WidgetRef ref, {
  required int eventId,
  EventItemInfo? item,
}) => showDialog<void>(
  context: context,
  builder: (_) => _ItemDialog(eventId: eventId, item: item),
);

/// Owns its text fields, so they live exactly as long as the dialog does (including its fade-out).
class _ItemDialog extends ConsumerStatefulWidget {
  const _ItemDialog({required this.eventId, this.item});
  final int eventId;
  final EventItemInfo? item;

  @override
  ConsumerState<_ItemDialog> createState() => _ItemDialogState();
}

class _ItemDialogState extends ConsumerState<_ItemDialog> {
  final _formKey = GlobalKey<FormState>();
  late int? _categoryId = widget.item?.categoryId;
  late final _amount = TextEditingController(
    text: widget.item == null
        ? ''
        : MoneyFormatter(AppCurrency.php).plain(widget.item!.amount),
  );
  bool _submitted = false;

  @override
  void dispose() {
    _amount.dispose();
    super.dispose();
  }

  /// Another item of this event already stands for [categoryId].
  bool _taken(int categoryId) {
    final items = ref.read(eventItemsProvider).value ?? const <EventItemInfo>[];
    return items.any(
      (i) =>
          i.eventId == widget.eventId &&
          i.id != widget.item?.id &&
          i.categoryId == categoryId,
    );
  }

  Future<void> _save() async {
    setState(() => _submitted = true);
    final categoryId = _categoryId;
    if (!_formKey.currentState!.validate() ||
        categoryId == null ||
        _taken(categoryId)) {
      return;
    }
    final category =
        (ref.read(allCategoriesProvider).value ?? const <CategoryInfo>[])
            .where((c) => c.id == categoryId)
            .firstOrNull;
    // The item is named after its category, so it still reads well if the category is deleted later.
    await ref
        .read(eventRepoProvider)
        .saveItem(
          widget.eventId,
          itemId: widget.item?.id,
          name: category?.name ?? widget.item?.name ?? '',
          amount: parseMinor(_amount.text)!,
          categoryId: categoryId,
        );
    if (mounted) Navigator.pop(context);
  }

  Future<void> _delete() async {
    final l = AppLocalizations.of(context)!;
    final ok = await showDialog<bool>(
      context: context,
      builder: (c2) => AlertDialog(
        title: Text(l.eventDeleteItemTitle),
        content: Text(l.eventDeleteItemBody),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(c2, false),
            child: Text(l.cancel),
          ),
          TextButton(
            onPressed: () => Navigator.pop(c2, true),
            child: Text(
              l.delete,
              style: TextStyle(color: context.mc.expense),
            ),
          ),
        ],
      ),
    );
    if (ok != true || !mounted) return;
    await ref.read(eventRepoProvider).deleteItem(widget.item!.id);
    if (mounted) Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context)!;
    final symbol = ref.watchCurrency().symbol;
    final category =
        (ref.watch(allCategoriesProvider).value ?? const <CategoryInfo>[])
            .where((c) => c.id == _categoryId)
            .firstOrNull;
    final categoryError = !_submitted
        ? null
        : _categoryId == null
        ? l.eventItemCategoryRequired
        : (_taken(_categoryId!) ? l.eventItemCategoryTaken : null);
    // An old item whose category was deleted keeps its name until a category is chosen for it.
    final shown =
        category?.name ??
        (widget.item != null && _categoryId == null ? widget.item!.name : null);
    return AlertDialog(
      title: Text(widget.item == null ? l.eventAddItem : l.eventEditItem),
      content: Form(
        key: _formKey,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            InkWell(
              key: const Key('event-item-category'),
              borderRadius: BorderRadius.circular(8),
              onTap: () async {
                final c = await showCategorySheetPicker(
                  context,
                  ref,
                  type: TxType.expense,
                  selectedId: _categoryId,
                );
                if (c != null && c.id != null) {
                  setState(() => _categoryId = c.id);
                }
              },
              child: InputDecorator(
                decoration: InputDecoration(
                  labelText: l.eventItemCategory,
                  helperText: category == null
                      ? null
                      : l.eventItemCategoryHelp,
                  helperMaxLines: 2,
                  errorText: categoryError,
                  prefixIcon: Icon(
                    category == null
                        ? Icons.sell_outlined
                        : categoryIcon(category.iconIndex),
                    color: category == null
                        ? null
                        : Color(category.colorValue),
                  ),
                  suffixIcon: const Icon(Icons.chevron_right),
                ),
                child: Text(
                  shown ?? l.eventItemCategoryPick,
                  style: TextStyle(
                    color: shown == null ? context.mc.muted : null,
                  ),
                ),
              ),
            ),
            const SizedBox(height: 12),
            MoneyTextField(
              controller: _amount,
              decoration: InputDecoration(
                labelText: l.eventItemAmount,
                prefixText: '$symbol ',
              ),
              validator: (v) {
                final m = parseMinor(v ?? '');
                return (m == null || m <= 0) ? l.invalidAmount : null;
              },
            ),
          ],
        ),
      ),
      actions: [
        if (widget.item != null)
          TextButton(
            onPressed: _delete,
            child: Text(
              l.delete,
              style: TextStyle(color: context.mc.expense),
            ),
          ),
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: Text(l.cancel),
        ),
        FilledButton(onPressed: _save, child: Text(l.save)),
      ],
    );
  }
}

/// The three ways to delete: the event only, the event with its transactions, or just the
/// transactions. The last two ask once more because they cannot be undone.
Future<void> showEventDeleteSheet(
  BuildContext context,
  WidgetRef ref,
  EventInfo event,
  int txCount,
) async {
  final l = AppLocalizations.of(context)!;
  final choice = await showModalBottomSheet<EventDeleteChoice>(
    context: context,
    isScrollControlled: true,
    showDragHandle: true,
    builder: (ctx) => SafeArea(
      child: ListView(
        shrinkWrap: true,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  l.eventDeleteTitle,
                  style: Theme.of(ctx).textTheme.titleMedium,
                ),
                const SizedBox(height: 4),
                Text(
                  l.eventDeleteChoose(txCount),
                  style: TextStyle(color: context.mc.muted, fontSize: 13),
                ),
              ],
            ),
          ),
          ListTile(
            key: const Key('event-delete-keep'),
            leading: const Icon(Icons.event_busy_outlined),
            title: Text(l.eventDeleteKeep),
            subtitle: Text(l.eventDeleteKeepHelp),
            onTap: () => Navigator.pop(ctx, EventDeleteChoice.eventOnly),
          ),
          ListTile(
            key: const Key('event-delete-transactions-only'),
            leading: Icon(
              Icons.receipt_long_outlined,
              color: context.mc.expense,
            ),
            title: Text(
              l.eventDeleteTxsOnly,
              style: TextStyle(color: context.mc.expense),
            ),
            subtitle: Text(l.eventDeleteTxsOnlyHelp),
            onTap: () => Navigator.pop(ctx, EventDeleteChoice.transactionsOnly),
          ),
          ListTile(
            key: const Key('event-delete-all'),
            leading: Icon(
              Icons.delete_forever_outlined,
              color: context.mc.expense,
            ),
            title: Text(
              l.eventDeleteAll,
              style: TextStyle(color: context.mc.expense),
            ),
            subtitle: Text(l.eventDeleteAllHelp),
            onTap: () =>
                Navigator.pop(ctx, EventDeleteChoice.eventAndTransactions),
          ),
        ],
      ),
    ),
  );
  if (choice == null || !context.mounted) return;

  if (choice != EventDeleteChoice.eventOnly) {
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(
          choice == EventDeleteChoice.transactionsOnly
              ? l.eventConfirmDeleteTxsTitle
              : l.eventConfirmDeleteAllTitle,
        ),
        content: Text(l.eventConfirmBody(txCount)),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: Text(l.cancel),
          ),
          TextButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: Text(
              l.delete,
              style: TextStyle(color: context.mc.expense),
            ),
          ),
        ],
      ),
    );
    if (ok != true || !context.mounted) return;
  }

  final repo = ref.read(eventRepoProvider);
  final messenger = ScaffoldMessenger.of(context);
  final router = GoRouter.of(context);
  switch (choice) {
    case EventDeleteChoice.eventOnly:
      await repo.delete(event.id, mode: EventDeleteMode.keepTransactions);
      messenger.showSnackBar(SnackBar(content: Text(l.eventDeleted)));
      router.pop();
    case EventDeleteChoice.eventAndTransactions:
      await repo.delete(event.id, mode: EventDeleteMode.withTransactions);
      messenger.showSnackBar(SnackBar(content: Text(l.eventDeleted)));
      router.pop();
    case EventDeleteChoice.transactionsOnly:
      final n = await repo.deleteTransactions(event.id);
      messenger.showSnackBar(
        SnackBar(content: Text(l.eventTransactionsDeleted(n))),
      );
  }
}

enum EventDeleteChoice { eventOnly, eventAndTransactions, transactionsOnly }
