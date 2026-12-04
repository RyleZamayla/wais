import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:wais/core/db/drift_repositories.dart';
import 'package:wais/core/utils/streak.dart';
import 'package:wais/features/tour/tour_steps.dart';
import 'package:wais/features/tour/tour_targets.dart';

import 'helpers/app_harness.dart';

const total = 33; // steps in the tour

Finder get card => find.byKey(const Key('tour-card'));
Finder cardText(String text) =>
    find.descendant(of: card, matching: find.text(text));
Finder get tapArea => find.byKey(const Key('tour-tap-area'));

/// Opens More and starts the tour from its App tour entry.
Future<void> startTour(WidgetTester tester) async {
  await tester.tap(find.text('More'));
  await settle(tester);
  await tester.tap(find.text('App tour'));
  await settleUntil(
    tester,
    () => cardText('Welcome to WAIS').evaluate().isNotEmpty,
  );
}

/// Presses Next and waits for the step with [title] to show.
Future<void> nextTo(WidgetTester tester, String title) async {
  await tester.tap(
    find.descendant(
      of: card,
      matching: find.widgetWithText(FilledButton, 'Next'),
    ),
  );
  await settleUntil(tester, () => cardText(title).evaluate().isNotEmpty);
}

void main() {
  test(
    'the tour has a title and text for every step, and its tap steps point at something',
    () {
      expect(TourStepId.values.length, total);
      for (final s in TourStepId.values) {
        if (s.tap) expect(s.target, isNotNull, reason: s.name);
        expect(
          const ['/trans', '/stats', '/accounts', '/more', formPath, eventFormPath],
          contains(s.path),
          reason: s.name,
        );
      }
      expect(
        TourTarget.values.map(tourKey).toSet().length,
        TourTarget.values.length,
      ); // one key each
    },
  );

  testWidgets(
    'the tour highlights the real buttons, waits for taps on the tap steps, and walks through every tab',
    (tester) async {
      final h = await bootApp(tester);
      await seedAccounts(
        tester,
        h.db,
      ); // the form only has an amount to show once there is an account
      await startTour(tester);
      expect(cardText('1 of $total'), findsOneWidget);
      expect(tapArea, findsNothing); // the welcome step needs no tap

      await nextTo(tester, 'Your streak');
      await nextTo(tester, 'Nothing to log?');
      expect(find.byKey(tourKey(TourTarget.quietDay)), findsOneWidget);
      await nextTo(tester, 'Pick a month');
      await nextTo(tester, 'Four views');
      await nextTo(tester, 'The + button');
      expect(tapArea, findsOneWidget);

      // Tapping the highlighted + really opens the new-transaction form, and the tour points into it.
      await tester.tap(find.byKey(tourKey(TourTarget.fab)));
      await settleUntil(
        tester,
        () => find.byKey(tourKey(TourTarget.formAmount)).evaluate().isNotEmpty,
      );
      await settleUntil(
        tester,
        () => cardText('Calculator built in').evaluate().isNotEmpty,
      );
      await nextTo(tester, 'Other currencies');
      expect(find.byKey(tourKey(TourTarget.formCurrency)), findsOneWidget);
      expect(tapArea, findsNothing); // an ordinary step: Next, not a tap

      // Next closes the form again and moves on to the Calendar tab.
      await nextTo(tester, 'Try the Calendar');
      expect(find.byKey(tourKey(TourTarget.formAmount)), findsNothing);
      expect(tapArea, findsOneWidget);
      expect(find.text('Tap the highlighted spot to continue'), findsOneWidget);

      // Tapping the highlighted Calendar tab moves the tour on, and the tab really opens.
      await tester.tap(find.byKey(tourKey(TourTarget.tabCalendar)));
      await settleUntil(
        tester,
        () => cardText('Plan an event').evaluate().isNotEmpty,
      );
      expect(
        find.byTooltip('New event'),
        findsOneWidget,
      ); // Calendar's button adds an event

      // Tapping the highlighted + on Calendar opens the new-event form, and the tour points into it.
      await tester.tap(find.byKey(tourKey(TourTarget.fab)));
      await settleUntil(
        tester,
        () => find.byKey(tourKey(TourTarget.eventName)).evaluate().isNotEmpty,
      );
      await settleUntil(
        tester,
        () => cardText('Name and dates').evaluate().isNotEmpty,
      );
      await nextTo(tester, 'Keep it separate');
      expect(find.byKey(tourKey(TourTarget.eventSeparate)), findsOneWidget);
      await nextTo(tester, 'Search');
      expect(find.byKey(tourKey(TourTarget.eventName)), findsNothing); // the form closed again
      await nextTo(tester, 'Starred entries');
      await nextTo(tester, 'Filter');
      await nextTo(tester, 'Export to a spreadsheet');
      expect(find.byKey(tourKey(TourTarget.exportButton)), findsOneWidget);
      await nextTo(tester, 'Open Insights');
      expect(tapArea, findsOneWidget);
      await tester.tap(find.byKey(tourKey(TourTarget.navStats)));
      await settleUntil(
        tester,
        () => cardText('Three views').evaluate().isNotEmpty,
      );
      expect(
        find.descendant(
          of: find.byType(AppBar),
          matching: find.text('Insights'),
        ),
        findsOneWidget,
      );

      await nextTo(tester, 'Choose a period');
      await nextTo(tester, 'Open Accounts');
      await tester.tap(find.byKey(tourKey(TourTarget.navAccounts)));
      await settleUntil(
        tester,
        () => cardText('Add an account').evaluate().isNotEmpty,
      );
      await nextTo(tester, 'Rearrange');
      await nextTo(tester, 'Open More');
      await tester.tap(find.byKey(tourKey(TourTarget.navMore)));
      await settleUntil(
        tester,
        () => cardText('Repeats').evaluate().isNotEmpty,
      );
      await nextTo(tester, 'Event budgets');
      await nextTo(tester, 'Savings goals');
      await nextTo(tester, 'Loans, coops and circles');
      await nextTo(tester, 'Milestones');
      await nextTo(tester, 'Back up your data');
      await nextTo(tester, 'Passcode');
      await nextTo(tester, 'Daily reminder'); // scrolled into view by the tour
      await nextTo(tester, 'Make it yours');
      await nextTo(tester, 'You are all set');
      expect(cardText('$total of $total'), findsOneWidget);

      // Finish: the tour closes, the tour is remembered, and the app is back on the Journal tab.
      await tester.tap(
        find.descendant(
          of: card,
          matching: find.widgetWithText(FilledButton, 'Finish'),
        ),
      );
      await settleUntil(tester, () => card.evaluate().isEmpty);
      expect(
        await real(
          tester,
          () => DriftSettingsRepository(h.db).get('tour_done'),
        ),
        '1',
      );
      expect(
        find.descendant(
          of: find.byType(AppBar),
          matching: find.text('Journal'),
        ),
        findsOneWidget,
      );
      await finish(tester);
    },
  );

  testWidgets(
    'pressing Next on the + step (instead of tapping +) still opens the form, and Next walks on',
    (tester) async {
      final h = await bootApp(tester);
      await seedAccounts(tester, h.db);
      await startTour(tester);
      await nextTo(tester, 'Your streak');
      await nextTo(tester, 'Nothing to log?');
      await nextTo(tester, 'Pick a month');
      await nextTo(tester, 'Four views');
      await nextTo(tester, 'The + button');
      await nextTo(tester, 'Calculator built in'); // Next, not a tap on +
      await settleUntil(
        tester,
        () => find.byKey(tourKey(TourTarget.formAmount)).evaluate().isNotEmpty,
      );
      await nextTo(tester, 'Other currencies');
      await nextTo(tester, 'Try the Calendar');
      await settleUntil(
        tester,
        () => find.byKey(tourKey(TourTarget.formAmount)).evaluate().isEmpty,
      );
      // Next on the Calendar tap step takes the Journal to the Calendar tab itself.
      expect(find.byTooltip('New transaction'), findsOneWidget);
      await nextTo(tester, 'Plan an event');
      await settleUntil(
        tester,
        () => find.byTooltip('New event').evaluate().isNotEmpty,
      );
      await nextTo(tester, 'Name and dates'); // Next, not a tap on +
      await settleUntil(
        tester,
        () => find.byKey(tourKey(TourTarget.eventName)).evaluate().isNotEmpty,
      );
      await nextTo(tester, 'Keep it separate');
      await nextTo(tester, 'Search');
      await settleUntil(
        tester,
        () => find.byKey(tourKey(TourTarget.eventName)).evaluate().isEmpty,
      );
      await finish(tester);
    },
  );

  testWidgets(
    'starting the tour while on the Calendar tab brings the Journal back to Days for the + step',
    (tester) async {
      await bootApp(tester);
      await tester.tap(
        find.descendant(
          of: find.byType(TabBar),
          matching: find.text('Calendar'),
        ),
      );
      await settle(tester);
      expect(find.byTooltip('New event'), findsOneWidget); // + would add an event here
      await startTour(tester);
      await nextTo(tester, 'Your streak');
      await nextTo(tester, 'Nothing to log?');
      await nextTo(tester, 'Pick a month');
      await nextTo(tester, 'Four views');
      await nextTo(tester, 'The + button');
      await settleUntil(
        tester,
        () => find.byTooltip('New transaction').evaluate().isNotEmpty,
      );
      await finish(tester);
    },
  );

  testWidgets(
    'the quiet-day button is brought back for the tour even when today is already done',
    (tester) async {
      final h = await bootApp(tester);
      final today = DateTime.now();
      await real(
        tester,
        () => DriftSettingsRepository(h.db).set(
          'streak_rest_days',
          encodeRestDays([DateTime(today.year, today.month, today.day)]),
        ),
      );
      await settle(tester);
      expect(find.byTooltip('Nothing to log?'), findsNothing); // hidden: today is done
      await startTour(tester);
      await nextTo(tester, 'Your streak');
      await nextTo(tester, 'Nothing to log?');
      await settleUntil(
        tester,
        () => find.byKey(tourKey(TourTarget.quietDay)).evaluate().isNotEmpty,
      );
      await finish(tester);
    },
  );

  testWidgets(
    'with no accounts the tour steps over the new-transaction form, both ways',
    (tester) async {
      await bootApp(tester);
      await startTour(tester);
      await nextTo(tester, 'Your streak');
      await nextTo(tester, 'Nothing to log?');
      await nextTo(tester, 'Pick a month');
      await nextTo(tester, 'Four views');
      await nextTo(tester, 'The + button');
      await nextTo(
        tester,
        'Try the Calendar',
      ); // no Calculator or Other currencies steps
      await tester.tap(
        find.descendant(
          of: card,
          matching: find.widgetWithText(TextButton, 'Back'),
        ),
      );
      await settleUntil(
        tester,
        () => cardText('The + button').evaluate().isNotEmpty,
      );
      await finish(tester);
    },
  );

  testWidgets(
    'the screen is blocked during the tour, Back goes to the step before, and Skip leaves the tour unfinished',
    (tester) async {
      final h = await bootApp(tester);
      await startTour(tester);
      await nextTo(tester, 'Your streak');

      // Taps outside the card do nothing on an ordinary step: the + button stays unpressed.
      await tester.tapAt(tester.getCenter(find.byKey(tourKey(TourTarget.fab))));
      await settle(tester);
      expect(
        find.descendant(
          of: find.byType(AppBar),
          matching: find.text('Journal'),
        ),
        findsOneWidget,
      ); // still on the Journal tab, no form opened
      expect(cardText('Your streak'), findsOneWidget);

      await tester.tap(
        find.descendant(
          of: card,
          matching: find.widgetWithText(TextButton, 'Back'),
        ),
      );
      await settleUntil(
        tester,
        () => cardText('Welcome to WAIS').evaluate().isNotEmpty,
      );
      expect(
        find.descendant(
          of: card,
          matching: find.widgetWithText(TextButton, 'Back'),
        ),
        findsNothing,
      ); // nothing before the first step

      await tester.tap(find.text('Skip tour'));
      await settleUntil(tester, () => card.evaluate().isEmpty);
      expect(
        await real(
          tester,
          () => DriftSettingsRepository(h.db).get('tour_done'),
        ),
        isNull,
      );
      await finish(tester);
    },
  );

  testWidgets(
    'More has an App tour entry that starts the tour, even after the checklist is hidden and the tour was taken',
    (tester) async {
      await bootApp(
        tester,
        beforeLaunch: (db, store) async {
          final settings = DriftSettingsRepository(db);
          await settings.set('setup_hidden', '1');
          await settings.set('tour_done', '1');
        },
      );
      await tester.tap(find.text('More'));
      await settle(tester);
      expect(
        find.text('A guided walkthrough you can take any time'),
        findsOneWidget,
      );
      await tester.tap(find.text('App tour'));
      await settleUntil(
        tester,
        () => cardText('Welcome to WAIS').evaluate().isNotEmpty,
      );
      expect(cardText('1 of $total'), findsOneWidget);
      // It has switched to the Journal tab for the first steps.
      await nextTo(tester, 'Your streak');
      expect(
        find.descendant(
          of: find.byType(AppBar),
          matching: find.text('Journal'),
        ),
        findsOneWidget,
      );
      await tester.tap(find.text('Skip tour'));
      await settleUntil(tester, () => card.evaluate().isEmpty);
      await finish(tester);
    },
  );
}
