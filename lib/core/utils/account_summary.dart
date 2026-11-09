import '../db/repositories.dart';

class AccountTotals {
  const AccountTotals({required this.assets, required this.liabilities});

  /// Sum of positive balances.
  final int assets;

  /// Sum of negative balances (zero or negative).
  final int liabilities;
  int get total => assets + liabilities;
}

/// Hidden accounts and accounts excluded from totals are ignored.
AccountTotals summarise(Iterable<AccountInfo> accounts) {
  var assets = 0, liabilities = 0;
  for (final a in accounts) {
    if (a.hidden || !a.includeInTotals) continue;
    if (a.balance >= 0) {
      assets += a.balance;
    } else {
      liabilities += a.balance;
    }
  }
  return AccountTotals(assets: assets, liabilities: liabilities);
}
