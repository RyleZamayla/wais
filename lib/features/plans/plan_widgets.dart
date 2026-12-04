import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';

import '../../core/db/providers.dart';
import '../../core/db/repositories.dart';
import '../../core/db/tables.dart';
import '../../core/theme/app_theme.dart';
import '../../core/utils/plans.dart';
import '../../l10n/app_localizations.dart';
import '../events/event_widgets.dart' show todayOf;

/// Plans store an index into this list. Append only; never reorder existing entries.
const List<IconData> kPlanIcons = [
  Icons.account_balance,
  Icons.handshake,
  Icons.home,
  Icons.directions_car,
  Icons.school,
  Icons.phone_iphone,
  Icons.shopping_bag,
  Icons.medical_services,
  // Defaults for each kind of plan, matching the New plan sheet.
  Icons.south_west, // 8: a loan you are paying back
  Icons.north_east, // 9: a loan you gave
  Icons.pie_chart_outline, // 10: a coop membership
  Icons.autorenew, // 11: a savings circle
];

/// The icon a new plan of each kind starts with (an index into [kPlanIcons]).
const int kIconLoanBorrowed = 8, kIconLoanLent = 9, kIconCoop = 10, kIconCircle = 11;

IconData planIcon(int index) => index >= 0 && index < kPlanIcons.length ? kPlanIcons[index] : Icons.account_balance;

class PlanAvatar extends StatelessWidget {
  const PlanAvatar({super.key, required this.iconIndex, required this.colorValue, this.radius = 20});
  final int iconIndex, colorValue;
  final double radius;

  @override
  Widget build(BuildContext context) => CircleAvatar(
        radius: radius,
        backgroundColor: Color(colorValue).withValues(alpha: 0.2),
        child: Icon(planIcon(iconIndex), size: radius, color: Color(colorValue)),
      );
}

/// The summary of every plan, by plan id. A function over the base providers, see providers.dart.
Map<int, PlanSummary> planSummaryMap(WidgetRef ref) {
  final plans = ref.watch(plansProvider).value ?? const <PlanInfo>[];
  final entries = ref.watch(planEntriesProvider).value ?? const <PlanEntryInfo>[];
  final accounts = ref.watch(accountsProvider).value ?? const <AccountInfo>[];
  final today = todayOf(ref);
  return {for (final p in plans) p.id: summarisePlan(plan: p, entries: entries, accounts: accounts, today: today)};
}

/// The short type label of a plan ("Loan I owe", "Coop", ...).
String planTagLabel(AppLocalizations l, PlanKind kind) => switch (kind) {
      PlanKind.loanBorrowed => l.planTagBorrowed,
      PlanKind.loanLent => l.planTagLent,
      PlanKind.coop => l.planTagCoop,
      PlanKind.circle => l.planTagCircle,
    };

/// One plan in the list: name, a progress bar, what is owed and what is next.
class PlanTile extends ConsumerWidget {
  const PlanTile({super.key, required this.plan, required this.summary, this.onTap});
  final PlanInfo plan;
  final PlanSummary summary;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = AppLocalizations.of(context)!;
    final fmt = ref.watchMoney();
    final mc = context.mc;
    final locale = Localizations.localeOf(context).toString();
    final color = Color(plan.colorValue);
    final tag = switch (plan.kind) {
      PlanKind.loanBorrowed => l.planTagBorrowed,
      PlanKind.loanLent => l.planTagLent,
      PlanKind.coop => l.planTagCoop,
      PlanKind.circle => l.planTagCircle,
    };
    final String status;
    if (summary.done) {
      status = l.planAllPaid;
    } else if (summary.next == null) {
      status = ''; // an ongoing plan with nothing scheduled
    } else {
      final n = summary.next!;
      status = l.planNextDue(DateFormat.MMMd(locale).format(n.dueDate), fmt.withSymbol(n.amount));
    }
    return InkWell(
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 10, 16, 10),
        child: Row(
          children: [
            PlanAvatar(iconIndex: plan.iconIndex, colorValue: plan.colorValue),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(children: [
                    Expanded(child: Text(plan.name, maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 16))),
                    Text(fmt.withSymbol(summary.outstanding), style: const TextStyle(fontWeight: FontWeight.w600)),
                  ]),
                  const SizedBox(height: 6),
                  if (!summary.ongoing) ...[
                    ClipRRect(
                      borderRadius: BorderRadius.circular(4),
                      child: LinearProgressIndicator(
                        value: summary.fraction, minHeight: 7,
                        color: summary.done ? mc.income : color, backgroundColor: mc.divider,
                      ),
                    ),
                    const SizedBox(height: 4),
                  ],
                  Text(
                    [tag, if (summary.overdue) l.planOverdue, if (status.isNotEmpty) status].join(' · '),
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(color: summary.overdue ? mc.expense : mc.muted, fontSize: 12),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 4),
            Icon(Icons.chevron_right, color: mc.muted),
          ],
        ),
      ),
    );
  }
}

/// A row that opens a picker: a muted label over the current value.
class PickerTile extends StatelessWidget {
  const PickerTile({super.key, required this.icon, required this.label, required this.value, required this.onTap, this.errorText});
  final IconData icon;
  final String label, value;
  final String? errorText;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final mc = context.mc;
    return Material(
      color: Theme.of(context).colorScheme.surfaceContainer,
      borderRadius: BorderRadius.circular(14),
      child: InkWell(
        borderRadius: BorderRadius.circular(14),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
          child: Row(children: [
            Icon(icon, color: mc.muted),
            const SizedBox(width: 12),
            Expanded(
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text(label, style: TextStyle(color: mc.muted, fontSize: 12)),
                const SizedBox(height: 2),
                Text(value, style: const TextStyle(fontSize: 16)),
                if (errorText != null) Padding(padding: const EdgeInsets.only(top: 4), child: Text(errorText!, style: TextStyle(color: mc.expense, fontSize: 12))),
              ]),
            ),
            Icon(Icons.chevron_right, color: mc.muted),
          ]),
        ),
      ),
    );
  }
}

/// Icon and colour choosers shared by the plan forms.
class IconColorPicker extends StatelessWidget {
  const IconColorPicker({super.key, required this.icon, required this.color, required this.onIcon, required this.onColor});
  final int icon, color;
  final ValueChanged<int> onIcon, onColor;

  @override
  Widget build(BuildContext context) {
    final mc = context.mc;
    return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Wrap(spacing: 10, runSpacing: 10, children: [
        for (var i = 0; i < kPlanIcons.length; i++)
          InkResponse(
            onTap: () => onIcon(i),
            child: Container(
              width: 44, height: 44,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: i == icon ? Color(color).withValues(alpha: 0.25) : mc.surfaceHigh,
                border: i == icon ? Border.all(color: Color(color), width: 2) : null,
              ),
              child: Icon(kPlanIcons[i], color: i == icon ? Color(color) : mc.muted),
            ),
          ),
      ]),
      const SizedBox(height: 16),
      Wrap(spacing: 10, runSpacing: 10, children: [
        for (final c in AppColors.chart)
          InkResponse(
            onTap: () => onColor(c.toARGB32()),
            child: Container(
              width: 34, height: 34,
              decoration: BoxDecoration(
                shape: BoxShape.circle, color: c,
                border: c.toARGB32() == color ? Border.all(color: Theme.of(context).colorScheme.onSurface, width: 2.5) : null,
              ),
            ),
          ),
      ]),
    ]);
  }
}
