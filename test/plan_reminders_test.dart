import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:wais/core/db/drift_repositories.dart';
import 'package:wais/core/db/repositories.dart';
import 'package:wais/core/db/tables.dart';
import 'package:wais/core/utils/plan_reminders.dart';

import 'helpers/app_harness.dart';

PlanInfo plan(int id, PlanKind kind, {String name = 'Plan'}) => PlanInfo(
      id: id, kind: kind, name: name, principal: 0, interestType: InterestType.none, annualRate: 0, termCount: 0,
      frequency: PlanFrequency.monthly, startDate: DateTime(2026, 1, 1), upfrontFee: 0, iconIndex: 0, colorValue: 0, createdAt: DateTime(2026, 1, 1),
    );

var _id = 0;
PlanEntryInfo entry(int planId, PlanEntryKind kind, DateTime due, {bool paid = false, int seq = 1}) => PlanEntryInfo(
      id: ++_id, planId: planId, seq: seq, kind: kind, dueDate: due, amount: 10000, principalPart: 0, interestPart: 0, paid: paid,
    );

Future<void> openPlanReminders(WidgetTester tester) async {
  await tester.tap(find.text('More'));
  await settle(tester);
  await tester.scrollUntilVisible(find.text('Plans'), 200, scrollable: find.byType(Scrollable).first);
  await tester.tap(find.text('Plans'));
  await settle(tester);
  await tester.tap(find.byKey(const Key('plan-reminders-button')));
  await settle(tester);
}

