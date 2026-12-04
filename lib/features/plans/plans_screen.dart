import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/db/providers.dart';
import '../../core/db/repositories.dart';
import '../../core/theme/app_theme.dart';
import '../../l10n/app_localizations.dart';
import 'plan_widgets.dart';

/// More > Plans: every plan with what is owed and what is due next. Plans still running come first.
class PlansScreen extends ConsumerWidget {
  const PlansScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = AppLocalizations.of(context)!;
    final mc = context.mc;
    final plansAsync = ref.watch(plansProvider);
    final summaries = planSummaryMap(ref);
    final plans = [...(plansAsync.value ?? const <PlanInfo>[])];
    plans.sort((a, b) => (summaries[a.id]?.done == true ? 1 : 0).compareTo(summaries[b.id]?.done == true ? 1 : 0));

    return Scaffold(
      appBar: AppBar(
        title: Text(l.plansTitle),
        actions: [
          IconButton(
            key: const Key('plan-reminders-button'),
            tooltip: l.planRemindersTooltip,
            icon: const Icon(Icons.notifications_none),
            onPressed: () => context.push('/plans/reminders'),
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton(
        tooltip: l.newPlan,
        onPressed: () => chooseNewPlan(context),
        child: const Icon(Icons.add),
      ),
      body: !plansAsync.hasValue
          ? const Center(child: CircularProgressIndicator())
          : ListView(
              padding: const EdgeInsets.only(bottom: 96),
              children: [
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 8, 16, 8),
                  child: Text(l.plansHelp, style: TextStyle(color: mc.muted, fontSize: 12)),
                ),
                if (plans.isEmpty)
                  Padding(padding: const EdgeInsets.all(32), child: Center(child: Text(l.plansEmpty, style: TextStyle(color: mc.muted)))),
                for (final p in plans)
                  if (summaries[p.id] != null) PlanTile(plan: p, summary: summaries[p.id]!, onTap: () => context.push('/plans/${p.id}')),
              ],
            ),
    );
  }
}

/// Asks what kind of plan to set up, then opens its form. Used here and from the Accounts screen.
Future<void> chooseNewPlan(BuildContext context) async {
  final l = AppLocalizations.of(context)!;
  final mc = context.mc;
  Widget heading(String text) => Padding(
        padding: const EdgeInsets.fromLTRB(16, 12, 16, 2),
        child: Text(text, style: TextStyle(color: mc.muted, fontSize: 12, fontWeight: FontWeight.w600)),
      );
  final kind = await showModalBottomSheet<String>(
    context: context,
    isScrollControlled: true,
    showDragHandle: true,
    builder: (ctx) => SafeArea(
      child: SingleChildScrollView(
        child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.start, children: [
          Padding(padding: const EdgeInsets.fromLTRB(16, 0, 16, 4), child: Text(l.newPlan, style: Theme.of(ctx).textTheme.titleMedium)),
          heading(l.planSectionLoans),
          ListTile(
            key: const Key('plan-kind-borrowed'),
            leading: const Icon(Icons.south_west),
            title: Text(l.planKindBorrowed),
            subtitle: Text(l.planKindBorrowedHint),
            onTap: () => Navigator.pop(ctx, 'borrowed'),
          ),
          ListTile(
            key: const Key('plan-kind-lent'),
            leading: const Icon(Icons.north_east),
            title: Text(l.planKindLent),
            subtitle: Text(l.planKindLentHint),
            onTap: () => Navigator.pop(ctx, 'lent'),
          ),
          heading(l.planSectionSaving),
          ListTile(
            key: const Key('plan-kind-coop'),
            leading: const Icon(Icons.pie_chart_outline),
            title: Text(l.planKindCoop),
            subtitle: Text(l.planKindCoopHint),
            onTap: () => Navigator.pop(ctx, 'coop'),
          ),
          ListTile(
            key: const Key('plan-kind-circle'),
            leading: const Icon(Icons.autorenew),
            title: Text(l.planKindCircle),
            subtitle: Text(l.planKindCircleHint),
            onTap: () => Navigator.pop(ctx, 'circle'),
          ),
        ]),
      ),
    ),
  );
  if ((kind == 'circle' || kind == 'coop') && context.mounted) {
    context.push('/plans/new-$kind');
    return;
  }
  if (kind != null && context.mounted) context.push('/plans/new-loan?kind=$kind');
}
