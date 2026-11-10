import 'package:drift/drift.dart';

import 'database.dart';

/// Upgrade from v2: rules created before the anchor day existed take it from the day of their
/// first transaction (falling back to the day of their next date).
Future<void> backfillRecurringAnchors(AppDatabase db) async {
  final rules = await db.select(db.recurringRules).get();
  for (final r in rules) {
    final first = await (db.select(db.transactions)
          ..where((t) => t.recurringRuleId.equals(r.id))
          ..orderBy([(t) => OrderingTerm(expression: t.date)])
          ..limit(1))
        .getSingleOrNull();
    final day = (first?.date ?? r.nextDate).day;
    await (db.update(db.recurringRules)..where((x) => x.id.equals(r.id))).write(RecurringRulesCompanion(anchorDay: Value(day)));
  }
}
