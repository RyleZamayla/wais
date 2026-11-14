import 'package:flutter_test/flutter_test.dart';

import 'helpers/app_harness.dart';
import 'tour_test.dart' hide main;

/// Starting the tour from the Getting started checklist must close the checklist, or every
/// highlight points at widgets hidden underneath it.
void main() {
  Future<void> startFromChecklistAndWalk(WidgetTester tester, Future<void> Function() openChecklist) async {
    await bootApp(tester);
    await openChecklist();
    await settle(tester);
    await tester.tap(find.text('Take the app tour'));
    await settleUntil(tester, () => cardText('Welcome to WAIS').evaluate().isNotEmpty);
    expect(find.text('Add an account'), findsNothing, reason: 'the checklist is still covering the app');
    await nextTo(tester, 'Your streak');
    await nextTo(tester, 'A day with nothing to log');
    await nextTo(tester, 'Pick a month');
    await nextTo(tester, 'Five ways to look at it');
    await nextTo(tester, 'Try the Calendar');
    expect(tapArea, findsOneWidget, reason: 'a tap step has no highlight');
    await finish(tester);
  }

  testWidgets('from the card on the Journal tab', (tester) async {
    await startFromChecklistAndWalk(tester, () => tester.tap(find.textContaining('Getting started')));
  });

  testWidgets('from More > Getting started', (tester) async {
    await startFromChecklistAndWalk(tester, () async {
      await tester.tap(find.text('More'));
      await settle(tester);
      await tester.tap(find.text('Getting started'));
    });
  });
}
