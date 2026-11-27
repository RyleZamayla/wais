import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:wais/core/db/drift_repositories.dart';
import 'package:wais/core/db/repositories.dart';
import 'package:wais/core/db/tables.dart';
import 'package:wais/core/utils/inactivity.dart';

import 'helpers/app_harness.dart';
import 'helpers/fake_attachment_files.dart';

AccountInfo account(int id, {int? days, DateTime? since, bool hidden = false}) => AccountInfo(
      id: id, groupId: 1, name: 'Acc$id', openingBalance: 0, balance: 0, hidden: hidden, includeInTotals: true,
      inactivityDays: days, inactivitySince: since,
    );

TxRecord tx(int id, DateTime date, {required int from, int? to}) =>
    TxRecord(id: id, type: to == null ? TxType.expense : TxType.transfer, date: date, amount: 100, accountId: from, toAccountId: to);

Future<void> openInactivity(WidgetTester tester) async {
  await tester.tap(find.text('More'));
  await settle(tester);
  await tester.tap(find.text('Inactive accounts'));
  await settle(tester);
}

void main() {
  final now = DateTime(2026, 11, 10, 9);
  List<InactivityNotice> plan(List<AccountInfo> a, List<TxRecord> t, {DateTime? at}) =>
      planInactivityNotices(accounts: a, transactions: t, now: at ?? now, hour: 10, minute: 0);

  group('planning', () {
    test('an active account is notified once, on the day it falls due', () {
      final n = plan([account(1, days: 30)], [tx(1, DateTime(2026, 10, 20, 15), from: 1)]).single;
      expect((n.when, n.weekly, n.days), (DateTime(2026, 11, 19, 10), false, 30));
    });

    test('an account past its limit is notified at the next alert time, then weekly', () {
      final before = plan([account(1, days: 30)], [tx(1, DateTime(2026, 9, 1), from: 1)]).single;
      expect((before.when, before.weekly), (DateTime(2026, 11, 10, 10), true)); // 10:00 is still ahead today
      final after = plan([account(1, days: 30)], [tx(1, DateTime(2026, 9, 1), from: 1)], at: DateTime(2026, 11, 10, 11)).single;
      expect(after.when, DateTime(2026, 11, 11, 10));
    });

    test('with no transactions it counts from the day the alert was switched on', () {
      final n = plan([account(1, days: 14, since: DateTime(2026, 11, 1, 18))], const []).single;
      expect(n.when, DateTime(2026, 11, 15, 10));
      expect(plan([account(1, days: 14)], const []), isEmpty); // no baseline at all: nothing to count from
    });

    test('a newer transaction beats the switch-on day, and an older one does not', () {
      final since = DateTime(2026, 11, 1);
      expect(plan([account(1, days: 10, since: since)], [tx(1, DateTime(2026, 11, 5), from: 1)]).single.when, DateTime(2026, 11, 15, 10));
      expect(plan([account(1, days: 10, since: since)], [tx(1, DateTime(2026, 10, 1), from: 1)]).single.when, DateTime(2026, 11, 11, 10));
    });

    test('a transfer counts for both accounts, and future-dated entries are ignored', () {
      final n = plan(
        [account(1, days: 30), account(2, days: 30)],
        [tx(1, DateTime(2026, 11, 2), from: 1, to: 2), tx(2, DateTime(2026, 12, 25), from: 2)],
      );
      expect(n.map((e) => e.when), [DateTime(2026, 12, 2, 10), DateTime(2026, 12, 2, 10)]);
    });

    test('accounts with the alert off, or hidden, are skipped', () {
      final t = [tx(1, DateTime(2026, 11, 1), from: 1)];
      expect(plan([account(1), account(2, days: 0), account(3, days: 30, hidden: true)], t), isEmpty);
    });
  });

  testWidgets('switching it on asks permission; each account is watched on its own', (tester) async {
    final h = await bootApp(tester);
    final ids = await seedAccounts(tester, h.db);
    await openInactivity(tester);
    // Nothing can be changed until the main switch is on.
    expect(tester.widget<SwitchListTile>(find.byKey(ValueKey('inactivity-${ids.wallet}'))).onChanged, isNull);

    await tester.tap(find.widgetWithText(SwitchListTile, 'Inactive account alerts'));
    await settleUntil(tester, () => h.reminder.inactivity.isNotEmpty);
    expect(h.reminder.permissionRequests, 1);
    expect(h.reminder.inactivity.last, isEmpty); // on, but no account is watched yet

    await tester.tap(find.byKey(ValueKey('inactivity-${ids.wallet}')));
    await settleUntil(tester, () => h.reminder.inactivity.last.isNotEmpty);
    final a = h.reminder.inactivity.last.single;
    expect((a.accountId, a.title, a.weekly), (ids.wallet, 'Wallet may go inactive', false));
    expect(a.when, DateTime(2026, 12, 10, 10)); // 30 days from the day it was switched on, at 10:00
    expect(a.body, contains('30 days'));
    expect(find.textContaining('After 30 days'), findsOneWidget);

    // Choosing another limit moves the notification.
    await tester.tap(find.descendant(of: find.byKey(ValueKey('inactivity-${ids.wallet}')), matching: find.byTooltip('Alert after')));
    await settle(tester);
    await tester.tap(find.text('7 days'));
    await settleUntil(tester, () => h.reminder.inactivity.last.single.when == DateTime(2026, 11, 17, 10));
    expect(find.textContaining('After 7 days'), findsOneWidget);

    // Switching the account off clears its notification.
    await tester.tap(find.byKey(ValueKey('inactivity-${ids.wallet}')));
    await settleUntil(tester, () => h.reminder.inactivity.last.isEmpty);
    await finish(tester);
  });

  testWidgets('without permission it stays off and explains', (tester) async {
    final h = await bootApp(tester);
    h.reminder.allow = false;
    await openInactivity(tester);
    await tester.tap(find.widgetWithText(SwitchListTile, 'Inactive account alerts'));
    await settle(tester);
    expect(find.textContaining('Notifications are turned off'), findsOneWidget);
    expect(tester.widget<SwitchListTile>(find.widgetWithText(SwitchListTile, 'Inactive account alerts')).value, isFalse);
    expect(h.reminder.inactivity, isEmpty);
    await finish(tester);
  });

  testWidgets('turning it off clears every inactive-account notification', (tester) async {
    final h = await bootApp(tester);
    await openInactivity(tester);
    await tester.tap(find.widgetWithText(SwitchListTile, 'Inactive account alerts'));
    await settleUntil(tester, () => h.reminder.inactivity.isNotEmpty);
    final cancels = h.reminder.inactivityCancels;
    await tester.tap(find.widgetWithText(SwitchListTile, 'Inactive account alerts'));
    await settleUntil(tester, () => h.reminder.inactivityCancels > cancels);
    await tester.tap(find.byTooltip('Back'));
    await settle(tester);
    expect(find.text('Off'), findsWidgets);
    await finish(tester);
  });

  testWidgets('saved alerts are scheduled again when the app starts, and follow new transactions', (tester) async {
    late int wallet;
    final h = await bootApp(tester, beforeLaunch: (db, store) async {
      final s = DriftSettingsRepository(db);
      await s.set('inactivity_enabled', '1');
      await s.set('inactivity_hour', '8');
      await s.set('inactivity_minute', '30');
      final repo = DriftAccountRepository(db);
      final group = (await repo.watchGroups().first).first;
      wallet = await repo.addAccount(AccountDraft(groupId: group.id, name: 'Wallet'));
      await repo.setInactivityAlert(wallet, days: 20, since: DateTime(2026, 11, 1));
      await DriftTransactionRepository(db, FakeAttachmentFiles()).add(TxDraft(type: TxType.expense, date: DateTime(2026, 11, 3), amount: 500, accountId: wallet));
    });
    await settleUntil(tester, () => h.reminder.inactivity.isNotEmpty);
    expect(h.reminder.inactivity.last.single.when, DateTime(2026, 11, 23, 8, 30));

    // Logging something later pushes the notification back.
    await real(tester, () => DriftTransactionRepository(h.db, h.files).add(TxDraft(type: TxType.expense, date: DateTime(2026, 11, 9), amount: 500, accountId: wallet)));
    await settleUntil(tester, () => h.reminder.inactivity.length == 2);
    expect(h.reminder.inactivity.last.single.when, DateTime(2026, 11, 29, 8, 30));
    await finish(tester);
  });

  testWidgets('an account already past its limit gets a repeating notification', (tester) async {
    final h = await bootApp(tester, beforeLaunch: (db, store) async {
      await DriftSettingsRepository(db).set('inactivity_enabled', '1');
      final repo = DriftAccountRepository(db);
      final group = (await repo.watchGroups().first).first;
      final id = await repo.addAccount(AccountDraft(groupId: group.id, name: 'Old bank'));
      await repo.setInactivityAlert(id, days: 30, since: DateTime(2026, 6, 1));
    });
    await settleUntil(tester, () => h.reminder.inactivity.isNotEmpty);
    final a = h.reminder.inactivity.last.single;
    expect((a.weekly, a.when), (true, DateTime(2026, 11, 10, 10)));
    await finish(tester);
  });

  testWidgets('nothing is scheduled at start while the feature is off', (tester) async {
    final h = await bootApp(tester);
    await settle(tester);
    expect(h.reminder.inactivity, isEmpty);
    await finish(tester);
  });
}
