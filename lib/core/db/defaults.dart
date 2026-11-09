import 'package:drift/drift.dart';

import 'database.dart';
import 'tables.dart';

/// First-run data: the three account groups and a starter set of categories.
/// Runs once (guarded by a settings flag) and never overwrites existing data.
Future<void> insertDefaultsIfNeeded(AppDatabase db) async {
  final flag = await (db.select(db.appSettings)..where((s) => s.key.equals('defaults_seeded'))).getSingleOrNull();
  if (flag != null) return;

  Future<bool> isEmpty(TableInfo t) async =>
      (await (db.selectOnly(t)..addColumns([countAll()])).map((r) => r.read(countAll())).getSingle()) == 0;

  if (await isEmpty(db.accountGroups) && await isEmpty(db.accounts)) {
    await insertDefaultGroups(db);
  }
  if (await isEmpty(db.categories)) {
    await insertDefaultCategories(db);
  }
  await db.into(db.appSettings).insertOnConflictUpdate(AppSettingsCompanion.insert(key: 'defaults_seeded', value: '1'));
}

/// Default account groups, in display order. All are editable in More > Accounts Setting.
const List<(String, AccountKind)> kDefaultGroups = [
  ('Cash', AccountKind.asset),
  ('Accounts', AccountKind.asset),
  ('Card', AccountKind.card),
  ('Debit Card', AccountKind.asset),
  ('Savings', AccountKind.asset),
  ('Top-up/Prepaid', AccountKind.asset),
  ('Investments', AccountKind.asset),
  ('Overdrafts', AccountKind.asset),
  ('Loan and Insurance', AccountKind.asset),
  ('Others', AccountKind.asset),
];

Future<void> insertDefaultGroups(AppDatabase db) async {
  for (var i = 0; i < kDefaultGroups.length; i++) {
    await db.into(db.accountGroups).insert(AccountGroupsCompanion.insert(
        name: kDefaultGroups[i].$1, kind: kDefaultGroups[i].$2, sortOrder: Value(i)));
  }
}

/// Upgrade from v1: adds the groups introduced in v2 (everything after the original
/// Cash/Accounts/Card) unless a group with that name (case-insensitive) already exists.
/// The original three are never re-added, so a user's renames are respected.
Future<void> addMissingDefaultGroups(AppDatabase db) async {
  final existing = await db.select(db.accountGroups).get();
  final names = existing.map((g) => g.name.trim().toLowerCase()).toSet();
  var order = existing.fold<int>(-1, (m, g) => g.sortOrder > m ? g.sortOrder : m) + 1;
  for (final (name, kind) in kDefaultGroups.skip(3)) {
    if (names.contains(name.toLowerCase())) continue;
    await db.into(db.accountGroups).insert(AccountGroupsCompanion.insert(name: name, kind: kind, sortOrder: Value(order++)));
  }
}

/// (name, icon index into kCategoryIcons, colour). Own palette, not copied from other apps.
Future<void> insertDefaultCategories(AppDatabase db) async {
  const income = [
    ('Salary', 11, 0xFF3DDC97), ('Bonus', 12, 0xFF2EC4B6), ('Investments', 13, 0xFF6C7BFF), ('Other', 22, 0xFF90A4AE),
  ];
  const expense = [
    ('Food', 0, 0xFFFFB454), ('Transport', 1, 0xFF4FC3F7), ('Shopping', 2, 0xFFF783AC), ('Bills', 3, 0xFFF0647E),
    ('Health', 4, 0xFF3DDC97), ('Entertainment', 5, 0xFFB78CFF), ('Home', 6, 0xFF2EC4B6), ('Other', 22, 0xFF90A4AE),
  ];
  Future<void> put(List<(String, int, int)> items, TxType type) async {
    for (var i = 0; i < items.length; i++) {
      await db.into(db.categories).insert(CategoriesCompanion.insert(
          name: items[i].$1, type: type, iconCode: Value(items[i].$2), colorValue: Value(items[i].$3), sortOrder: Value(i)));
    }
  }

  await put(income, TxType.income);
  await put(expense, TxType.expense);
}
