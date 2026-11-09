import 'tables.dart';

/// Repository interfaces. UI and providers depend on these, never on Drift
/// directly, so a cloud-sync implementation can be swapped in later.

abstract class AccountRepository {
  Stream<List<AccountWithBalance>> watchAccounts();
  Future<int> addAccount(AccountDraft draft);
  Future<void> deleteAccount(int id);
}

abstract class TransactionRepository {
  Stream<List<TxRecord>> watchRange(DateTime startInclusive, DateTime endExclusive);
  Future<int> add(TxDraft draft);
  Future<void> delete(int id);
}

abstract class SettingsRepository {
  Future<String?> get(String key);
  Future<void> set(String key, String value);
  Stream<Map<String, String>> watchAll();
}

class AccountDraft {
  AccountDraft({
    required this.groupId, required this.name, this.openingBalance = 0,
    this.description, this.statementDay, this.paymentDueDay, this.creditLimit,
  });
  final int groupId;
  final String name;
  final int openingBalance;
  final String? description;
  final int? statementDay, paymentDueDay, creditLimit;
}

class AccountWithBalance {
  const AccountWithBalance({
    required this.id, required this.groupId, required this.name,
    required this.balance, required this.hidden, required this.includeInTotals,
  });
  final int id, groupId, balance;
  final String name;
  final bool hidden, includeInTotals;
}

class TxDraft {
  TxDraft({
    required this.type, required this.date, required this.amount,
    required this.accountId, this.toAccountId, this.categoryId,
    this.feeMinor = 0, this.note, this.description,
  });
  final TxType type;
  final DateTime date;
  final int amount, accountId;
  final int? toAccountId, categoryId;
  final int feeMinor;
  final String? note, description;
}

class TxRecord {
  const TxRecord({
    required this.id, required this.type, required this.date, required this.amount,
    required this.accountId, this.toAccountId, this.categoryId,
    this.feeMinor = 0, this.note, this.description,
  });
  final int id, amount, accountId, feeMinor;
  final TxType type;
  final DateTime date;
  final int? toAccountId, categoryId;
  final String? note, description;
}
