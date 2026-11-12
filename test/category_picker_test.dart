import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:wais/core/db/drift_repositories.dart';
import 'package:wais/core/db/repositories.dart';
import 'package:wais/core/db/tables.dart';

import 'helpers/app_harness.dart';

void main() {
  testWidgets('the category sheet tells main categories from subcategories and marks the choice', (tester) async {
    final h = await bootApp(tester);
    await seedAccounts(tester, h.db);
    final cats = DriftCategoryRepository(h.db);
    final food = await categoryId(tester, h.db, 'Food');
    final transport = await categoryId(tester, h.db, 'Transport');
    await real(tester, () => cats.add(CategoryDraft(name: 'Groceries', type: TxType.expense, parentId: food)));
    await real(tester, () => cats.add(CategoryDraft(name: 'Dining out', type: TxType.expense, parentId: food)));
    await real(tester, () => cats.add(CategoryDraft(name: 'Fuel', type: TxType.expense, parentId: transport)));
    await tester.tap(find.byTooltip('New transaction'));
    await settle(tester);
    await tester.tap(find.text('No category')); // the Category field, showing its value
    await settle(tester);

    expect(find.text('Pick a main category, or one of the subcategories under it.'), findsOneWidget);
    expect(find.text('2 subcategories'), findsOneWidget); // Food: Groceries, Dining out
    expect(find.text('1 subcategory'), findsOneWidget); // Transport: Fuel
    expect(find.byIcon(Icons.subdirectory_arrow_right), findsWidgets); // one arrow per subcategory
    expect(find.byKey(const Key('category-selected')), findsOneWidget); // "No category" is the current choice

    await tester.tap(find.text('Groceries'));
    await settle(tester);
    await tester.tap(find.text('Food › Groceries'));
    await settle(tester);
    expect(find.byKey(const Key('category-selected')), findsOneWidget);
    // The tick is on the subcategory row, not on its parent.
    final tick = tester.getCenter(find.byKey(const Key('category-selected'))).dy;
    expect((tester.getCenter(find.text('Groceries')).dy - tick).abs(), lessThan(20));
    await finish(tester);
  });
}
