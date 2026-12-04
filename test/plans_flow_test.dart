import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:drift/drift.dart' show Value;
import 'package:wais/core/db/database.dart';
import 'package:wais/core/db/drift_repositories.dart';
import 'package:wais/core/db/repositories.dart';
import 'package:wais/core/db/tables.dart';
import 'package:wais/features/plans/plan_detail_screen.dart' show lastPayAccountId;

import 'helpers/app_harness.dart';

Future<void> openPlans(WidgetTester tester) async {
  await tester.tap(find.text('More'));
  await settle(tester);
  await tester.scrollUntilVisible(find.text('Plans'), 200, scrollable: find.byType(Scrollable).first);
  await tester.tap(find.text('Plans'));
  await settle(tester);
}

void main() {
  testWidgets('set up a loan, see the schedule, pay a step and take it back', (tester) async {
    final h = await bootApp(tester);
    await seedAccounts(tester, h.db); // Wallet starts with 1,000.00
    await openPlans(tester);
    expect(find.text('No plans yet. Tap + to set one up.'), findsOneWidget);

    await tester.tap(find.byTooltip('New plan'));
    await settle(tester);
    await tester.tap(find.byKey(const Key('plan-kind-borrowed')));
    await settle(tester);

    // Needs a name, an amount and an account.
    await tester.ensureVisible(find.byKey(const Key('loan-save')));
    await tester.tap(find.byKey(const Key('loan-save')));
    await settle(tester);
    expect(find.text('Please name this plan'), findsOneWidget);
    expect(find.text('Enter an amount above zero'), findsOneWidget);

    await tester.enterText(find.byKey(const Key('loan-name')), 'Phone loan');
    await tester.enterText(find.byKey(const Key('loan-principal')), '1200');
    await tester.enterText(find.byKey(const Key('loan-terms')), '4');
    await settle(tester);
    expect(find.text('₱300.00 a payment · no interest'), findsOneWidget);

    await tester.ensureVisible(find.byKey(const Key('loan-account')));
    await tester.tap(find.byKey(const Key('loan-account')));
    await settle(tester);
    await tester.tap(find.text('Wallet').last);
    await settle(tester);
    await tester.ensureVisible(find.byKey(const Key('loan-save')));
    await tester.tap(find.byKey(const Key('loan-save')));
    await settle(tester);

    // The plan opens: all of it is owed, nothing is paid.
    expect(find.text('Phone loan'), findsWidgets);
    expect(find.byKey(const Key('plan-outstanding')), findsOneWidget);
    expect(find.text('₱1,200.00'), findsWidgets);
    expect(find.text('0 of 4 payments'), findsOneWidget);

    await tester.tap(find.byKey(const Key('plan-pay-1')));
    await settle(tester);
    // The account is not chosen yet.
    await tester.tap(find.byKey(const Key('pay-confirm')));
    await settle(tester);
    expect(find.text('Choose an account'), findsWidgets);
    await tester.tap(find.byKey(const Key('pay-account')));
    await settle(tester);
    await tester.tap(find.text('Wallet').last);
    await settle(tester);
    await tester.tap(find.byKey(const Key('pay-confirm')));
    await settle(tester);

    expect(find.text('1 of 4 payments'), findsOneWidget);
    expect(find.text('₱900.00'), findsWidgets);
    expect(find.byKey(const Key('plan-undo-1')), findsOneWidget);

    await tester.tap(find.byKey(const Key('plan-undo-1')));
    await settle(tester);
    await tester.tap(find.text('Undo payment').last);
    await settle(tester);
    expect(find.text('0 of 4 payments'), findsOneWidget);
    expect(find.byKey(const Key('plan-pay-1')), findsOneWidget);
    await finish(tester);
  });

  Future<void> startCircle(WidgetTester tester) async {
    await tester.tap(find.byTooltip('New plan'));
    await settle(tester);
    await tester.tap(find.byKey(const Key('plan-kind-circle')));
    await settle(tester);
  }

  Future<void> tapKey(WidgetTester tester, String key) async {
    await tester.ensureVisible(find.byKey(Key(key)));
    await tester.tap(find.byKey(Key(key)));
    await settle(tester);
  }

  Future<void> chooseWallet(WidgetTester tester) async {
    await tester.tap(find.byKey(const Key('pay-account')));
    await settle(tester);
    await tester.tap(find.text('Wallet').last);
    await settle(tester);
    await tester.tap(find.byKey(const Key('pay-confirm')));
    await settle(tester);
  }

  testWidgets('set up a circle you are a member of, pay a round and take it back (320 wide)', (tester) async {
    tester.view.physicalSize = const Size(640, 1400);
    tester.view.devicePixelRatio = 2;
    addTearDown(tester.view.reset);
    final h = await bootApp(tester);
    await seedAccounts(tester, h.db);
    await openPlans(tester);
    await startCircle(tester);

    await tapKey(tester, 'circle-save');
    expect(find.text('Please name this plan'), findsOneWidget);
    expect(find.text('Enter an amount above zero'), findsOneWidget);

    await tester.enterText(find.byKey(const Key('circle-name')), 'Office paluwagan');
    await tester.enterText(find.byKey(const Key('circle-members')), '4');
    await tester.enterText(find.byKey(const Key('circle-contribution')), '100');
    await tester.enterText(find.byKey(const Key('circle-turn')), '2');
    await settle(tester);
    await tester.ensureVisible(find.byKey(const Key('circle-preview')));
    expect(find.text('The pot is ₱400.00. You pay ₱400.00 in all.'), findsOneWidget);
    await tapKey(tester, 'circle-save');

    expect(find.text('Office paluwagan'), findsWidgets);
    expect(find.text('0 of 4 contributions paid'), findsOneWidget);
    expect(find.textContaining('Your pot: ₱400.00 on'), findsOneWidget);
    expect(find.text('₱400.00'), findsWidgets); // still to pay in

    await tester.tap(find.byKey(const Key('circle-pay-1')));
    await settle(tester);
    await chooseWallet(tester);
    expect(find.text('1 of 4 contributions paid'), findsOneWidget);
    expect(find.text("You've put in ₱100.00 so far"), findsOneWidget);

    // The paid round folds away and the next one opens; open round 1 again to take the payment back.
    expect(find.byKey(const Key('circle-undo-1')), findsNothing);
    await tester.tap(find.byKey(const Key('round-tile-1')));
    await settle(tester);
    await tester.tap(find.byKey(const Key('circle-undo-1')));
    await settle(tester);
    await tester.tap(find.text('Undo payment').last);
    await settle(tester);
    expect(find.text('0 of 4 contributions paid'), findsOneWidget);
    expect(tester.takeException(), isNull);
    await finish(tester);
  });

  testWidgets('a circle you run: members are marked paid or covered, and what they owe shows up (320 wide)', (tester) async {
    tester.view.physicalSize = const Size(640, 1600);
    tester.view.devicePixelRatio = 2;
    addTearDown(tester.view.reset);
    final h = await bootApp(tester);
    await seedAccounts(tester, h.db);
    await openPlans(tester);
    await startCircle(tester);

    await tester.enterText(find.byKey(const Key('circle-name')), 'Barangay circle');
    await tapKey(tester, 'circle-run');
    await tester.enterText(find.byKey(const Key('circle-members')), '3');
    await tester.enterText(find.byKey(const Key('circle-contribution')), '50');
    await tester.enterText(find.byKey(const Key('circle-turn')), '1');
    await settle(tester);
    await tester.ensureVisible(find.byKey(const Key('circle-member-2')));
    await tester.enterText(find.byKey(const Key('circle-member-2')), 'Ana');
    expect(find.byKey(const Key('circle-member-1')), findsNothing); // that round is yours
    await tapKey(tester, 'circle-save');

    // Round 1 is open with a line for Ana and for the member left unnamed.
    expect(find.text('Ana'), findsOneWidget);
    expect(find.text('Member 3'), findsOneWidget);
    final anaLine = find.ancestor(of: find.text('Ana'), matching: find.byType(ListTile));
    final anaMenu = find.descendant(of: anaLine, matching: find.byType(PopupMenuButton<String>));
    await tester.tap(anaMenu);
    await settle(tester);
    await tester.tap(find.text('Paid me'));
    await settle(tester);
    expect(find.text('Paid'), findsOneWidget);

    final benLine = find.ancestor(of: find.text('Member 3'), matching: find.byType(ListTile));
    await tester.tap(find.descendant(of: benLine, matching: find.byType(PopupMenuButton<String>)));
    await settle(tester);
    await tester.tap(find.text('I covered it'));
    await settle(tester);
    await chooseWallet(tester);
    expect(find.text('Covered by you'), findsOneWidget);
    expect(find.text('Members owe you ₱50.00'), findsOneWidget);

    // They pay back.
    await tester.tap(find.descendant(of: find.ancestor(of: find.text('Member 3'), matching: find.byType(ListTile)), matching: find.byType(PopupMenuButton<String>)));
    await settle(tester);
    await tester.tap(find.text('Paid me back'));
    await settle(tester);
    await chooseWallet(tester);
    expect(find.text('Members owe you ₱50.00'), findsNothing);
    expect(tester.takeException(), isNull);
    await finish(tester);
  });

  Future<void> startCoop(WidgetTester tester) async {
    await tester.tap(find.byTooltip('New plan'));
    await settle(tester);
    await tester.tap(find.byKey(const Key('plan-kind-coop')));
    await settle(tester);
    await tester.enterText(find.byKey(const Key('coop-name')), 'Teachers coop');
    await tester.enterText(find.byKey(const Key('coop-share')), '5000');
    await tester.enterText(find.byKey(const Key('coop-savings')), '1000');
    await tester.enterText(find.byKey(const Key('coop-contribution')), '200');
    await settle(tester);
    await tapKey(tester, 'coop-save');
  }

  Future<void> coopMove(WidgetTester tester, String button, String amount, {String? bucket, bool needsAccount = true}) async {
    await tester.ensureVisible(find.byKey(Key(button)));
    await tester.tap(find.byKey(Key(button)));
    await settle(tester);
    await tester.enterText(find.byKey(const Key('coop-amount')), amount);
    if (bucket != null) {
      await tester.tap(find.descendant(of: find.byType(SegmentedButton<int>), matching: find.text(bucket)));
      await settle(tester);
    }
    if (needsAccount) {
      await tester.tap(find.byKey(const Key('coop-account')));
      await settle(tester);
      await tester.tap(find.text('Wallet').last);
      await settle(tester);
    }
    await tester.tap(find.byKey(const Key('coop-confirm')));
    await settle(tester);
  }

  testWidgets('a coop membership: contributions, deposits, withdrawals and dividends (320 wide)', (tester) async {
    tester.view.physicalSize = const Size(640, 1800);
    tester.view.devicePixelRatio = 2;
    addTearDown(tester.view.reset);
    final h = await bootApp(tester);
    await seedAccounts(tester, h.db); // Wallet starts with 1,000.00; the 200 contribution fits
    await openPlans(tester);
    await startCoop(tester);

    expect(find.byKey(const Key('coop-total')), findsOneWidget);
    expect(find.text('₱6,000.00'), findsOneWidget);
    expect(find.text('Share capital ₱5,000.00 · Savings ₱1,000.00'), findsOneWidget);
    final dues = find.byWidgetPredicate((w) => w.key is ValueKey<String> && (w.key as ValueKey<String>).value.startsWith('coop-pay-'));
    expect(dues, findsNWidgets(3));

    await tester.ensureVisible(dues.first);
    await tester.tap(dues.first);
    await settle(tester);
    await chooseWallet(tester);
    expect(find.text('₱6,200.00'), findsOneWidget);
    expect(dues, findsNWidgets(3)); // topped up again

    await coopMove(tester, 'coop-deposit', '300', bucket: 'Savings');
    expect(find.text('₱6,500.00'), findsOneWidget);
    expect(find.text('Share capital ₱5,200.00 · Savings ₱1,300.00'), findsOneWidget);

    // More than the savings hold is refused; a smaller amount goes through.
    await tester.ensureVisible(find.byKey(const Key('coop-withdraw')));
    await tester.tap(find.byKey(const Key('coop-withdraw')));
    await settle(tester);
    await tester.enterText(find.byKey(const Key('coop-amount')), '99999');
    await tester.tap(find.descendant(of: find.byType(SegmentedButton<int>), matching: find.text('Savings')));
    await settle(tester);
    await tester.tap(find.byKey(const Key('coop-account')));
    await settle(tester);
    await tester.tap(find.text('Wallet').last);
    await settle(tester);
    await tester.tap(find.byKey(const Key('coop-confirm')));
    await settle(tester);
    expect(find.text('That is more than Savings holds (₱1,300.00)'), findsOneWidget);
    await tester.enterText(find.byKey(const Key('coop-amount')), '100');
    await tester.tap(find.byKey(const Key('coop-confirm')));
    await settle(tester);
    expect(find.text('₱6,400.00'), findsOneWidget);

    // A dividend paid to you leaves the coop total alone.
    await coopMove(tester, 'coop-dividend', '50', bucket: 'Paid to my account');
    expect(find.text('₱6,400.00'), findsOneWidget);
    expect(find.text('Dividends received: ₱50.00'), findsOneWidget);
    expect(find.text('Dividend, paid to you'), findsOneWidget);

    // A dividend kept in the coop adds to it.
    await coopMove(tester, 'coop-dividend', '80', needsAccount: false);
    expect(find.text('₱6,480.00'), findsOneWidget);
    expect(find.text('Dividends received: ₱130.00'), findsOneWidget);
    expect(tester.takeException(), isNull);
    await finish(tester);
  });

  testWidgets('a loan can be marked as coming from a coop with part of it going to share capital', (tester) async {
    tester.view.physicalSize = const Size(640, 2400);
    tester.view.devicePixelRatio = 2;
    addTearDown(tester.view.reset);
    final h = await bootApp(tester);
    await seedAccounts(tester, h.db);
    await openPlans(tester);
    await startCoop(tester);
    await tester.tap(find.byTooltip('Back'));
    await settle(tester);

    await tester.tap(find.byTooltip('New plan'));
    await settle(tester);
    await tester.tap(find.byKey(const Key('plan-kind-borrowed')));
    await settle(tester);
    expect(find.byKey(const Key('loan-buildup')), findsNothing);
    await tapKey(tester, 'loan-coop');
    await tester.tap(find.text('Teachers coop').last);
    await settle(tester);
    expect(find.byKey(const Key('loan-buildup')), findsOneWidget);

    await tester.enterText(find.byKey(const Key('loan-name')), 'Coop salary loan');
    await tester.enterText(find.byKey(const Key('loan-principal')), '1000');
    await tester.enterText(find.byKey(const Key('loan-buildup')), '50');
    await tapKey(tester, 'loan-account');
    await tester.tap(find.text('Wallet').last);
    await settle(tester);
    await tapKey(tester, 'loan-save');
    expect(find.text('Coop salary loan'), findsWidgets);
    expect(tester.takeException(), isNull);

    // The coop got the build-up as share capital.
    final coop = (await h.db.select(h.db.plans).get()).firstWhere((p) => p.kind.name == 'coop');
    final entries = await h.db.select(h.db.planEntries).get();
    final deposit = entries.firstWhere((e) => e.planId == coop.id && e.transactionId != null);
    expect((deposit.amount, deposit.bucket), (5000, 0));
    await finish(tester);
  });

  testWidgets('pay a loan off early with a rebate (320 wide)', (tester) async {
    tester.view.physicalSize = const Size(640, 2000);
    tester.view.devicePixelRatio = 2;
    addTearDown(tester.view.reset);
    lastPayAccountId = null; // an earlier test may have remembered an account
    final h = await bootApp(tester);
    await seedAccounts(tester, h.db);
    final wallet = (await real(tester, () => h.db.select(h.db.accounts).get())).firstWhere((a) => a.name == 'Wallet').id;
    await real(tester, () => DriftPlanRepository(h.db).createLoan(LoanDraft(
          kind: PlanKind.loanBorrowed, name: 'Phone loan', principal: 120000, terms: 4, frequency: PlanFrequency.monthly,
          firstDueDate: DateTime(2026, 12, 1), interestType: InterestType.flat, annualRate: 10,
          releaseAccountId: wallet, releaseDate: DateTime(2026, 11, 1),
        ))); // 4 steps of 300.00 + 10.00 interest
    await openPlans(tester);
    await tester.tap(find.text('Phone loan'));
    await settle(tester);

    await tapKey(tester, 'plan-ahead');
    expect(find.text('2 instalments'), findsOneWidget);
    await tapKey(tester, 'ahead-all');
    expect(find.text('4 instalments'), findsOneWidget);
    expect(find.text('This settles the loan.'), findsOneWidget);
    expect(find.text('₱1,240.00'), findsWidgets); // as scheduled, and what you pay before a rebate
    // The suggestion fills in the interest that is not yet due.
    expect(find.text('Unearned interest: ₱40.00'), findsOneWidget);
    await tapKey(tester, 'ahead-suggest');
    expect(tester.widget<Text>(find.byKey(const Key('ahead-total'))).data, '₱1,200.00');

    // Too much rebate is refused; an account is needed.
    await tester.enterText(find.byKey(const Key('ahead-rebate')), '41');
    await tapKey(tester, 'ahead-confirm');
    expect(find.text('That is more than the interest on these instalments'), findsOneWidget);
    await tester.enterText(find.byKey(const Key('ahead-rebate')), '40');
    await tapKey(tester, 'ahead-confirm');
    expect(find.text('Choose an account'), findsWidgets);
    await tester.tap(find.byKey(const Key('pay-account')));
    await settle(tester);
    await tester.tap(find.text('Wallet').last);
    await settle(tester);
    await tapKey(tester, 'ahead-confirm');

    expect(find.text('4 of 4 payments'), findsOneWidget);
    expect(find.textContaining('rebate ₱10.00'), findsNWidgets(4));
    expect(tester.takeException(), isNull);
    await finish(tester);
  });

  testWidgets('the Accounts screen groups plan accounts under Plans and opens the plan; old loans are marked', (tester) async {
    final h = await bootApp(tester);
    await seedAccounts(tester, h.db);
    final wallet = (await real(tester, () => h.db.select(h.db.accounts).get())).firstWhere((a) => a.name == 'Wallet').id;
    await real(tester, () => DriftPlanRepository(h.db).createLoan(LoanDraft(
          kind: PlanKind.loanBorrowed, name: 'Phone loan', principal: 120000, terms: 4, frequency: PlanFrequency.monthly,
          firstDueDate: DateTime(2026, 12, 1), releaseAccountId: wallet, releaseDate: DateTime(2026, 11, 1),
        )));
    // An account the old way: in the retired group, run by no plan. One database call per real() block.
    final group = await real(tester, () => h.db.into(h.db.accountGroups).insert(AccountGroupsCompanion.insert(name: 'Loan and Insurance', kind: AccountKind.asset, sortOrder: const Value(50))));
    await real(tester, () => h.db.into(h.db.accounts).insert(AccountsCompanion.insert(groupId: group, name: 'Old car loan', openingBalance: const Value(-500000))));
    await tester.tap(find.text('Accounts').last);
    await settle(tester);

    expect(find.byKey(const Key('accounts-plans')), findsOneWidget);
    expect(find.descendant(of: find.byKey(const Key('accounts-plans')), matching: find.text('Phone loan')), findsOneWidget);
    expect(find.descendant(of: find.byKey(const Key('accounts-plans')), matching: find.text('Loan I owe')), findsOneWidget);
    expect(find.text('Old car loan'), findsOneWidget);
    expect(find.text('Plan in need to setup'), findsOneWidget); // only the old one

    // A plan account opens its plan; the old one opens its transactions, with a note about setting it up.
    await tester.tap(find.text('Phone loan'));
    await settle(tester);
    expect(find.byKey(const Key('plan-outstanding')), findsOneWidget);
    await tester.tap(find.byTooltip('Back'));
    await settle(tester);
    await tester.tap(find.text('Old car loan'));
    await settle(tester);
    expect(find.byKey(const Key('account-plan-setup')), findsOneWidget);

    // Set it up as a plan: the form explains what happens, and warns when the terms do not match the account.
    await tapKey(tester, 'account-adopt');
    expect(find.byKey(const Key('loan-adopt-note')), findsOneWidget);
    expect(find.text('On the account now: ₱5,000.00'), findsOneWidget);
    expect(find.byKey(const Key('loan-existing')), findsNothing); // it is under way by definition
    expect(tester.widget<TextFormField>(find.byKey(const Key('loan-name'))).controller!.text, 'Old car loan');
    await tester.enterText(find.byKey(const Key('loan-principal')), '6000');
    await tester.enterText(find.byKey(const Key('loan-terms')), '6');
    await tester.enterText(find.byKey(const Key('loan-paid')), '2');
    await settle(tester);
    expect(find.byKey(const Key('loan-adopt-mismatch')), findsOneWidget); // 4,000 left by the schedule, 5,000 on the account
    await tester.enterText(find.byKey(const Key('loan-paid')), '1'); // 5,000 left: they agree
    await settle(tester);
    expect(find.byKey(const Key('loan-adopt-mismatch')), findsNothing);
    await tapKey(tester, 'loan-save');
    expect(find.byKey(const Key('plan-outstanding')), findsOneWidget);
    expect(find.text('₱5,000.00'), findsWidgets);
    expect(find.text('1 of 6 payments'), findsOneWidget);
    await finish(tester);
  });

  testWidgets('a plan can be started from the add-account form, and the Accounts bar has no separate plan button', (tester) async {
    final h = await bootApp(tester);
    await seedAccounts(tester, h.db);
    await tester.tap(find.text('Accounts').last);
    await settle(tester);
    expect(find.byTooltip('New plan'), findsNothing);

    await tester.tap(find.byTooltip('Add account'));
    await settle(tester);
    expect(find.byKey(const Key('account-plan-hint')), findsOneWidget);
    await tester.tap(find.byKey(const Key('account-plan-hint-button')));
    await settle(tester);
    await tester.tap(find.byKey(const Key('plan-kind-circle')));
    await settle(tester);
    expect(find.byKey(const Key('circle-name')), findsOneWidget);
    await finish(tester);
  });
}
