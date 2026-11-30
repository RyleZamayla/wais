import 'package:drift/drift.dart';

enum TxType { income, expense, transfer }

enum AccountKind { asset, card }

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
