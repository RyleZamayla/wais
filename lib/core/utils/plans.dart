import '../db/repositories.dart';
import '../db/tables.dart';
import 'coop.dart';
import 'period.dart';

/// Where a loan plan stands.
class PlanSummary {
  const PlanSummary({
    required this.paidCount, required this.totalCount, required this.outstanding,
    required this.totalInterest, required this.fraction, this.next, this.overdue = false, this.ongoing = false,
  });

  /// Instalments paid / in the schedule (extra payments are not counted).
  final int paidCount, totalCount;

  /// What is still owed (borrowed) or still owed to you (lent), from the plan's account. Never negative.
  final int outstanding;

  /// Interest over the whole schedule.
  final int totalInterest;

  /// 0 to 1: how much of the principal is paid.
  final double fraction;

  /// The first instalment not yet paid; null once all are paid.
  final PlanEntryInfo? next;

  /// True when [next] is due before today.
  final bool overdue;

  /// A plan with no end, such as a coop membership: it is never "done" and has no progress to show.
  final bool ongoing;
  bool get done => !ongoing && next == null;
}

PlanSummary summarisePlan({
  required PlanInfo plan,
  required Iterable<PlanEntryInfo> entries,
  required Iterable<AccountInfo> accounts,
  required DateTime today,
}) {
  final mine = entries.where((e) => e.planId == plan.id).toList()..sort((a, b) => a.seq.compareTo(b.seq));
  if (plan.kind == PlanKind.circle) return _summariseCircle(mine, today);
  if (plan.kind == PlanKind.coop) return _summariseCoop(mine, today);
  final steps = mine.where((e) => e.kind == PlanEntryKind.instalment).toList();
  final account = accounts.where((a) => a.id == plan.accountId).firstOrNull;
  final balance = account?.balance ?? 0;
  final outstanding = plan.kind == PlanKind.loanBorrowed ? (balance < 0 ? -balance : 0) : (balance > 0 ? balance : 0);

  final paidPrincipal = mine.where((e) => e.paid).fold<int>(0, (s, e) => s + e.principalPart);
  final allPrincipal = mine.fold<int>(0, (s, e) => s + e.principalPart);
  final next = steps.where((e) => !e.paid).firstOrNull;
  return PlanSummary(
    paidCount: steps.where((e) => e.paid).length,
    totalCount: steps.length,
    outstanding: outstanding,
    totalInterest: mine.fold<int>(0, (s, e) => s + e.interestPart) - mine.where((e) => e.kind == PlanEntryKind.rebate).fold<int>(0, (s, e) => s + e.amount),
    fraction: allPrincipal <= 0 ? 1.0 : (paidPrincipal / allPrincipal).clamp(0.0, 1.0),
    next: next,
    overdue: next != null && next.dueDate.isBefore(dateOnly(today)),
  );
}

/// A circle: your contributions and your pot. Money other members owe you is not part of this.
PlanSummary _summariseCircle(List<PlanEntryInfo> entries, DateTime today) {
  final mine = entries.where((e) => e.kind == PlanEntryKind.contribution || e.kind == PlanEntryKind.payout).toList()
    ..sort((a, b) {
      final c = a.seq.compareTo(b.seq);
      return c != 0 ? c : a.kind.index.compareTo(b.kind.index); // contribution before payout
    });
  final contributions = mine.where((e) => e.kind == PlanEntryKind.contribution).toList();
  final next = mine.where((e) => !e.paid).firstOrNull;
  return PlanSummary(
    paidCount: contributions.where((e) => e.paid).length,
    totalCount: contributions.length,
    outstanding: contributions.where((e) => !e.paid).fold<int>(0, (s, e) => s + e.amount),
    totalInterest: 0,
    fraction: mine.isEmpty ? 1.0 : mine.where((e) => e.paid).length / mine.length,
    next: next,
    overdue: next != null && next.dueDate.isBefore(dateOnly(today)),
  );
}

/// A coop: what it holds, and the next regular contribution.
PlanSummary _summariseCoop(List<PlanEntryInfo> entries, DateTime today) {
  final next = entries.where((e) => e.kind == PlanEntryKind.contribution && !e.paid).toList()
    ..sort((a, b) => a.dueDate.compareTo(b.dueDate));
  final first = next.firstOrNull;
  return PlanSummary(
    paidCount: 0, totalCount: 0, outstanding: coopBalances(entries).total, totalInterest: 0, fraction: 0,
    next: first, overdue: first != null && first.dueDate.isBefore(dateOnly(today)), ongoing: true,
  );
}

/// What paying the next [count] instalments now would come to.
class AheadQuote {
  const AheadQuote({required this.count, required this.principal, required this.interest, required this.unearned});
  final int count;

  /// Principal and interest of those instalments as scheduled.
  final int principal, interest;

  /// The part of [interest] on instalments not yet due on the payment date: what a lender might waive.
  final int unearned;
  int get scheduled => principal + interest;
}

/// [unpaid] are the instalments still to pay, earliest first.
AheadQuote quoteAhead(List<PlanEntryInfo> unpaid, int count, DateTime date) {
  final chosen = unpaid.take(count).toList();
  final day = dateOnly(date);
  return AheadQuote(
    count: chosen.length,
    principal: chosen.fold(0, (s, e) => s + e.principalPart),
    interest: chosen.fold(0, (s, e) => s + e.interestPart),
    unearned: chosen.where((e) => e.principalPart > 0 && dateOnly(e.dueDate).isAfter(day)).fold(0, (s, e) => s + e.interestPart),
  );
}
