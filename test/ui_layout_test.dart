// Layout check: visits every screen with the sample data on a small phone, at normal and larger
// text sizes, and fails on any overflowing text or widget. Uses the real Roboto font from the Flutter
// SDK (the default test font is much wider than real text and would report false overflows).
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:wais/core/db/seed.dart';

import 'helpers/app_harness.dart';

Future<bool> loadRealFonts() async {
  // The fonts ship inside the Flutter SDK cache (.../flutter/bin/cache/artifacts/material_fonts); walk up from the test runner to find them.
  Directory? dir;
  for (
    var d = File(Platform.resolvedExecutable).parent;
    d.path != d.parent.path;
    d = d.parent
  ) {
    final candidate = Directory('${d.path}/artifacts/material_fonts');
    if (candidate.existsSync()) {
      dir = candidate;
      break;
    }
  }
  if (dir == null) return false;
  Future<void> load(String family, List<String> files) async {
    final l = FontLoader(family);
    for (final f in files) {
      l.addFont(
        Future.value(
          ByteData.view(File('${dir!.path}/$f').readAsBytesSync().buffer),
        ),
      );
    }
    await l.load();
  }

  await load('Roboto', [
    'Roboto-Regular.ttf',
    'Roboto-Medium.ttf',
    'Roboto-Bold.ttf',
  ]);
  await load('MaterialIcons', ['MaterialIcons-Regular.otf']);
  return true;
}

void main() {
  // 360x780 is a typical Android phone; 375x667 is an iPhone SE (2nd/3rd generation) and 320x568 the
  // original SE, the smallest screens still in use.
  for (final (w, hgt, scale) in [
    for (final (w, h) in [(360, 780), (375, 667), (320, 568)])
      for (final s in [1.0, 1.3]) (w, h, s),
  ]) {
    testWidgets(
      'no screen overflows on a $w-wide phone at text size ${(scale * 100).round()}%',
      (tester) async {
        final fonts = await loadRealFonts();
        final h = await bootApp(tester, tall: false);
        tester.view.devicePixelRatio = 2;
        tester.view.physicalSize = Size(w * 2.0, hgt * 2.0);
        tester.platformDispatcher.textScaleFactorTestValue = scale;
        addTearDown(tester.view.reset);
        addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
        await real(
          tester,
          () => seedSampleData(h.db, today: DateTime(2026, 11, 10)),
        );
        final ids = await real(
          tester,
          () async => (
            tx: (await h.db.select(h.db.transactions).get()).first.id,
            account: (await h.db.select(h.db.accounts).get()).first.id,
          ),
        );
        await settle(tester);

        final problems = <String>[];
        final report =
            <String>[]; // every problem found, listed together at the end
        final previous = FlutterError.onError;
        FlutterError.onError = (details) {
          final msg = details.exceptionAsString();
          if (msg.contains('overflowed') ||
              msg.contains('RenderFlex') ||
              msg.contains('RenderBox')) {
            problems.add(msg.split('\n').first);
          } else {
            previous?.call(details);
          }
        };

        Future<void> check(String where) async {
          await settle(tester);
          for (final p in problems.toSet()) {
            report.add('[$where] $p');
          }
          problems.clear();
        }

        GoRouter router() =>
            GoRouter.of(tester.element(find.byType(Scaffold).first));
        Future<void> go(String path) async {
          router().push(path);
          await check(path);
        }

        Future<void> back() async {
          router().pop();
          await settle(tester);
        }

        try {
          // Tabs and sub-tabs
          await check('Journal / Days');
          for (final t in [
            'Calendar',
            'Months',
            'Overview',
            'Days',
          ]) {
            await tester.tap(find.widgetWithText(Tab, t));
            await check('Journal / $t');
          }
          await tester.tap(find.widgetWithText(Tab, 'Months'));
          await settle(tester);
          await tester.scrollUntilVisible(
            find.text('Oct'),
            200,
            scrollable: find.byType(Scrollable).last,
          );
          await tester.tap(find.text('Oct'));
          await check('Journal / Months, October open');

          await tester.tap(find.text('Insights').last);
          await check('Insights / Breakdown');
          await tester.tap(find.text('Income').first);
          await check('Insights / Breakdown, income');
          await tester.tap(find.text('Expense').first);
          for (final s in ['Budget', 'Notes']) {
            await tester.tap(find.text(s).first);
            await check('Insights / $s');
          }
          await tester.tap(find.text('Accounts').last);
          await check('Accounts');
          await tester.tap(find.text('More').last);
          await check('More');

          // Screens opened from the tabs
          for (final path in [
            '/transactions/new',
            '/transactions/${ids.tx}',
            '/transactions/search',
            '/transactions/bookmarks',
            '/filter',
            '/accounts/add',
            '/accounts/${ids.account}',
            '/accounts/${ids.account}/edit',
            '/more/transaction-settings',
            '/more/style',
            '/more/about',
            '/more/language',
            '/more/alarm',
            '/more/inactivity',
            '/more/backup',
            '/more/passcode',
            '/more/passcode/flow?mode=set',
            '/more/repeat',
            '/more/copy-paste',
            '/more/tags',
            '/more/currency',
            '/more/budget',
            '/more/account-groups',
            '/more/categories/expense',
            '/more/categories/income',
            '/plans',
            '/plans/new-loan?kind=borrowed',
            '/plans/new-loan?kind=lent',
            '/plans/new-circle',
            '/plans/new-coop',
          ]) {
            await go(path);
            await back();
          }

          // The new-transaction form in each mode, and the filter's tabs
          await go('/transactions/new');
          for (final t in ['Income', 'Transfer', 'Expense']) {
            await tester.tap(
              find
                      .widgetWithText(ButtonSegment<dynamic>, t)
                      .evaluate()
                      .isNotEmpty
                  ? find.widgetWithText(ButtonSegment<dynamic>, t)
                  : find.text(t).first,
            );
            await check('New transaction / $t');
          }
          await back();
          await go('/filter');
          for (final t in ['Expense', 'Account']) {
            await tester.tap(find.widgetWithText(Tab, t));
            await check('Filter / $t');
          }
          await back();
        } finally {
          FlutterError.onError =
              previous; // the test framework checks this before the test ends
        }
        expect(
          report,
          isEmpty,
          reason:
              '${fonts ? '' : '(default test font) '}layout problems at ${(scale * 100).round()}% text size',
        );
        await finish(tester);
      },
    );
  }
}
