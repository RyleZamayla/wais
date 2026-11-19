import '../db/repositories.dart';
import '../db/tables.dart';

/// Derived balance: opening balance + all effects of transactions on [accountId].
/// Transfers debit the source by (amount + fee) and credit the destination by amount.
int computeBalance({
  required int accountId,
  required int openingBalance,
  required Iterable<({TxType type, int amount, int accountId, int? toAccountId, int fee})> txs,
}) {
  var bal = openingBalance;
  for (final t in txs) {
    switch (t.type) {
      case TxType.income:
        if (t.accountId == accountId) bal += t.amount;
      case TxType.expense:
        if (t.accountId == accountId) bal -= t.amount;
      case TxType.transfer:
        if (t.accountId == accountId) bal -= t.amount + t.fee;
        if (t.toAccountId == accountId) bal += t.amount;
    }
  }
  return bal;
}

/// Effect of one transaction on [accountId]'s balance (0 if it doesn't touch it).
int txEffect(TxRecord t, int accountId) {
  switch (t.type) {
    case TxType.income:
      return t.accountId == accountId ? t.amount : 0;
    case TxType.expense:
      return t.accountId == accountId ? -t.amount : 0;
    case TxType.transfer:
      var e = 0;
      if (t.accountId == accountId) e -= t.amount + t.feeMinor;
      if (t.toAccountId == accountId) e += t.amount;
      return e;
  }
}

/// Balance after each transaction. [txsOldestFirst] must be sorted oldest first.
List<int> runningBalances(int opening, List<TxRecord> txsOldestFirst, int accountId) {
  var bal = opening;
  return [for (final t in txsOldestFirst) bal += txEffect(t, accountId)];
}

/// The effect of every transaction on every account, worked out in one pass over [txs]
/// (account id -> change). Same rules as [computeBalance], without scanning the list once per account.
Map<int, int> balanceChanges(Iterable<({TxType type, int amount, int accountId, int? toAccountId, int fee})> txs) {
  final out = <int, int>{};
  for (final t in txs) {
    switch (t.type) {
      case TxType.income:
        out[t.accountId] = (out[t.accountId] ?? 0) + t.amount;
      case TxType.expense:
        out[t.accountId] = (out[t.accountId] ?? 0) - t.amount;
      case TxType.transfer:
        out[t.accountId] = (out[t.accountId] ?? 0) - (t.amount + t.fee);
        final to = t.toAccountId;
        if (to != null) out[to] = (out[to] ?? 0) + t.amount;
    }
  }
  return out;
}
