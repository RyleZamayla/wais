import 'package:drift/drift.dart';
import 'package:drift_flutter/drift_flutter.dart';

import 'defaults.dart';
import 'recurring_backfill.dart';
import 'tables.dart';

part 'database.g.dart';

@DriftDatabase(tables: [
  AccountGroups, Accounts, Categories, Tags, Transactions,
  TransactionTags, Budgets, Events, EventItems, Goals, GoalContributions, Plans, PlanEntries, PlanMembers, RecurringRules, Attachments, AppSettings,
])
class AppDatabase extends _$AppDatabase {
  AppDatabase([QueryExecutor? executor])
      // The file name stays 'cashcompass' (the app's first name) so existing data survives the rename.
      : super(executor ?? driftDatabase(name: const bool.fromEnvironment('PERF_DATA') ? 'cashcompass_perf' : 'cashcompass'));

  /// Bump when tables change, and add a step in [migration].
  @override
  int get schemaVersion => 15;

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
          // v4: planned events with budget items, and transactions that can link to them.
          if (from < 4) {
            await m.createTable(events);
            await m.createTable(eventItems);
            await m.addColumn(transactions, transactions.eventId);
            await m.addColumn(transactions, transactions.eventItemId);
          }
          // v5: an event budget item can be an expense category.
          if (from < 5) await m.addColumn(eventItems, eventItems.categoryId);
          // v6: a monthly repeat can follow a weekday ("first Monday") instead of a date.
          if (from < 6) {
            await m.addColumn(recurringRules, recurringRules.weekdayNth);
            await m.addColumn(recurringRules, recurringRules.weekdayDay);
          }
          // v7: a transaction can be made in another currency, with the rate of its date.
          if (from < 7) {
            await m.addColumn(transactions, transactions.foreignAmount);
            await m.addColumn(transactions, transactions.foreignCurrency);
            await m.addColumn(transactions, transactions.fxRate);
          }
          // v8: savings goals and what has been put towards them.
          if (from < 8) {
            await m.createTable(goals);
            await m.createTable(goalContributions);
          }
          // v9: a goal can follow an account's balance.
          if (from < 9) await m.addColumn(goals, goals.accountId);
          // v10: an account can warn when it has had no transactions for a while.
          if (from < 10) {
            await m.addColumn(accounts, accounts.inactivityDays);
            await m.addColumn(accounts, accounts.inactivitySince);
          }
          // v11: an event can be marked finished, which hides it from the event picker.
          if (from < 11) await m.addColumn(events, events.finished);
          // v12: indexes, so lookups by date, account, category and event do not scan every row.
          if (from < 12) {
            await m.createIndex(idxTransactionsDate);
            await m.createIndex(idxTransactionsAccount);
            await m.createIndex(idxTransactionsToAccount);
            await m.createIndex(idxTransactionsCategory);
            await m.createIndex(idxTransactionsEvent);
            await m.createIndex(idxTransactionTagsTag);
            await m.createIndex(idxAttachmentsTransaction);
          }
          // v13: plans (loans first) and their schedules.
          if (from < 13) {
            await m.createTable(plans);
            await m.createTable(planEntries);
            await customStatement('CREATE INDEX IF NOT EXISTS idx_plan_entries_plan ON plan_entries (plan_id)');
          }
          // v14: savings circles: their settings, who is in them and who owes what. A database that
          // is older than v13 gets the plan tables from the step above, which already have these
          // columns (createTable uses the current definition), so only v13 needs them added.
          if (from < 14) {
            if (from >= 13) {
              await m.addColumn(plans, plans.contribution);
              await m.addColumn(plans, plans.myTurn);
              await m.addColumn(plans, plans.isOrganiser);
              await m.addColumn(plans, plans.receiverPays);
              await m.addColumn(planEntries, planEntries.memberId);
              await m.addColumn(planEntries, planEntries.covered);
            }
            await m.createTable(planMembers);
            await customStatement('CREATE INDEX IF NOT EXISTS idx_plan_members_plan ON plan_members (plan_id)');
          }
          // v15: coops: which bucket a contribution goes to. Older files than v14 get these columns
          // from the plan tables created above (createTable uses the current definition).
          if (from < 15 && from >= 13) {
            await m.addColumn(plans, plans.contributionBucket);
            await m.addColumn(planEntries, planEntries.bucket);
          }
        },
        beforeOpen: (details) async {
          await customStatement('PRAGMA foreign_keys = ON');
          await insertDefaultsIfNeeded(this);
        },
      );
}