void main() {
  final now = DateTime(2026, 11, 10, 9); // the harness clock

  List<PlanReminderNotice> notices(List<PlanInfo> plans, List<PlanEntryInfo> entries, {DateTime? at, int days = 1, int hour = 9, int limit = kMaxPlanReminders}) =>
      planReminderNotices(plans: plans, entries: entries, now: at ?? now, hour: hour, minute: 0, daysBefore: days, limit: limit);

  group('planning', () {
    test('a step is announced the chosen number of days ahead, at the chosen time', () {
      final n = notices([plan(1, PlanKind.loanBorrowed)], [entry(1, PlanEntryKind.instalment, DateTime(2026, 11, 20))], days: 1).single;
      expect((n.when, n.overdue), (DateTime(2026, 11, 19, 9), false));
      expect(notices([plan(1, PlanKind.loanBorrowed)], [entry(1, PlanEntryKind.instalment, DateTime(2026, 11, 20))], days: 0).single.when, DateTime(2026, 11, 20, 9));
    });

    test('only steps that need your attention count: loans, circle rounds and pot, coop contributions', () {
      final plans = [plan(1, PlanKind.loanLent), plan(2, PlanKind.circle), plan(3, PlanKind.coop)];
      final due = DateTime(2026, 11, 25);
      final n = notices(plans, [
        entry(1, PlanEntryKind.instalment, due),
        entry(2, PlanEntryKind.contribution, due),
        entry(2, PlanEntryKind.payout, due),
        entry(2, PlanEntryKind.memberDue, due), // what a member owes you: not a reminder
        entry(3, PlanEntryKind.contribution, due),
        entry(3, PlanEntryKind.deposit, due), // money already moved
        entry(3, PlanEntryKind.dividend, due),
      ]);
      expect(n.map((x) => x.entry.kind), [PlanEntryKind.instalment, PlanEntryKind.contribution, PlanEntryKind.payout, PlanEntryKind.contribution]);
    });

    test('paid steps are left out', () {
      expect(notices([plan(1, PlanKind.loanBorrowed)], [entry(1, PlanEntryKind.instalment, DateTime(2026, 11, 20), paid: true)]), isEmpty);
    });

    test('a step announced too late for its slot is reminded at the next reminder time, if that is not after the due day', () {
      final at = DateTime(2026, 11, 14, 10); // 9:00 on the 14th has gone
      final n = notices([plan(1, PlanKind.loanBorrowed)], [entry(1, PlanEntryKind.instalment, DateTime(2026, 11, 15))], at: at).single;
      expect(n.when, DateTime(2026, 11, 15, 9));
      // Due today, 9:00 has gone, and tomorrow is too late: nothing.
      expect(notices([plan(1, PlanKind.loanBorrowed)], [entry(1, PlanEntryKind.instalment, DateTime(2026, 11, 14))], at: at, days: 0), isEmpty);
    });

    test('an overdue step gets one reminder at the next reminder time, only the earliest per plan', () {
      final n = notices([plan(1, PlanKind.loanBorrowed)], [
        entry(1, PlanEntryKind.instalment, DateTime(2026, 9, 20), seq: 1),
        entry(1, PlanEntryKind.instalment, DateTime(2026, 10, 20), seq: 2),
        entry(1, PlanEntryKind.instalment, DateTime(2026, 12, 20), seq: 3),
      ], at: DateTime(2026, 11, 10, 10));
      final overdue = n.where((x) => x.overdue).single;
      expect((overdue.entry.seq, overdue.when), (1, DateTime(2026, 11, 11, 9)));
      expect(n.where((x) => !x.overdue).single.entry.seq, 3);
    });

    test('the soonest ones are kept when there are too many', () {
      final entries = [for (var m = 0; m < 40; m++) entry(1, PlanEntryKind.instalment, DateTime(2026, 12, 1 + m), seq: m + 1)];
      final n = notices([plan(1, PlanKind.loanBorrowed)], entries, limit: 5);
      expect(n, hasLength(5));
      expect(n.map((x) => x.entry.seq), [1, 2, 3, 4, 5]);
    });
  });

  group('settings and scheduling', () {
    LoanDraft loan() => LoanDraft(
          kind: PlanKind.loanBorrowed, name: 'Phone loan', principal: 120000, terms: 12, frequency: PlanFrequency.monthly,
          firstDueDate: DateTime(2026, 11, 20),
        );

    testWidgets('switching on asks permission and schedules a notification per step; the timing can change', (tester) async {
      final h = await bootApp(tester);
      await real(tester, () => DriftPlanRepository(h.db).createLoan(loan()));
      await openPlanReminders(tester);
      expect(find.text('Plan reminders'), findsOneWidget);
      expect(tester.widget<ListTile>(find.byKey(const Key('plan-reminders-days'))).enabled, isFalse);

      await tester.tap(find.byKey(const Key('plan-reminders-switch')));
      await settleUntil(tester, () => h.reminder.planReminders.isNotEmpty && h.reminder.planReminders.last.isNotEmpty);
      expect(h.reminder.permissionRequests, 1);
      final first = h.reminder.planReminders.last.first;
      expect((first.title, first.body, first.when), ('Phone loan: payment due', '₱100.00 · due Nov 20', DateTime(2026, 11, 19, 9)));
      expect(h.reminder.planReminders.last, hasLength(12));

      await tester.tap(find.byKey(const Key('plan-reminders-days')));
      await settle(tester);
      await tester.tap(find.byKey(const Key('plan-reminder-days-0')));
      await settleUntil(tester, () => h.reminder.planReminders.last.first.when == DateTime(2026, 11, 20, 9));
      expect(find.text('On the day'), findsOneWidget);
      await finish(tester);
    });

    testWidgets('without permission it stays off and explains', (tester) async {
      final h = await bootApp(tester);
      h.reminder.allow = false;
      await openPlanReminders(tester);
      await tester.tap(find.byKey(const Key('plan-reminders-switch')));
      await settle(tester);
      expect(find.textContaining('Notifications are turned off'), findsOneWidget);
      expect(tester.widget<SwitchListTile>(find.byKey(const Key('plan-reminders-switch'))).value, isFalse);
      expect(h.reminder.planReminders, isEmpty);
      await finish(tester);
    });

    testWidgets('saved reminders are scheduled at start with the saved timing, and a paid step drops out', (tester) async {
      late int planId;
      final h = await bootApp(tester, beforeLaunch: (db, store) async {
        final s = DriftSettingsRepository(db);
        await s.set('plan_reminders_enabled', '1');
        await s.set('plan_reminder_days', '3');
        await s.set('plan_reminder_hour', '8');
        await s.set('plan_reminder_minute', '30');
        planId = await DriftPlanRepository(db).createLoan(loan());
      });
      final ids = await seedAccounts(tester, h.db);
      await settleUntil(tester, () => h.reminder.planReminders.isNotEmpty && h.reminder.planReminders.last.isNotEmpty);
      expect(h.reminder.planReminders.last.first.when, DateTime(2026, 11, 17, 8, 30));

      final entries = await real(tester, () => DriftPlanRepository(h.db).watchEntries().first);
      await real(tester, () => DriftPlanRepository(h.db).payEntry(entries.firstWhere((e) => e.planId == planId && e.seq == 1).id, accountId: ids.wallet, date: DateTime(2026, 11, 10)));
      await settleUntil(tester, () => h.reminder.planReminders.last.first.when == DateTime(2026, 12, 17, 8, 30));
      expect(h.reminder.planReminders.last, hasLength(11));
      await finish(tester);
    });

    testWidgets('while it is off nothing is scheduled and leftovers are cleared', (tester) async {
      final h = await bootApp(tester);
      await real(tester, () => DriftPlanRepository(h.db).createLoan(loan()));
      await settleUntil(tester, () => h.reminder.planReminderCancels > 0);
      expect(h.reminder.planReminders, isEmpty);
      await finish(tester);
    });
  });
}
