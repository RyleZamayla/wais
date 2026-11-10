import '../utils/recurrence.dart';
import 'tables.dart';

/// Repository interfaces. UI and providers depend on these, never on Drift
/// directly, so a cloud-sync implementation can be swapped in later.

abstract class AccountRepository {
  Stream<List<AccountGroupInfo>> watchGroups();

  /// Ordered by group, then position. Balances are derived from transactions.
  Stream<List<AccountInfo>> watchAccounts();
  Future<int> addAccount(AccountDraft draft);
  Future<void> updateAccount(int id, AccountDraft draft);
  Future<void> setHidden(int id, bool hidden);

  /// [orderedIds] are the accounts of one group in their new order.
  Future<void> reorderAccounts(List<int> orderedIds);
  Future<int> countTransactions(int accountId);

  /// Also deletes the account's transactions (transfers touching it) and recurring rules.
  Future<void> deleteAccount(int id);

  Future<int> addGroup(String name, AccountKind kind);
  Future<void> updateGroup(int id, String name, AccountKind kind);
  Future<void> reorderGroups(List<int> orderedIds);

  /// Returns false (and does nothing) if the group still has accounts.
  Future<bool> deleteGroup(int id);
}

abstract class CategoryRepository {
  Stream<List<CategoryInfo>> watchAll();
  Future<int> add(CategoryDraft draft);
  Future<void> update(int id, CategoryDraft draft);

  /// [orderedIds] are siblings (same parent) in their new order.
  Future<void> reorder(List<int> orderedIds);

  /// Transactions using the category or its subcategories.
  Future<int> countUsage(int id);

  /// Deletes the category and its subcategories; their transactions become uncategorised.
  Future<void> delete(int id);
}

abstract class TransactionRepository {
  Stream<List<TxRecord>> watchAll();
  Stream<List<TxRecord>> watchRange(DateTime startInclusive, DateTime endExclusive);

  /// Oldest first; includes transfers into the account.
  Stream<List<TxRecord>> watchForAccount(int accountId);

  /// Everything the edit screen needs: the transaction plus tags, photos and repeat rule.
  Future<TxDetail?> getDetail(int id);

  /// Saves the transaction with its tags and photos. If [TxDraft.recurrence] is set, also
  /// creates a repeat rule whose next date follows this one.
  Future<int> add(TxDraft draft);

  /// Replaces fields, tags and photos. Photos removed here are deleted from storage.
  /// A repeat rule is only created if the transaction has none yet.
  Future<void> update(int id, TxDraft draft);
  Future<void> setBookmarked(int id, bool bookmarked);

  /// Also deletes the transaction's stored photos.
  Future<void> delete(int id);
}

abstract class RecurringRepository {
  Stream<List<RecurringInfo>> watchAll();

  /// Pausing keeps the rule but makes nothing. Resuming skips whatever was missed while paused:
  /// the next transaction is the first occurrence on or after today.
  Future<void> setPaused(int id, bool paused);

  /// Deletes the rule. Transactions it already made stay.
  Future<void> delete(int id);

  /// Makes every transaction that has come due up to and including [today], and returns how many.
  Future<int> generateDue(DateTime today);
}

abstract class TagRepository {
  Stream<List<TagInfo>> watchAll();

  /// Returns the existing tag with this name (case-insensitive) or creates it.
  Future<int> add(String name);

  Future<void> rename(int id, String name);

  /// Deletes the tag and takes it off every transaction.
  Future<void> delete(int id);
  Future<int> countUsage(int id);

  /// Tag names (sorted) for every tagged transaction, keyed by transaction id.
  Future<Map<int, List<String>>> tagNamesByTransaction();
}

abstract class BudgetRepository {
  Stream<List<BudgetInfo>> watchAll();

  /// Replaces every budget in one step. [overall] is the total monthly budget; [perCategory]
  /// maps a category id to its monthly budget. Amounts of zero or less mean "no budget".
  Future<void> replaceAll({int? overall, required Map<int, int> perCategory});
}

abstract class SettingsRepository {
  Future<String?> get(String key);
  Future<void> set(String key, String value);
  Stream<Map<String, String>> watchAll();
}

