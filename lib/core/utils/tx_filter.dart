import '../db/repositories.dart';
import '../db/tables.dart';
import 'tx_aggregates.dart';

/// Which transactions the Trans views show. A null set means "everything" for that part.
class TxFilter {
  const TxFilter({this.incomeCategoryIds, this.expenseCategoryIds, this.accountIds});

  /// Category ids; [kUncategorisedId] stands for "no category" and [kTransferFeeId] for the
  /// fees of transfers (a transfer that has a fee is hidden when that is unchecked).
  final Set<int>? incomeCategoryIds, expenseCategoryIds;
  final Set<int>? accountIds;

  static const none = TxFilter();

  bool get isActive => incomeCategoryIds != null || expenseCategoryIds != null || accountIds != null;

  bool matches(TxRecord t) {
    final accounts = accountIds;
    if (accounts != null) {
      final touches = accounts.contains(t.accountId) || (t.toAccountId != null && accounts.contains(t.toAccountId));
      if (!touches) return false;
    }
    if (t.type == TxType.transfer && t.feeMinor > 0) {
      final expenseCats = expenseCategoryIds;
      if (expenseCats != null && !expenseCats.contains(kTransferFeeId)) return false;
    }
    final categories = switch (t.type) {
      TxType.income => incomeCategoryIds,
      TxType.expense => expenseCategoryIds,
      TxType.transfer => null, // transfers have no category
    };
    if (categories != null && !categories.contains(t.categoryId ?? kUncategorisedId)) return false;
    return true;
  }
}
