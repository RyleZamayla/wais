import 'package:cashcompass/core/db/database.dart';
import 'package:cashcompass/core/db/drift_repositories.dart';
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  late AppDatabase db;
  late DriftBudgetRepository repo;
  setUp(() {
    db = AppDatabase(NativeDatabase.memory());
    repo = DriftBudgetRepository(db);
  });
  tearDown(() => db.close());

  test('replaceAll stores the overall budget and the category budgets', () async {
    await repo.replaceAll(overall: 2000000, perCategory: {1: 500000, 2: 150000});
    final all = await repo.watchAll().first;
    expect(all.length, 3);
    expect(all.singleWhere((b) => b.categoryId == null).amount, 2000000);
    expect({for (final b in all.where((b) => b.categoryId != null)) b.categoryId!: b.amount}, {1: 500000, 2: 150000});
  });

  test('zero, negative and missing amounts mean no budget', () async {
    await repo.replaceAll(overall: 0, perCategory: {1: 0, 2: -5, 3: 700});
    final all = await repo.watchAll().first;
    expect(all.map((b) => (b.categoryId, b.amount)), [(3, 700)]);
    await repo.replaceAll(perCategory: {});
    expect(await repo.watchAll().first, isEmpty);
  });

  test('it replaces what was there before, it does not add to it', () async {
    await repo.replaceAll(overall: 1000, perCategory: {1: 100});
    await repo.replaceAll(overall: 2000, perCategory: {2: 200});
    final all = await repo.watchAll().first;
    expect(all.map((b) => (b.categoryId, b.amount)).toSet(), {(null, 2000), (2, 200)});
  });
}