class AccountGroupInfo {
  const AccountGroupInfo({required this.id, required this.name, required this.kind, required this.sortOrder});
  final int id, sortOrder;
  final String name;
  final AccountKind kind;
}

class AccountDraft {
  AccountDraft({
    required this.groupId, required this.name, this.openingBalance = 0,
    this.description, this.includeInTotals = true,
    this.statementDay, this.paymentDueDay, this.creditLimit,
  });
  final int groupId;
  final String name;
  final int openingBalance;
  final String? description;
  final bool includeInTotals;
  final int? statementDay, paymentDueDay, creditLimit;
}

class AccountInfo {
  const AccountInfo({
    required this.id, required this.groupId, required this.name, required this.openingBalance,
    required this.balance, required this.hidden, required this.includeInTotals,
    this.description, this.statementDay, this.paymentDueDay, this.creditLimit,
  });
  final int id, groupId, openingBalance, balance;
  final String name;
  final String? description;
  final bool hidden, includeInTotals;
  final int? statementDay, paymentDueDay, creditLimit;
}

class CategoryDraft {
  CategoryDraft({required this.name, required this.type, this.parentId, this.iconIndex = 0, this.colorValue = 0xFF2EC4B6});
  final String name;
  final TxType type; // income or expense
  final int? parentId;
  final int iconIndex, colorValue;
}

class CategoryInfo {
  const CategoryInfo({
    required this.id, required this.name, required this.type, required this.iconIndex,
    required this.colorValue, required this.sortOrder, this.parentId,
  });
  final int id, iconIndex, colorValue, sortOrder;
  final int? parentId;
  final String name;
  final TxType type;
}

class TxDraft {
  TxDraft({
    required this.type, required this.date, required this.amount,
    required this.accountId, this.toAccountId, this.categoryId,
    this.feeMinor = 0, this.note, this.description,
    this.tagIds = const [], this.photoPaths = const [], this.recurrence,
  });
  final TxType type;
  final DateTime date;
  final int amount, accountId;
  final int? toAccountId, categoryId;
  final int feeMinor;
  final String? note, description;
  final List<int> tagIds;

  /// Relative paths of stored photos (see AttachmentFiles).
  final List<String> photoPaths;
  final RecurrenceDraft? recurrence;
}

class TxRecord {
  const TxRecord({
    required this.id, required this.type, required this.date, required this.amount,
    required this.accountId, this.toAccountId, this.categoryId,
    this.feeMinor = 0, this.note, this.description,
    this.bookmarked = false, this.recurringRuleId,
  });
  final int id, amount, accountId, feeMinor;
  final TxType type;
  final DateTime date;
  final int? toAccountId, categoryId, recurringRuleId;
  final String? note, description;
  final bool bookmarked;
}

class TxDetail {
  const TxDetail({
    required this.record, this.tagIds = const [], this.photoPaths = const [],
    this.frequency, this.installmentsTotal,
  });
  final TxRecord record;
  final List<int> tagIds;
  final List<String> photoPaths;

  /// Set when the transaction belongs to a repeat rule.
  final Frequency? frequency;
  final int? installmentsTotal;
}

class TagInfo {
  const TagInfo({required this.id, required this.name});
  final int id;
  final String name;
}

/// A monthly budget. [categoryId] == null is the overall (total) budget.
class BudgetInfo {
  const BudgetInfo({required this.id, required this.amount, this.categoryId});
  final int id, amount;
  final int? categoryId;
}

class RecurringInfo {
  const RecurringInfo({
    required this.id, required this.type, required this.amount, required this.accountId,
    required this.frequency, required this.occurrences, required this.nextDate, required this.paused,
    this.toAccountId, this.categoryId, this.feeMinor = 0, this.note, this.installmentsTotal,
  });
  final int id, amount, accountId, occurrences, feeMinor;
  final TxType type;
  final int? toAccountId, categoryId, installmentsTotal;
  final String? note;
  final Frequency frequency;
  final DateTime nextDate;
  final bool paused;

  /// An installment plan whose last payment has been made.
  bool get isFinished => installmentsTotal != null && occurrences >= installmentsTotal!;
}
