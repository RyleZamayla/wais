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
  /// Switches the inactivity alert of an account on ([days] and [since]) or off (both null).
  Future<void> setInactivityAlert(int id, {int? days, DateTime? since});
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

/// What to do with an event's transactions when the event is deleted.
enum EventDeleteMode {
  /// The event goes; its transactions stay as ordinary, unlinked transactions.
  keepTransactions,

  /// The event and every transaction linked to it (and their photos) go.
  withTransactions,
}

abstract class EventRepository {
  /// Soonest start date first.
  Stream<List<EventInfo>> watchAll();
  Stream<List<EventItemInfo>> watchAllItems();

  /// Creates the event and returns its id. Budget items are added afterwards with [saveItem].
  Future<int> add(EventDraft draft);
  Future<void> update(int id, EventDraft draft);

  /// Marks the event finished (or open again). Nothing else about it changes.
  Future<void> setFinished(int id, bool finished);

  /// Adds an item ([itemId] null) or changes one.
  Future<int> saveItem(int eventId, {int? itemId, required String name, required int amount, int? categoryId});

  /// Removes the item. Transactions that used it stay linked to the event, without an item.
  Future<void> deleteItem(int itemId);

  /// Deletes the event, see [EventDeleteMode].
  Future<void> delete(int id, {required EventDeleteMode mode});

  /// Deletes every transaction linked to the event (and their photos) but keeps the event
  /// and its budget items. Returns how many were deleted.
  Future<int> deleteTransactions(int eventId);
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
    this.inactivityDays, this.inactivitySince,
  });
  final int id, groupId, openingBalance, balance;
  final String name;
  final String? description;
  final bool hidden, includeInTotals;
  final int? statementDay, paymentDueDay, creditLimit;
  /// Alert after this many days without a transaction; null when the alert is off.
  final int? inactivityDays;
  final DateTime? inactivitySince;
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
    this.eventId, this.eventItemId,
    this.foreignAmount, this.foreignCurrency, this.fxRate,
  });
  final TxType type;
  final DateTime date;

  /// [amount] is in the main currency. When the transaction was made in another currency, that is
  /// [foreignAmount] of [foreignCurrency] (minor units, a code such as "USD") at [fxRate].
  final int? foreignAmount;
  final String? foreignCurrency;
  final double? fxRate;
  final int amount, accountId;
  final int? toAccountId, categoryId;
  final int feeMinor;
  final String? note, description;
  final List<int> tagIds;

  /// Relative paths of stored photos (see AttachmentFiles).
  final List<String> photoPaths;
  final RecurrenceDraft? recurrence;

  /// The planned event (and budget item) this expense counts towards.
  final int? eventId, eventItemId;
}

class TxRecord {
  const TxRecord({
    required this.id, required this.type, required this.date, required this.amount,
    required this.accountId, this.toAccountId, this.categoryId,
    this.feeMinor = 0, this.note, this.description,
    this.bookmarked = false, this.recurringRuleId, this.eventId, this.eventItemId,
    this.foreignAmount, this.foreignCurrency, this.fxRate,
  });
  final int id, amount, accountId, feeMinor;

  /// Set when it was made in another currency; see [TxDraft.foreignAmount].
  final int? foreignAmount;
  final String? foreignCurrency;
  final double? fxRate;
  final TxType type;
  final DateTime date;
  final int? toAccountId, categoryId, recurringRuleId, eventId, eventItemId;
  final String? note, description;
  final bool bookmarked;
}

class TxDetail {
  const TxDetail({
    required this.record, this.tagIds = const [], this.photoPaths = const [],
    this.frequency, this.installmentsTotal, this.weekdayPattern,
  });
  final TxRecord record;
  final List<int> tagIds;
  final List<String> photoPaths;

  /// Set when the transaction belongs to a repeat rule.
  final Frequency? frequency;
  final int? installmentsTotal;
  final WeekdayPattern? weekdayPattern;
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

class EventDraft {
  EventDraft({required this.name, required this.startDate, required this.endDate, this.iconIndex = 0, this.colorValue = 0xFF2EC4B6, this.excludeFromMonthly = false});
  final String name;
  final DateTime startDate, endDate;
  final int iconIndex, colorValue;
  final bool excludeFromMonthly;
}

class EventInfo {
  const EventInfo({
    required this.id, required this.name, required this.startDate, required this.endDate,
    required this.iconIndex, required this.colorValue, required this.excludeFromMonthly,
    this.finished = false,
  });
  final int id, iconIndex, colorValue;
  final String name;
  final DateTime startDate, endDate;
  final bool excludeFromMonthly;

