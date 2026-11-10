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
  DateTimeColumn get createdAt => dateTime().withDefault(currentDateAndTime)();
}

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
  BoolColumn get paused => boolean().withDefault(const Constant(false))();
  IntColumn get feeMinor => integer().withDefault(const Constant(0))();

  /// How many transactions this rule has made so far, the first one included.
  IntColumn get occurrences => integer().withDefault(const Constant(1))();
}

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
