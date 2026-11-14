import 'package:flutter_test/flutter_test.dart';
import 'package:wais/core/db/drift_repositories.dart';
import 'package:wais/core/db/repositories.dart';
import 'package:wais/core/db/tables.dart';
import 'package:wais/core/utils/weekly_recap.dart';

import 'helpers/app_harness.dart';

TxRecord spend(int amount, DateTime date, {int? category, TxType type = TxType.expense}) =>
    TxRecord(id: 1, type: type, date: date, amount: amount, accountId: 1, categoryId: category);

CategoryInfo cat(int id, String name, {int? parent}) =>
    CategoryInfo(id: id, name: name, type: TxType.expense, iconIndex: 0, colorValue: 0, sortOrder: 0, parentId: parent);

// 10 Nov 2026 is a Tuesday. With weeks starting Sunday, last week is 1-7 Nov and the one before 25-31 Oct.
final today = DateTime(2026, 11, 10);

WeeklyRecap? recapOf(List<TxRecord> txs, {List<CategoryInfo> cats = const [], List<BudgetInfo> budgets = const [], int firstWeekday = DateTime.sunday}) =>
    computeWeeklyRecap(transactions: txs, categories: cats, budgets: budgets, today: today, firstWeekday: firstWeekday);

void main() {
  group('weekly recap logic', () {
    test('nothing spent last week means no recap', () {
      expect(recapOf(const []), isNull);
      expect(recapOf([spend(500, DateTime(2026, 11, 9))]), isNull); // this week does not count
      expect(recapOf([spend(500, DateTime(2026, 11, 3), type: TxType.income), spend(500, DateTime(2026, 11, 3), type: TxType.transfer)]), isNull);
    });

    test('totals last week and compares it with the week before', () {
      final r = recapOf([
        spend(20000, DateTime(2026, 11, 1)),
        spend(10000, DateTime(2026, 11, 7, 23)),
        spend(20000, DateTime(2026, 10, 25)),
        spend(99999, DateTime(2026, 10, 24)), // two weeks before: ignored
      ])!;
      expect(r.weekStart, DateTime(2026, 11, 1));
      expect(r.weekEnd, DateTime(2026, 11, 7));
      expect(r.spent, 30000);
      expect(r.previousSpent, 20000);
      expect(r.changePercent, 50);
    });

    test('small changes read as the same, and no earlier week means no comparison', () {
      expect(recapOf([spend(10100, DateTime(2026, 11, 2)), spend(10000, DateTime(2026, 10, 27))])!.changePercent, 0);
      expect(recapOf([spend(5000, DateTime(2026, 11, 2)), spend(10000, DateTime(2026, 10, 27))])!.changePercent, -50);
      expect(recapOf([spend(5000, DateTime(2026, 11, 2))])!.changePercent, isNull);
    });

    test('weeks follow the first-weekday setting', () {
      // Monday weeks: last week is 2-8 Nov. 8 Nov (Sunday) counts, 1 Nov does not.
      final r = recapOf([spend(100, DateTime(2026, 11, 8)), spend(900, DateTime(2026, 11, 1))], firstWeekday: DateTime.monday)!;
      expect(r.weekStart, DateTime(2026, 11, 2));
      expect(r.spent, 100);
      expect(r.previousSpent, 900);
    });

    test('the top category rolls subcategories up into their parent and ignores uncategorised spending', () {
      final cats = [cat(1, 'Food'), cat(2, 'Coffee', parent: 1), cat(3, 'Transport')];
      final r = recapOf([
        spend(3000, DateTime(2026, 11, 2), category: 2),
        spend(2000, DateTime(2026, 11, 3), category: 1),
        spend(4000, DateTime(2026, 11, 4), category: 3),
        spend(9000, DateTime(2026, 11, 5)),
      ], cats: cats)!;
      expect(r.topCategoryId, 1);
      expect(r.topCategorySpent, 5000);
      expect(recapOf([spend(9000, DateTime(2026, 11, 5))])!.topCategoryId, isNull);
    });

    test('shows how the month is going against the budget, if there is one', () {
      final txs = [spend(30000, DateTime(2026, 11, 2)), spend(10000, DateTime(2026, 11, 9)), spend(77777, DateTime(2026, 10, 30))];
      expect(recapOf(txs)!.budget, isNull);
      final b = recapOf(txs, budgets: const [BudgetInfo(id: 1, amount: 100000)])!.budget!;
      expect(b.spent, 40000); // November only
      expect(b.remaining, 60000);
    });
  });

  testWidgets('the recap card shows last week, and closing it keeps it away until next week', (tester) async {
    final h = await bootApp(tester); // the test clock reads 10 Nov 2026
    final ids = await seedAccounts(tester, h.db);
    final txs = DriftTransactionRepository(h.db, h.files);
    final food = await categoryId(tester, h.db, 'Food');
    await real(tester, () => txs.add(TxDraft(type: TxType.expense, date: DateTime(2026, 11, 2), amount: 30000, accountId: ids.wallet, categoryId: food)));
    await real(tester, () => txs.add(TxDraft(type: TxType.expense, date: DateTime(2026, 10, 27), amount: 20000, accountId: ids.wallet)));
    await real(tester, () => DriftBudgetRepository(h.db).replaceAll(overall: 100000, perCategory: {}));
    await settle(tester);

    expect(find.textContaining('Last week · Nov 1 – Nov 7'), findsOneWidget);
    expect(find.text('You spent ₱300.00'), findsOneWidget);
    expect(find.text('50% more than the week before'), findsOneWidget);
    expect(find.text('Most on Food: ₱300.00'), findsOneWidget);
    expect(find.text("₱700.00 left in this month's budget"), findsOneWidget);

    await tester.tap(find.byTooltip('Dismiss'));
    await settle(tester);
    expect(find.text('You spent ₱300.00'), findsNothing);

    // A new week brings a new recap.
    h.clock.now = DateTime(2026, 11, 16, 9);
    await real(tester, () => txs.add(TxDraft(type: TxType.expense, date: DateTime(2026, 11, 10), amount: 15000, accountId: ids.wallet)));
    await settle(tester);
    expect(find.text('You spent ₱150.00'), findsOneWidget);
    await finish(tester);
  });
}