  /// Marked as done by the user: not offered in the event picker any more.
  final bool finished;

  /// True when [day] (date only) falls inside the event, both ends included.
  bool covers(DateTime day) => !day.isBefore(startDate) && !day.isAfter(endDate);
}

class EventItemInfo {
  const EventItemInfo({required this.id, required this.eventId, required this.name, required this.amount, required this.sortOrder, this.categoryId});
  final int id, eventId, amount, sortOrder;
  final String name;

  /// The expense category this item stands for, or null for a custom item.
  final int? categoryId;
}

class RecurringInfo {
  const RecurringInfo({
    required this.id, required this.type, required this.amount, required this.accountId,
    required this.frequency, required this.occurrences, required this.nextDate, required this.paused,
    this.toAccountId, this.categoryId, this.feeMinor = 0, this.note, this.installmentsTotal,
    this.weekdayPattern,
  });
  final int id, amount, accountId, occurrences, feeMinor;
  final TxType type;
  final int? toAccountId, categoryId, installmentsTotal;
  final String? note;
  final Frequency frequency;
  final WeekdayPattern? weekdayPattern;
  final DateTime nextDate;
  final bool paused;

  /// An installment plan whose last payment has been made.
  bool get isFinished => installmentsTotal != null && occurrences >= installmentsTotal!;
}

// ---------------------------------------------------------------------------------------------
// Savings goals
// ---------------------------------------------------------------------------------------------

abstract class GoalRepository {
  /// Oldest first.
  Stream<List<GoalInfo>> watchAll();
  Stream<List<GoalContributionInfo>> watchContributions();

  Future<int> add(GoalDraft draft);
  Future<void> update(int id, GoalDraft draft);

  /// Deletes the goal and everything put towards it.
  Future<void> delete(int id);

  /// Puts money towards a goal ([amount] > 0) or takes some back out ([amount] < 0).
  Future<int> contribute(int goalId, {required int amount, required DateTime date, String? note});
  Future<void> deleteContribution(int id);
}

class GoalDraft {
  GoalDraft({required this.name, required this.target, this.targetDate, this.iconIndex = 0, this.colorValue = 0xFF2EC4B6, this.accountId});
  final String name;
  final int target;
  final DateTime? targetDate;
  final int iconIndex, colorValue;

  /// The account the goal follows; null = progress is counted from money put towards it by hand.
  final int? accountId;
}

class GoalInfo {
  const GoalInfo({
    required this.id, required this.name, required this.target, required this.iconIndex,
    required this.colorValue, required this.createdAt, this.targetDate, this.accountId,
  });
  final int id, target, iconIndex, colorValue;

  /// The account whose balance is this goal's progress, or null for a goal filled in by hand.
  final int? accountId;
  final String name;
  final DateTime? targetDate;
  final DateTime createdAt;
}

class GoalContributionInfo {
  const GoalContributionInfo({required this.id, required this.goalId, required this.amount, required this.date, this.note});
  final int id, goalId, amount;
  final DateTime date;
  final String? note;
}

// ---------------------------------------------------------------------------------------------
// Plans (loans now; circles and coops later)
// ---------------------------------------------------------------------------------------------

abstract class PlanRepository {
  /// Oldest first.
  Stream<List<PlanInfo>> watchAll();

  /// Every step of every plan, by plan then position.
  Stream<List<PlanEntryInfo>> watchEntries();

  /// Creates the loan, its account and its schedule; returns the plan id. For a new loan this also
  /// posts the release of the money, see [LoanDraft.existing].
  Future<int> createLoan(LoanDraft draft);

  /// Everyone in the circles you run.
  Stream<List<PlanMemberInfo>> watchMembers();

  /// Creates a savings circle, its account and its rounds; returns the plan id.
  Future<int> createCircle(CircleDraft draft);

