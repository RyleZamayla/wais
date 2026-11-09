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
