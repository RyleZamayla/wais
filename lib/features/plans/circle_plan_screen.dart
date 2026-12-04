import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';

import '../../core/db/providers.dart';
import '../../core/db/repositories.dart';
import '../../core/db/tables.dart';
import '../../core/theme/app_theme.dart';
import '../../core/utils/money.dart';
import '../../core/utils/plans.dart';
import '../../l10n/app_localizations.dart';
import '../events/event_widgets.dart' show todayOf;
import 'plan_detail_screen.dart' show askPayment;
import 'plan_widgets.dart';

/// One savings circle: your position, and every round with what you pay, when you take the pot and
/// (for a circle you run) what each member has paid.
class CirclePlanScreen extends ConsumerWidget {
  const CirclePlanScreen({super.key, required this.plan});
  final PlanInfo plan;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = AppLocalizations.of(context)!;
    final mc = context.mc;
    final fmt = ref.watchMoney();
    final locale = Localizations.localeOf(context).toString();
    ref.watch(groupsProvider); // the account sheet reads the groups when it opens
    final entries = (ref.watch(planEntriesProvider).value ?? const <PlanEntryInfo>[]).where((e) => e.planId == plan.id).toList();
    final members = {for (final m in (ref.watch(planMembersProvider).value ?? const <PlanMemberInfo>[]).where((m) => m.planId == plan.id)) m.id: m};
    final accounts = ref.watch(accountsProvider).value ?? const <AccountInfo>[];
    final today = todayOf(ref);
    final summary = summarisePlan(plan: plan, entries: entries, accounts: accounts, today: today);
    final account = accounts.where((a) => a.id == plan.accountId).firstOrNull;
    final position = account?.balance ?? 0;
    final owedToYou = entries.where((e) => e.kind == PlanEntryKind.memberDue && e.covered && !e.paid).fold<int>(0, (s, e) => s + e.amount);
    final potEntry = entries.where((e) => e.kind == PlanEntryKind.payout).firstOrNull;
    final color = summary.done ? mc.income : Color(plan.colorValue);
    String d(DateTime x) => DateFormat.yMMMd(locale).format(x);

    // The first round with anything still to do is opened.
    final rounds = <int, List<PlanEntryInfo>>{};
    for (final e in entries) {
      rounds.putIfAbsent(e.seq, () => []).add(e);
    }
    final roundNumbers = rounds.keys.toList()..sort();
    final openRound = roundNumbers.where((r) => rounds[r]!.any((e) => !e.paid && !e.covered)).firstOrNull;

    return Scaffold(
      appBar: AppBar(
        title: Text(plan.name),
        actions: [
          IconButton(tooltip: l.edit, icon: const Icon(Icons.edit_outlined), onPressed: () => context.push('/plans/${plan.id}/edit')),
          IconButton(tooltip: l.planDelete, icon: const Icon(Icons.delete_outline), onPressed: () => _delete(context, ref)),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 16, 16, 32),
        children: [
          Center(
            child: SizedBox(
              width: 168, height: 168,
              child: Stack(alignment: Alignment.center, children: [
                SizedBox.expand(child: CircularProgressIndicator(value: summary.fraction, strokeWidth: 12, color: color, backgroundColor: mc.divider)),
                Column(mainAxisSize: MainAxisSize.min, children: [
                  PlanAvatar(iconIndex: plan.iconIndex, colorValue: plan.colorValue, radius: 18),
                  const SizedBox(height: 6),
                  Text('${(summary.fraction * 100).floor()}%', style: Theme.of(context).textTheme.headlineSmall),
                ]),
              ]),
            ),
          ),
          const SizedBox(height: 16),
          Center(child: Text(l.circleStillToPay, style: TextStyle(color: mc.muted))),
          Center(child: Text(fmt.withSymbol(summary.outstanding), key: const Key('plan-outstanding'), style: Theme.of(context).textTheme.headlineMedium)),
          const SizedBox(height: 8),
          for (final f in [
            l.circleRoundsPaid(summary.paidCount, summary.totalCount),
            if (potEntry != null) (potEntry.paid ? l.circlePotReceived(fmt.withSymbol(potEntry.amount)) : l.circlePotOn(fmt.withSymbol(potEntry.amount), d(potEntry.dueDate))),
            if (position > 0) l.circlePutIn(fmt.withSymbol(position)),
            if (position < 0) l.circleAhead(fmt.withSymbol(-position)),
            if (owedToYou > 0) l.circleMembersOwe(fmt.withSymbol(owedToYou)),
            ?plan.counterparty,
            if (account != null) l.planAccountIs(account.name),
          ])
            Center(child: Padding(padding: const EdgeInsets.only(top: 2), child: Text(f, style: TextStyle(color: mc.muted), textAlign: TextAlign.center))),
          if (plan.note != null) Padding(padding: const EdgeInsets.only(top: 8), child: Center(child: Text(plan.note!, style: TextStyle(color: mc.muted), textAlign: TextAlign.center))),
          const SizedBox(height: 24),
          Text(l.planSchedule, style: Theme.of(context).textTheme.titleMedium),
          const SizedBox(height: 4),
          for (final r in roundNumbers)
            _RoundTile(
              key: PageStorageKey('round-$r-${r == openRound}'),
              plan: plan, round: r, entries: rounds[r]!, members: members, today: today, fmt: fmt, locale: locale,
              initiallyExpanded: r == openRound,
            ),
        ],
      ),
    );
  }

  Future<void> _delete(BuildContext context, WidgetRef ref) async {
    final l = AppLocalizations.of(context)!;
    final ok = await showDialog<bool>(
      context: context,
      builder: (c) => AlertDialog(
        title: Text(l.planDelete),
        content: Text(l.planDeleteBody(plan.name)),
        actions: [
          TextButton(onPressed: () => Navigator.pop(c, false), child: Text(l.cancel)),
          TextButton(onPressed: () => Navigator.pop(c, true), child: Text(l.delete, style: TextStyle(color: c.mc.expense))),
        ],
      ),
    );
    if (ok != true) return;
    await ref.read(planRepoProvider).delete(plan.id);
    if (context.mounted) context.pop();
  }
}