  /// Circle you run: a member's payment for a round arrived in cash, nothing to post.
  Future<void> markMemberPaid(int entryId, {required DateTime date});

  /// Circle you run: the member did not pay, so you put the money in from [accountId]. They now owe you.
  Future<void> coverMember(int entryId, {required int accountId, required DateTime date});

  /// Circle you run: a member you covered pays you back into [accountId].
  Future<void> repayMember(int entryId, {required int accountId, required DateTime date});

  /// Creates a coop membership and its account; returns the plan id.
  Future<int> createCoop(CoopDraft draft);

  /// Coop: puts [amount] into [bucket] (a [PlanBucket]) from [accountId].
  Future<void> coopDeposit(int planId, {required int amount, required int bucket, required int accountId, required DateTime date});

  /// Coop: takes [amount] out of [bucket] into [accountId]. Capped at what the bucket holds.
  Future<void> coopWithdraw(int planId, {required int amount, required int bucket, required int accountId, required DateTime date});

  /// Coop: a dividend or patronage refund. [bucket] is where it goes: share capital or savings (it
  /// stays in the coop, [accountId] is ignored) or [PlanBucket.paidOut] (it lands in [accountId]).
  Future<void> coopDividend(int planId, {required int amount, required int bucket, int? accountId, required DateTime date});

  /// Coop: leaves out a regular contribution that is due, without paying it.
  Future<void> skipEntry(int entryId);

  /// Name, lender or borrower, note, icon and colour. The schedule is not changed.
  Future<void> updateDetails(int id, {required String name, String? counterparty, String? note, required int iconIndex, required int colorValue});

  /// Posts the step as real transactions between [accountId] (your own account) and the plan's
  /// account, and marks it paid. Does nothing if it is already paid.
  Future<void> payEntry(int entryId, {required int accountId, required DateTime date});

  /// Takes back a paid step (or a covered or repaid member round): its transactions are deleted and
  /// it goes back one stage.
  Future<void> undoEntry(int entryId);

  /// Pays [amount] of principal early. It comes off the end of the schedule, so the loan finishes
  /// sooner; steps that are no longer needed are removed. Capped at what is still owed.
  Future<void> payExtra(int planId, {required int amount, required int accountId, required DateTime date});

  /// Pays the next [count] unpaid instalments now (all of them settles the loan). [rebate] is interest
  /// the lender waives for paying early: it is taken off the interest you pay (or receive), spread over
  /// those instalments, and capped at their interest. The instalments are paid as scheduled otherwise.
  Future<void> payAhead(int planId, {required int count, required int rebate, required int accountId, required DateTime date});

  /// Deletes the plan and its schedule. Its account and every transaction stay.
  Future<void> delete(int id);
}

/// A loan to create. [existing] = a loan that is already running: nothing is posted, the first
/// [paidCount] steps are marked paid, and the account starts at what is still owed.
class LoanDraft {
  LoanDraft({
    required this.kind, required this.name, required this.principal, required this.terms,
    required this.frequency, required this.firstDueDate,
    this.interestType = InterestType.none, this.annualRate = 0, this.upfrontFee = 0,
    this.counterparty, this.note, this.iconIndex = 0, this.colorValue = 0xFF2EC4B6,
    this.existing = false, this.paidCount = 0, this.releaseAccountId, this.releaseDate,
    this.capitalBuildUp = 0, this.coopPlanId, this.adoptAccountId,
  }) : assert(kind == PlanKind.loanBorrowed || kind == PlanKind.loanLent);
  final PlanKind kind;
  final String name;
  final String? counterparty, note;
  final int principal, terms, upfrontFee, iconIndex, colorValue;
  final InterestType interestType;
  final double annualRate;
  final PlanFrequency frequency;
  final DateTime firstDueDate;
  final bool existing;
  final int paidCount;

  /// A loan from a coop: part of the proceeds goes to the coop plan [coopPlanId] as share capital
  /// instead of to you (a "capital build-up" deduction). New borrowed loans only.
  final int capitalBuildUp;
  final int? coopPlanId;

