import 'package:drift/drift.dart';

enum TxType { income, expense, transfer }

enum AccountKind { asset, card }

/// What a plan is. Loans come first; circles and coops are added in later phases.
enum PlanKind { loanBorrowed, loanLent, circle, coop }

/// How interest on a loan is worked out.
enum InterestType { none, flat, reducing }

/// How often a plan's instalments or contributions fall due.
enum PlanFrequency { weekly, biweekly, monthly }

/// What a [PlanEntries] row stands for.
enum PlanEntryKind {
  instalment,
  extra,

  /// Circle: what you put in for a round.
  contribution,

  /// Circle: the pot you receive on your turn.
  payout,

  /// Circle you run: what another member owes for a round.
  memberDue,

  /// Coop: money you put in outside the regular schedule.
  deposit,

  /// Coop: money you took out.
  withdrawal,

  /// Coop: a dividend or patronage refund; see [PlanBucket].
  dividend,

  /// Loans: interest the lender waived on instalments paid early. Shares the transaction of the
  /// instalment it belongs to, so it goes when that payment is undone. Posts nothing itself.
  rebate,
}

/// Where coop money sits. Dividends can also be [paidOut] to your own account instead.
class PlanBucket {
  static const shareCapital = 0;
  static const savings = 1;
  static const paidOut = 2;
}

class AccountGroups extends Table {
  IntColumn get id => integer().autoIncrement()();
  TextColumn get name => text()();
  IntColumn get kind => intEnum<AccountKind>()();
  IntColumn get sortOrder => integer().withDefault(const Constant(0))();
}