class _RoundTile extends ConsumerWidget {
  const _RoundTile({
    super.key, required this.plan, required this.round, required this.entries, required this.members,
    required this.today, required this.fmt, required this.locale, required this.initiallyExpanded,
  });
  final PlanInfo plan;
  final int round;
  final List<PlanEntryInfo> entries;
  final Map<int, PlanMemberInfo> members;
  final DateTime today;
  final MoneyFormatter fmt;
  final String locale;
  final bool initiallyExpanded;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = AppLocalizations.of(context)!;
    final mc = context.mc;
    String m(int v) => fmt.withSymbol(v);
    final mine = entries.where((e) => e.kind == PlanEntryKind.contribution).firstOrNull;
    final pot = entries.where((e) => e.kind == PlanEntryKind.payout).firstOrNull;
    final due = entries.where((e) => e.kind == PlanEntryKind.memberDue).toList();
    final date = entries.first.dueDate;
    final receiver = pot != null
        ? l.circleYou
        : members.values.where((x) => x.turn == round).firstOrNull?.name;
    final allDone = entries.every((e) => e.paid);
    final overdue = !allDone && date.isBefore(today) && entries.any((e) => !e.paid && !e.covered);

    return Card(
      margin: const EdgeInsets.only(top: 8),
      color: Theme.of(context).colorScheme.surfaceContainer,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
      clipBehavior: Clip.antiAlias,
      child: ExpansionTile(
        key: Key('round-tile-$round'),
        initiallyExpanded: initiallyExpanded,
        shape: const Border(),
        collapsedShape: const Border(),
        leading: allDone ? Icon(Icons.check_circle, color: mc.income) : CircleAvatar(radius: 14, backgroundColor: mc.surfaceHigh, child: Text('$round', style: TextStyle(fontSize: 12, color: mc.muted))),
        title: Text('${l.circleRound(round)} · ${DateFormat.MMMd(locale).format(date)}', style: TextStyle(color: allDone ? mc.muted : null)),
        subtitle: Text(
          [if (overdue) l.planOverdue, if (pot != null) l.circleYourTurn else if (receiver != null) l.circleReceiverIs(receiver)].join(' · '),
          style: TextStyle(color: overdue ? mc.expense : mc.muted),
        ),
        childrenPadding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
        children: [
          if (mine != null)
            _line(
              context, key: 'circle-pay-$round', title: l.circleYourContribution, entry: mine, amount: m(mine.amount),
              action: l.planPay, undoKey: 'circle-undo-$round',
              onAction: () async {
                final r = await askPayment(context, ref, plan, mine.dueDate.isAfter(today) ? today : mine.dueDate, title: l.circleRound(round), outflow: true);
                if (r != null) await ref.read(planRepoProvider).payEntry(mine.id, accountId: r.accountId, date: r.date);
              },
              onUndo: () => ref.read(planRepoProvider).undoEntry(mine.id),
            ),
          if (pot != null)
            _line(
              context, key: 'circle-receive-$round', title: l.circleReceivePot, entry: pot, amount: m(pot.amount),
              action: l.planReceive, undoKey: 'circle-undo-pot-$round',
              onAction: () async {
                final r = await askPayment(context, ref, plan, pot.dueDate.isAfter(today) ? today : pot.dueDate, title: l.circleReceivePot, outflow: false);
                if (r != null) await ref.read(planRepoProvider).payEntry(pot.id, accountId: r.accountId, date: r.date);
              },
              onUndo: () => ref.read(planRepoProvider).undoEntry(pot.id),
            ),
          for (final e in due) _MemberLine(plan: plan, entry: e, name: members[e.memberId]?.name ?? '', money: m, today: today),
        ],
      ),
    );
  }

  Widget _line(BuildContext context, {
    required String key, required String title, required PlanEntryInfo entry, required String amount,
    required String action, required String undoKey, required VoidCallback onAction, required VoidCallback onUndo,
  }) {
    final l = AppLocalizations.of(context)!;
    final mc = context.mc;
    return ListTile(
      contentPadding: EdgeInsets.zero,
      dense: true,
      title: Text(title, style: TextStyle(color: entry.paid ? mc.muted : null)),
      subtitle: entry.paid ? Text(l.planPaidOn(DateFormat.yMMMd(locale).format(entry.paidDate ?? entry.dueDate)), style: TextStyle(color: mc.muted)) : null,
      trailing: entry.paid
          ? Row(mainAxisSize: MainAxisSize.min, children: [
              Text(amount, style: TextStyle(color: mc.muted)),
              IconButton(key: Key(undoKey), tooltip: l.planUndo, icon: const Icon(Icons.undo), onPressed: () async {
                if (await _confirmUndo(context)) onUndo();
              }),
            ])
          : Row(mainAxisSize: MainAxisSize.min, children: [
              Text(amount, style: const TextStyle(fontWeight: FontWeight.w600)),
              const SizedBox(width: 8),
              FilledButton.tonal(key: Key(key), onPressed: onAction, child: Text(action)),
            ]),
    );
  }
}