  /// Set up an account you already have (a loan from before plans existed) as this plan, instead of
  /// making a new one. Its balance and transactions are left alone and nothing is posted: the loan
  /// counts as already running, with [paidCount] instalments done. Not for loans from a coop.
  final int? adoptAccountId;

  /// New loans only: your account the money goes into (borrowed) or comes out of (lent), and when.
  final int? releaseAccountId;
  final DateTime? releaseDate;
}

/// A savings circle (paluwagan) to create. [members] people, one round each; [myTurn] is the round
/// you take the pot. [memberNames] (circle you run) maps the other rounds to the member's name.
/// [existing] = already running: nothing is posted, the first [doneRounds] rounds count as done.
class CircleDraft {
  CircleDraft({
    required this.name, required this.members, required this.contribution, required this.frequency,
    required this.firstDate, required this.myTurn,
    this.receiverPays = true, this.isOrganiser = false, this.memberNames = const {},
    this.organiser, this.note, this.iconIndex = 11, this.colorValue = 0xFF2EC4B6,
    this.existing = false, this.doneRounds = 0,
  });
  final String name;
  final int members, contribution, myTurn, iconIndex, colorValue, doneRounds;
  final PlanFrequency frequency;
  final DateTime firstDate;
  final bool receiverPays, isOrganiser, existing;
  final Map<int, String> memberNames; // round -> name
  final String? organiser, note;
}

/// A coop membership to create. A regular contribution is optional ([contribution] 0 = none); what you
/// already hold is entered as [openingShare] and [openingSavings] and posts nothing.
class CoopDraft {
  CoopDraft({
    required this.name, this.coopName, this.contribution = 0, this.contributionBucket = PlanBucket.shareCapital,
    this.frequency = PlanFrequency.monthly, this.firstDate, this.openingShare = 0, this.openingSavings = 0,
    this.note, this.iconIndex = 10, this.colorValue = 0xFF2EC4B6,
  });
  final String name;
  final String? coopName, note;
  final int contribution, contributionBucket, openingShare, openingSavings, iconIndex, colorValue;
  final PlanFrequency frequency;
  final DateTime? firstDate;
}

class PlanMemberInfo {
  const PlanMemberInfo({required this.id, required this.planId, required this.name, required this.turn});
  final int id, planId, turn;
  final String name;
}

class PlanInfo {
  const PlanInfo({
    required this.id, required this.kind, required this.name, required this.principal,
    required this.interestType, required this.annualRate, required this.termCount,
    required this.frequency, required this.startDate, required this.upfrontFee,
    required this.iconIndex, required this.colorValue, required this.createdAt,
    this.accountId, this.counterparty, this.note,
    this.contribution = 0, this.myTurn = 0, this.isOrganiser = false, this.receiverPays = true,
    this.contributionBucket = 0,
  });
  final int id, principal, termCount, upfrontFee, iconIndex, colorValue;

  /// Circles only; see [CircleDraft]. [termCount] is the number of members.
  final int contribution, myTurn;
  final bool isOrganiser, receiverPays;

  /// Coops: the [PlanBucket] the regular contribution goes to.
  final int contributionBucket;
  final PlanKind kind;
  final String name;
  final String? counterparty, note;
  final int? accountId;
  final InterestType interestType;
  final double annualRate;
  final PlanFrequency frequency;
  final DateTime startDate, createdAt;

  bool get isLoan => kind == PlanKind.loanBorrowed || kind == PlanKind.loanLent;
  bool get isCircle => kind == PlanKind.circle;
  bool get isCoop => kind == PlanKind.coop;
}

class PlanEntryInfo {
  const PlanEntryInfo({
    required this.id, required this.planId, required this.seq, required this.kind,
    required this.dueDate, required this.amount, required this.principalPart,
    required this.interestPart, required this.paid, this.paidDate, this.transactionId,
    this.memberId, this.covered = false, this.bucket = 0,
  });

  /// Circle you run: the member this step is about, and whether you covered their share.
  final int? memberId;
  final bool covered;

  /// Coops: the [PlanBucket] this step is for.
  final int bucket;
  final int id, planId, seq, amount, principalPart, interestPart;
  final PlanEntryKind kind;
  final DateTime dueDate;
  final bool paid;
  final DateTime? paidDate;
  final int? transactionId;
}