class Accounts extends Table {
  IntColumn get id => integer().autoIncrement()();
  IntColumn get groupId => integer().references(AccountGroups, #id)();
  TextColumn get name => text()();
  IntColumn get openingBalance => integer().withDefault(const Constant(0))(); // minor units
  TextColumn get description => text().nullable()();
  BoolColumn get hidden => boolean().withDefault(const Constant(false))();
  BoolColumn get includeInTotals => boolean().withDefault(const Constant(true))();
  IntColumn get sortOrder => integer().withDefault(const Constant(0))();
  // Card-only: billing cycle tracking.
  IntColumn get statementDay => integer().nullable()(); // day of month the statement closes
  IntColumn get paymentDueDay => integer().nullable()();
  IntColumn get creditLimit => integer().nullable()(); // minor units
  /// Inactivity alert: warn when nothing has been logged for this many days (null = no alert).
  IntColumn get inactivityDays => integer().nullable()();
  /// When the alert was switched on, so an account with no transactions yet counts from then.
  DateTimeColumn get inactivitySince => dateTime().nullable()();
}

class Categories extends Table {
  IntColumn get id => integer().autoIncrement()();
  IntColumn get parentId => integer().nullable().references(Categories, #id)();
  TextColumn get name => text()();
  IntColumn get type => intEnum<TxType>()(); // income or expense only
  IntColumn get iconCode => integer().withDefault(const Constant(0))();
  IntColumn get colorValue => integer().withDefault(const Constant(0xFFFF6B5E))();
  IntColumn get sortOrder => integer().withDefault(const Constant(0))();
}

class Tags extends Table {
  IntColumn get id => integer().autoIncrement()();
  TextColumn get name => text()();
}

/// One logical transaction. For transfers, [accountId] is the source,
/// [toAccountId] the destination, and [feeMinor] is part of the transfer
/// (source is debited amount + fee; destination is credited amount).
///
/// Indexes keep the lookups the app does all the time fast once there are years of history: by
/// date (a month, a week), by account (balances, an account's page, deleting an account), by
/// category and by event.
@TableIndex(name: 'idx_transactions_date', columns: {#date})
@TableIndex(name: 'idx_transactions_account', columns: {#accountId})
@TableIndex(name: 'idx_transactions_to_account', columns: {#toAccountId})
@TableIndex(name: 'idx_transactions_category', columns: {#categoryId})
@TableIndex(name: 'idx_transactions_event', columns: {#eventId})
class Transactions extends Table {
  IntColumn get id => integer().autoIncrement()();
  IntColumn get type => intEnum<TxType>()();
  DateTimeColumn get date => dateTime()();
  IntColumn get amount => integer()(); // minor units, always positive
  IntColumn get accountId => integer().references(Accounts, #id)();
  IntColumn get toAccountId => integer().nullable().references(Accounts, #id)();
  IntColumn get categoryId => integer().nullable().references(Categories, #id)();
  IntColumn get feeMinor => integer().withDefault(const Constant(0))();
  TextColumn get note => text().nullable()();
  TextColumn get description => text().nullable()();
  BoolColumn get bookmarked => boolean().withDefault(const Constant(false))();
  IntColumn get recurringRuleId => integer().nullable()();

  /// The planned event this expense counts towards, and optionally one of its budget items.
  /// Plain ids (not foreign keys): the event repository unlinks them when an event or item goes.
  IntColumn get eventId => integer().nullable()();
  IntColumn get eventItemId => integer().nullable()();

  /// Set when the transaction was made in another currency. [amount] is always in the main
  /// currency (so budgets, balances and charts need no conversion); these keep what was actually
  /// paid: the amount in minor units of [foreignCurrency] (a code such as "USD") and the rate that
  /// turned it into [amount] (main currency per 1 foreign unit, as on the transaction's date).
  IntColumn get foreignAmount => integer().nullable()();
  TextColumn get foreignCurrency => text().nullable()();
  RealColumn get fxRate => real().nullable()();
  DateTimeColumn get createdAt => dateTime().withDefault(currentDateAndTime)();
}

@TableIndex(name: 'idx_transaction_tags_tag', columns: {#tagId})
class TransactionTags extends Table {
  IntColumn get transactionId => integer().references(Transactions, #id, onDelete: KeyAction.cascade)();
  IntColumn get tagId => integer().references(Tags, #id, onDelete: KeyAction.cascade)();
  @override
  Set<Column> get primaryKey => {transactionId, tagId};
}

class Budgets extends Table {
  IntColumn get id => integer().autoIncrement()();
  IntColumn get categoryId => integer().nullable().references(Categories, #id)(); // null = overall
  IntColumn get amount => integer()(); // monthly, minor units
}

/// A one-off planned event (birthday, wedding, trip) with its own budget. Not repeating, and
/// separate from the monthly [Budgets].
class Events extends Table {
  IntColumn get id => integer().autoIncrement()();
  TextColumn get name => text()();
  DateTimeColumn get startDate => dateTime()(); // date only
  DateTimeColumn get endDate => dateTime()(); // date only, inclusive; same as startDate for one day
  IntColumn get iconIndex => integer().withDefault(const Constant(0))();
  IntColumn get colorValue => integer().withDefault(const Constant(0xFF2EC4B6))();

  /// When true, spending linked to this event is left out of the monthly budget figures.
  BoolColumn get excludeFromMonthly => boolean().withDefault(const Constant(false))();

  /// Set by hand when the event is over and done with. A finished event is left out of the event
  /// picker (so the list stays short) but keeps its transactions and shows under "Finished".
  BoolColumn get finished => boolean().withDefault(const Constant(false))();
}

/// One thing to budget for inside an event (venue, food, flights...).
class EventItems extends Table {
  IntColumn get id => integer().autoIncrement()();
  IntColumn get eventId => integer().references(Events, #id, onDelete: KeyAction.cascade)();
  TextColumn get name => text()();
  IntColumn get amount => integer()(); // minor units
  IntColumn get sortOrder => integer().withDefault(const Constant(0))();

  /// Set when the item is an expense category: spending in that category (or its subcategories)
  /// on the event counts towards it automatically. Null for a custom item.
  IntColumn get categoryId => integer().nullable()();
}

/// Something the user is saving up for. The saved amount is the sum of its [GoalContributions]; a
/// goal never touches account balances.
class Goals extends Table {
  IntColumn get id => integer().autoIncrement()();
  TextColumn get name => text()();
  IntColumn get target => integer()(); // minor units
  DateTimeColumn get targetDate => dateTime().nullable()(); // date only; null = no deadline
  IntColumn get iconIndex => integer().withDefault(const Constant(0))();
  IntColumn get colorValue => integer().withDefault(const Constant(0xFF2EC4B6))();
  DateTimeColumn get createdAt => dateTime().withDefault(currentDateAndTime)();

  /// The account whose balance is the goal's progress; null = progress is what was put towards it by hand.
  IntColumn get accountId => integer().nullable().references(Accounts, #id, onDelete: KeyAction.setNull)();
}

/// Money put towards a goal (positive) or taken back out of it (negative), minor units.
class GoalContributions extends Table {
  IntColumn get id => integer().autoIncrement()();
  IntColumn get goalId => integer().references(Goals, #id, onDelete: KeyAction.cascade)();
  IntColumn get amount => integer()();
  DateTimeColumn get date => dateTime()(); // date only
  TextColumn get note => text().nullable()();
}

class RecurringRules extends Table {
  IntColumn get id => integer().autoIncrement()();
  IntColumn get type => intEnum<TxType>()();
  IntColumn get amount => integer()();
  IntColumn get accountId => integer().references(Accounts, #id)();
  IntColumn get toAccountId => integer().nullable().references(Accounts, #id)();
  IntColumn get categoryId => integer().nullable().references(Categories, #id)();
  TextColumn get note => text().nullable()();
  TextColumn get frequency => text()(); // daily | weekly | monthly | yearly
  IntColumn get installmentsTotal => integer().nullable()();
  DateTimeColumn get nextDate => dateTime()();

  /// Day of the month the repeats stick to (31 stays 31 even after February clamps to the 28th).
  IntColumn get anchorDay => integer().nullable()();

  /// Monthly "first Monday"-style repeats: which one (1-4, 5 = last) and which weekday (1 = Monday).
  /// Both null for a repeat on a fixed date.
  IntColumn get weekdayNth => integer().nullable()();
  IntColumn get weekdayDay => integer().nullable()();
  BoolColumn get paused => boolean().withDefault(const Constant(false))();
  IntColumn get feeMinor => integer().withDefault(const Constant(0))();

  /// How many transactions this rule has made so far, the first one included.
  IntColumn get occurrences => integer().withDefault(const Constant(1))();
}

@TableIndex(name: 'idx_attachments_transaction', columns: {#transactionId})
class Attachments extends Table {
  IntColumn get id => integer().autoIncrement()();
  IntColumn get transactionId => integer().references(Transactions, #id, onDelete: KeyAction.cascade)();
  TextColumn get localPath => text()();
}

/// Simple key/value settings (currency, monthly start day, FX rates, locale...).
class AppSettings extends Table {
  TextColumn get key => text()();
  TextColumn get value => text()();
  @override
  Set<Column> get primaryKey => {key};
}

/// A guided plan (loan, savings circle, coop) that sits on top of a real account. Every paid step
/// posts ordinary transactions, so balances and reports stay right.
class Plans extends Table {
  IntColumn get id => integer().autoIncrement()();
  IntColumn get kind => intEnum<PlanKind>()();
  TextColumn get name => text()();
  TextColumn get counterparty => text().nullable()(); // the lender, borrower or organiser
  TextColumn get note => text().nullable()();

  /// The account the plan keeps: what you owe (borrowed loan) or are owed (lent loan).
  IntColumn get accountId => integer().nullable().references(Accounts, #id, onDelete: KeyAction.setNull)();
  IntColumn get principal => integer().withDefault(const Constant(0))(); // minor units
  IntColumn get interestType => intEnum<InterestType>().withDefault(const Constant(0))();
  RealColumn get annualRate => real().withDefault(const Constant(0))(); // percent a year
  IntColumn get termCount => integer().withDefault(const Constant(0))();
  IntColumn get frequency => intEnum<PlanFrequency>().withDefault(const Constant(2))();
  DateTimeColumn get startDate => dateTime()(); // date only; the first due date
  IntColumn get upfrontFee => integer().withDefault(const Constant(0))(); // taken from the proceeds

  /// Circles: what each member puts in per round (the number of members is [termCount]), the round
  /// you take the pot in, whether you run the circle, and whether the receiver also pays that round.
  IntColumn get contribution => integer().withDefault(const Constant(0))();
  IntColumn get myTurn => integer().withDefault(const Constant(0))();
  BoolColumn get isOrganiser => boolean().withDefault(const Constant(false))();
  BoolColumn get receiverPays => boolean().withDefault(const Constant(true))();

  /// Coops: which [PlanBucket] the regular contribution (the amount is [contribution], 0 = none) goes to.
  IntColumn get contributionBucket => integer().withDefault(const Constant(0))();
  IntColumn get iconIndex => integer().withDefault(const Constant(0))();
  IntColumn get colorValue => integer().withDefault(const Constant(0xFF2EC4B6))();
  DateTimeColumn get createdAt => dateTime().withDefault(currentDateAndTime)();
}

/// One step of a plan's schedule. [amount] is the whole step; for a loan it splits into
/// [principalPart] and [interestPart]. A step is paid once [paid] is true; [transactionId] is the
/// transaction it posted (null for steps marked paid without one, e.g. an existing loan).
@TableIndex(name: 'idx_plan_entries_plan', columns: {#planId})
class PlanEntries extends Table {
  IntColumn get id => integer().autoIncrement()();
  IntColumn get planId => integer().references(Plans, #id, onDelete: KeyAction.cascade)();
  IntColumn get seq => integer()(); // 1-based position in the schedule
  IntColumn get kind => intEnum<PlanEntryKind>().withDefault(const Constant(0))();
  DateTimeColumn get dueDate => dateTime()(); // date only
  IntColumn get amount => integer()();
  IntColumn get principalPart => integer().withDefault(const Constant(0))();
  IntColumn get interestPart => integer().withDefault(const Constant(0))();
  BoolColumn get paid => boolean().withDefault(const Constant(false))();
  DateTimeColumn get paidDate => dateTime().nullable()();
  /// Plain ids (not foreign keys): deleting a transaction reverts the entry, see unlinkPlanEntries.
  IntColumn get transactionId => integer().nullable()();
  IntColumn get interestTransactionId => integer().nullable()();

  /// Circle you run: the member this step is about (a [PlanMembers] id), and whether you covered it
  /// out of your own pocket when they did not pay (then they owe you; [transactionId] is the cover and
  /// [interestTransactionId] the repayment).
  IntColumn get memberId => integer().nullable()();
  BoolColumn get covered => boolean().withDefault(const Constant(false))();

  /// Coops: the [PlanBucket] this step is for.
  IntColumn get bucket => integer().withDefault(const Constant(0))();
}

/// Someone in a circle you run: their name and the round they take the pot.
@TableIndex(name: 'idx_plan_members_plan', columns: {#planId})
class PlanMembers extends Table {
  IntColumn get id => integer().autoIncrement()();
  IntColumn get planId => integer().references(Plans, #id, onDelete: KeyAction.cascade)();
  TextColumn get name => text()();
  IntColumn get turn => integer()();
}
