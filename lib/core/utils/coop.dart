import '../db/repositories.dart';
import '../db/tables.dart';

/// What a coop membership holds, worked out from its paid steps.
class CoopBalances {
  const CoopBalances({required this.shareCapital, required this.savings, required this.dividendsKept, required this.dividendsPaidOut});

  /// What sits in each bucket now (never shown below zero).
  final int shareCapital, savings;

  /// Dividends added to the bucket (all time) and dividends paid out to your own account.
  final int dividendsKept, dividendsPaidOut;
  int get total => shareCapital + savings;
  int get dividendsTotal => dividendsKept + dividendsPaidOut;

  int of(int bucket) => bucket == PlanBucket.savings ? savings : shareCapital;
}

/// Contributions, deposits and dividends kept in the coop add to their bucket; withdrawals take away.
/// Only paid steps count. A dividend paid out to you ([PlanBucket.paidOut]) never enters the coop.
CoopBalances coopBalances(Iterable<PlanEntryInfo> entries) {
  var share = 0, savings = 0, kept = 0, out = 0;
  for (final e in entries) {
    if (!e.paid) continue;
    final sign = switch (e.kind) {
      PlanEntryKind.contribution || PlanEntryKind.deposit => 1,
      PlanEntryKind.withdrawal => -1,
      PlanEntryKind.dividend => 1,
      _ => 0,
    };
    if (sign == 0) continue;
    if (e.kind == PlanEntryKind.dividend) {
      if (e.bucket == PlanBucket.paidOut) {
        out += e.amount;
        continue;
      }
      kept += e.amount;
    }
    if (e.bucket == PlanBucket.savings) {
      savings += sign * e.amount;
    } else {
      share += sign * e.amount;
    }
  }
  return CoopBalances(
    shareCapital: share < 0 ? 0 : share, savings: savings < 0 ? 0 : savings,
    dividendsKept: kept, dividendsPaidOut: out,
  );
}
