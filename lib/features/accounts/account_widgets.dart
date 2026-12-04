import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/db/providers.dart';
import '../../core/db/repositories.dart';
import '../../core/theme/app_theme.dart';
import '../../core/utils/card_billing.dart';
import '../../l10n/app_localizations.dart';

class GroupCard extends StatelessWidget {
  const GroupCard({super.key, required this.title, required this.children, this.trailing});
  final String title;
  final Widget? trailing;
  final List<Widget> children;

  @override
  Widget build(BuildContext context) => Container(
        margin: const EdgeInsets.only(bottom: 12),
        decoration: BoxDecoration(color: Theme.of(context).colorScheme.surfaceContainer, borderRadius: BorderRadius.circular(16)),
        child: Column(children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 4),
            child: Row(children: [
              Expanded(child: Text(title, style: TextStyle(color: context.mc.muted, fontWeight: FontWeight.w600))),
              ?trailing,
            ]),
          ),
          ...children,
          const SizedBox(height: 4),
        ]),
      );
}

class AccountRow extends ConsumerWidget {
  const AccountRow({super.key, required this.account, required this.isCard, this.billing, required this.onTap, this.tag, this.warn = false});
  final AccountInfo account;
  final bool isCard;
  final CardBilling? billing;
  final VoidCallback onTap;

  /// A small label under the name (a plan's type, or "Plan in need to setup"); [warn] colours it as a to-do.
  final String? tag;
  final bool warn;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final fmt = ref.watchMoney();
    final mc = Theme.of(context).extension<MoneyColors>()!;
    final b = billing;
    return InkWell(
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Row(children: [
            Expanded(child: Text(account.name, style: const TextStyle(fontSize: 16))),
            Text(
              fmt.withSymbol(account.balance),
              style: TextStyle(fontSize: 16, fontWeight: FontWeight.w600, color: account.balance < 0 ? mc.expense : mc.income),
            ),
          ]),
          if (tag != null)
            Padding(
              padding: const EdgeInsets.only(top: 4),
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                decoration: BoxDecoration(
                  color: (warn ? mc.expense : Theme.of(context).colorScheme.primary).withValues(alpha: 0.14),
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Text(tag!, style: TextStyle(fontSize: 11, color: warn ? mc.expense : Theme.of(context).colorScheme.primary)),
              ),
            ),
          if (isCard && b != null) ...[
            const SizedBox(height: 8),
            CardBillingInfo(billing: b, compact: true),
          ],
        ]),
      ),
    );
  }
}

/// Due-date chip, balance payable and limit usage for a credit card.
class CardBillingInfo extends ConsumerWidget {
  const CardBillingInfo({super.key, required this.billing, this.compact = false});
  final CardBilling billing;
  final bool compact;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = AppLocalizations.of(context)!;
    final fmt = ref.watchMoney();
    final mc = Theme.of(context).extension<MoneyColors>()!;
    final days = billing.daysToDue;
    final overdue = days != null && days < 0;
    final dueText = billing.payable == 0
        ? l.noPaymentDue
        : days == null
            ? null
            : days == 0
                ? l.dueToday
                : overdue
                    ? l.overdueDays(-days)
                    : l.dueInDays(days);
    final u = billing.utilization;
    final chip = dueText == null
        ? null
        : Container(
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
            decoration: BoxDecoration(
              color: (overdue ? mc.expense : Theme.of(context).colorScheme.primary).withValues(alpha: 0.16),
              borderRadius: BorderRadius.circular(20),
            ),
            child: Text(dueText, style: TextStyle(fontSize: 12, color: overdue ? mc.expense : Theme.of(context).colorScheme.primary)),
          );
    return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Wrap(spacing: 10, runSpacing: 6, crossAxisAlignment: WrapCrossAlignment.center, children: [
        ?chip,
        Text('${l.balancePayable}: ${fmt.withSymbol(billing.payable)}', style: TextStyle(fontSize: 12, color: mc.muted)),
        if (!compact) Text('${l.outstandingBalance}: ${fmt.withSymbol(billing.outstanding)}', style: TextStyle(fontSize: 12, color: mc.muted)),
      ]),
      if (u != null) ...[
        const SizedBox(height: 8),
        Row(children: [
          Expanded(
            child: ClipRRect(
              borderRadius: BorderRadius.circular(4),
              child: LinearProgressIndicator(
                value: u.clamp(0.0, 1.0),
                minHeight: 6,
                backgroundColor: context.mc.divider,
                color: u > 0.8 ? mc.expense : Theme.of(context).colorScheme.primary,
              ),
            ),
          ),
          const SizedBox(width: 8),
          Text(l.percentUsed((u * 100).round()), style: TextStyle(fontSize: 11, color: mc.muted)),
        ]),
      ],
    ]);
  }
}

Future<void> confirmDeleteAccount(BuildContext context, WidgetRef ref, AccountInfo a) async {
  final l = AppLocalizations.of(context)!;
  final repo = ref.read(accountRepoProvider);
  final count = await repo.countTransactions(a.id);
  if (!context.mounted) return;
  final ok = await showDialog<bool>(
    context: context,
    builder: (ctx) => AlertDialog(
      title: Text(l.deleteAccountTitle),
      content: Text(l.deleteAccountBody(a.name, count)),
      actions: [
        TextButton(onPressed: () => Navigator.pop(ctx, false), child: Text(l.cancel)),
        TextButton(onPressed: () => Navigator.pop(ctx, true), child: Text(l.delete, style: TextStyle(color: context.mc.expense))),
      ],
    ),
  );
  if (ok == true) await repo.deleteAccount(a.id);
}
