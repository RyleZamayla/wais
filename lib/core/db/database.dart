import 'package:drift/drift.dart';
import 'package:drift_flutter/drift_flutter.dart';

import 'defaults.dart';
import 'recurring_backfill.dart';
import 'tables.dart';

part 'database.g.dart';

@DriftDatabase(tables: [
  AccountGroups, Accounts, Categories, Tags, Transactions,
  TransactionTags, Budgets, RecurringRules, Attachments, AppSettings,
])
class AppDatabase extends _$AppDatabase {
  AppDatabase([QueryExecutor? executor])
      // The file name stays 'cashcompass' (the app's first name) so existing data survives the rename.
      : super(executor ?? driftDatabase(name: 'cashcompass'));

  /// Bump when tables change, and add a step in [migration].
  @override
  int get schemaVersion => 3;

  @override
  MigrationStrategy get migration => MigrationStrategy(
        onCreate: (m) => m.createAll(),
        onUpgrade: (m, from, to) async {
          // v2: more default account groups (no table changes).
          if (from < 2) await addMissingDefaultGroups(this);
          // v3: repeat rules get an anchor day, a paused flag, a fee and an occurrence count.
          if (from < 3) {
            await m.addColumn(recurringRules, recurringRules.anchorDay);
            await m.addColumn(recurringRules, recurringRules.paused);
            await m.addColumn(recurringRules, recurringRules.feeMinor);
            await m.addColumn(recurringRules, recurringRules.occurrences);
            await backfillRecurringAnchors(this);
          }
        },
        beforeOpen: (details) async {
          await customStatement('PRAGMA foreign_keys = ON');
          await insertDefaultsIfNeeded(this);
        },
      );
}
