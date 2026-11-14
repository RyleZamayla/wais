import 'package:wais/core/db/drift_repositories.dart';
import 'package:wais/core/db/repositories.dart';
import 'package:wais/core/db/tables.dart';
import 'package:wais/core/db/providers.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'helpers/app_harness.dart';
import 'helpers/fake_attachment_files.dart';

Future<void> openAlarm(WidgetTester tester) async {
  await tester.tap(find.text('More'));
  await settle(tester);
  await tester.tap(find.text('Reminder'));
  await settle(tester);
}

void main() {
  test('the reminder time is 8 pm until chosen, and stays within a day', () {
    expect(reminderTimeOf(null), (hour: 20, minute: 0));
    expect(reminderTimeOf({'reminder_hour': '7', 'reminder_minute': '45'}), (hour: 7, minute: 45));
    expect(reminderTimeOf({'reminder_hour': '99', 'reminder_minute': '-5'}), (hour: 23, minute: 0));
    expect(reminderTimeOf({'reminder_hour': 'x', 'reminder_minute': ''}), (hour: 20, minute: 0));
  });

  testWidgets('turning it on asks permission and schedules a daily notification', (tester) async {
    final h = await bootApp(tester);
    await openAlarm(tester);
    expect(tester.widget<ListTile>(find.widgetWithText(ListTile, 'Reminder time')).enabled, isFalse); // nothing to set yet

    await tester.tap(find.byType(Switch));
    await settle(tester);
    expect(h.reminder.permissionRequests, 1);
    expect(h.reminder.scheduled.length, 1);
    final s = h.reminder.scheduled.single;
    expect((s.hour, s.minute, s.title, s.body), (20, 0, 'Time to log your spending', "Add today's income and expenses to stay on track."));
    expect(await real(tester, () => DriftSettingsRepository(h.db).get('reminder_enabled')), '1');
    expect(tester.widget<ListTile>(find.widgetWithText(ListTile, 'Reminder time')).enabled, isTrue);
    expect(find.text('8:00 PM'), findsOneWidget);
    await tester.tap(find.byTooltip('Back'));
    await settle(tester);
    expect(find.text('On'), findsOneWidget);
    await finish(tester);
  });

  testWidgets('if notifications are not allowed it stays off and explains', (tester) async {
    final h = await bootApp(tester);
    h.reminder.allow = false;
    await openAlarm(tester);
    await tester.tap(find.byType(Switch));
    await settle(tester);
    expect(find.textContaining('Notifications are turned off'), findsOneWidget);
    expect(tester.widget<Switch>(find.byType(Switch)).value, isFalse);
    expect(h.reminder.scheduled, isEmpty);
    expect(await real(tester, () => DriftSettingsRepository(h.db).get('reminder_enabled')), isNull);
    await finish(tester);
  });

  testWidgets('turning it off cancels the notification', (tester) async {
    final h = await bootApp(tester);
    await openAlarm(tester);
    await tester.tap(find.byType(Switch));
    await settle(tester);
    await tester.tap(find.byType(Switch));
    await settle(tester);
    expect(h.reminder.cancels, 1);
    expect(await real(tester, () => DriftSettingsRepository(h.db).get('reminder_enabled')), '0');
    await finish(tester);
  });

  testWidgets('choosing a time reschedules; cancelling the picker does not', (tester) async {
    final h = await bootApp(tester);
    await openAlarm(tester);
    await tester.tap(find.byType(Switch));
    await settle(tester);
    expect(h.reminder.scheduled.length, 1);

    await tester.tap(find.text('8:00 PM'));
    await settle(tester);
    await tester.tap(find.text('Cancel'));
    await settle(tester);
    expect(h.reminder.scheduled.length, 1);

    await tester.tap(find.text('8:00 PM'));
    await settle(tester);
    await tester.tap(find.text('OK'));
    await settle(tester);
    expect(h.reminder.scheduled.length, 2);
    expect((h.reminder.scheduled.last.hour, h.reminder.scheduled.last.minute), (20, 0));
    await finish(tester);
  });

  testWidgets('the saved time is used, and the reminder is scheduled again when the app starts', (tester) async {
    final h = await bootApp(tester, backgroundTasks: true, beforeLaunch: (db, store) async {
      final s = DriftSettingsRepository(db);
      await s.set('reminder_enabled', '1');
      await s.set('reminder_hour', '7');
      await s.set('reminder_minute', '30');
    });
    await settleUntil(tester, () => h.reminder.scheduled.isNotEmpty);
    expect((h.reminder.scheduled.first.hour, h.reminder.scheduled.first.minute), (7, 30));
    await finish(tester);
  });

  testWidgets('it is not scheduled at start when the reminder is off', (tester) async {
    final h = await bootApp(tester, backgroundTasks: true);
    await settle(tester);
    await settle(tester);
    expect(h.reminder.scheduled, isEmpty);
    await finish(tester);
  });

  testWidgets('resetting everything cancels the reminder', (tester) async {
    final h = await bootApp(tester);
    await tester.tap(find.text('More'));
    await settle(tester);
    await tester.tap(find.text('Backup'));
    await settle(tester);
    await tester.tap(find.text('Reset everything'));
    await settle(tester);
    await tester.enterText(find.byType(TextField), 'RESET');
    await settle(tester);
    await tester.tap(find.descendant(of: find.byType(AlertDialog), matching: find.widgetWithText(TextButton, 'Reset everything')));
    await settleUntil(tester, () => find.text('Everything was reset').evaluate().isNotEmpty);
    expect(h.reminder.cancels, 1);
    await finish(tester);
  });

  testWidgets('the reminder stays quiet today once something is logged, and mentions a live streak', (tester) async {
    late int wallet;
    final h = await bootApp(tester, beforeLaunch: (db, store) async {
      final settings = DriftSettingsRepository(db);
      await settings.set('reminder_enabled', '1');
      final group = (await DriftAccountRepository(db).watchGroups().first).first;
      wallet = await DriftAccountRepository(db).addAccount(AccountDraft(groupId: group.id, name: 'Wallet'));
      // Yesterday was logged, today (the test clock says 10 Nov 2026) is not yet.
      await DriftTransactionRepository(db, FakeAttachmentFiles()).add(TxDraft(type: TxType.expense, date: DateTime(2026, 11, 9), amount: 5000, accountId: wallet));
    });
    await settleUntil(tester, () => h.reminder.scheduled.isNotEmpty);
    expect(h.reminder.scheduled.length, 1);
    expect(h.reminder.scheduled.last.skipToday, isFalse);
    expect(h.reminder.scheduled.last.body, 'Log today to keep your 1-day streak going.');

    // Logging today moves the first notification to tomorrow.
    await real(tester, () => DriftTransactionRepository(h.db, h.files).add(TxDraft(type: TxType.expense, date: DateTime(2026, 11, 10), amount: 100, accountId: wallet)));
    await settleUntil(tester, () => h.reminder.scheduled.length == 2);
    expect(h.reminder.scheduled.last.skipToday, isTrue);
    expect(h.reminder.scheduled.last.body, 'Log today to keep your 2-day streak going.');
    expect((h.reminder.scheduled.last.hour, h.reminder.scheduled.last.minute), (20, 0));

    // Logging more the same day changes nothing, so nothing is scheduled again.
    await real(tester, () => DriftTransactionRepository(h.db, h.files).add(TxDraft(type: TxType.expense, date: DateTime(2026, 11, 10), amount: 200, accountId: wallet)));
    await settle(tester);
    expect(h.reminder.scheduled.length, 2);
    await finish(tester);
  });

  testWidgets('marking a quiet day does not schedule anything while the reminder is off', (tester) async {
    final off = await bootApp(tester);
    await tester.tap(find.byTooltip('Nothing to log today'));
    await settle(tester);
    expect(off.reminder.scheduled, isEmpty);
    await finish(tester);
  });

  testWidgets('coming back to the app schedules the reminder again for the new day', (tester) async {
    final h = await bootApp(tester, beforeLaunch: (db, store) => DriftSettingsRepository(db).set('reminder_enabled', '1'));
    await settleUntil(tester, () => h.reminder.scheduled.isNotEmpty);
    final before = h.reminder.scheduled.length;
    h.clock.advance(const Duration(days: 1));
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
    await settleUntil(tester, () => h.reminder.scheduled.length > before);
    expect(h.reminder.scheduled.last.skipToday, isFalse);
    await finish(tester);
  });
}