Future<bool> _confirmUndo(BuildContext context) async {
  final l = AppLocalizations.of(context)!;
  final ok = await showDialog<bool>(
    context: context,
    builder: (c) => AlertDialog(
      title: Text(l.planUndo),
      content: Text(l.planUndoBody),
      actions: [
        TextButton(onPressed: () => Navigator.pop(c, false), child: Text(l.cancel)),
        TextButton(onPressed: () => Navigator.pop(c, true), child: Text(l.planUndo, style: TextStyle(color: c.mc.expense))),
      ],
    ),
  );
  return ok == true;
}

/// What one member owes for one round, in a circle you run.
class _MemberLine extends ConsumerWidget {
  const _MemberLine({required this.plan, required this.entry, required this.name, required this.money, required this.today});
  final PlanInfo plan;
  final PlanEntryInfo entry;
  final String name;
  final String Function(int) money;
  final DateTime today;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = AppLocalizations.of(context)!;
    final mc = context.mc;
    final e = entry;
    final repo = ref.read(planRepoProvider);
    final (String status, Color tone) = e.paid
        ? (l.circleMemberPaidCash, mc.income)
        : e.covered
            ? (l.circleMemberCovered, mc.expense)
            : (l.circleMemberWaiting, mc.muted);
    return ListTile(
      key: Key('member-line-${e.id}'),
      contentPadding: EdgeInsets.zero,
      dense: true,
      leading: Icon(e.paid ? Icons.check_circle : (e.covered ? Icons.swap_horiz : Icons.radio_button_unchecked), color: tone, size: 20),
      title: Text(name),
      subtitle: Text(status, style: TextStyle(color: tone)),
      trailing: Row(mainAxisSize: MainAxisSize.min, children: [
        Text(money(e.amount), style: TextStyle(color: e.paid ? mc.muted : null)),
        PopupMenuButton<String>(
          key: Key('member-menu-${e.id}'),
          onSelected: (v) async {
            switch (v) {
              case 'paid':
                await repo.markMemberPaid(e.id, date: today);
              case 'cover':
                final r = await askPayment(context, ref, plan, today, title: name, outflow: true, label: l.circleCoverFrom);
                if (r != null) await repo.coverMember(e.id, accountId: r.accountId, date: r.date);
              case 'repay':
                final r = await askPayment(context, ref, plan, today, title: name, outflow: false, label: l.circleRepayInto);
                if (r != null) await repo.repayMember(e.id, accountId: r.accountId, date: r.date);
              case 'undo':
                await repo.undoEntry(e.id);
            }
          },
          itemBuilder: (_) => [
            if (!e.paid && !e.covered) ...[
              PopupMenuItem(value: 'paid', child: Text(l.circleMarkPaid)),
              PopupMenuItem(value: 'cover', child: Text(l.circleCover)),
            ],
            if (e.covered && !e.paid) PopupMenuItem(value: 'repay', child: Text(l.circlePaidBack)),
            if (e.paid || e.covered) PopupMenuItem(value: 'undo', child: Text(l.circleMemberUndo)),
          ],
        ),
      ]),
    );
  }
}
