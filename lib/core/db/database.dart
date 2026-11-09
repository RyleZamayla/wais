import 'package:drift/drift.dart';
import 'package:drift_flutter/drift_flutter.dart';

import 'defaults.dart';
import 'tables.dart';

part 'database.g.dart';

@DriftDatabase(tables: [
  AccountGroups, Accounts, Categories, Tags, Transactions,
  TransactionTags, Budgets, RecurringRules, Attachments, AppSettings,
])
class AppDatabase extends _$AppDatabase {
  AppDatabase([QueryExecutor? executor])
      : super(executor ?? driftDatabase(name: 'cashcompass'));

  /// Bump when tables change, and add a step in [migration].
  @override
  int get schemaVersion => 1;

  @override
  MigrationStrategy get migration => MigrationStrategy(
        onCreate: (m) => m.createAll(),
        onUpgrade: (m, from, to) async {
          // Add stepwise migrations here, e.g. if (from < 2) { ... }
        },
        beforeOpen: (details) async {
          await customStatement('PRAGMA foreign_keys = ON');
          await insertDefaultsIfNeeded(this);
        },
      );
}
