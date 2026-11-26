// Takes the app's screens on a real device or simulator with the sample data loaded.
// Run through tool/screenshots.sh, which also puts the shots into phone frames.
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:integration_test/integration_test.dart';
import 'package:wais/core/db/providers.dart';
import 'package:wais/core/db/seed.dart';
import 'package:wais/core/utils/milestones.dart';
import 'package:wais/main.dart';

void main() {
  final binding = IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  testWidgets('screenshots', (tester) async {
    Future<void> settle([int ms = 900]) async {
      for (var i = 0; i < 4; i++) {
        await tester.pump(Duration(milliseconds: ms ~/ 3));
      }
    }

    // Slow devices (an emulator) can take a while to draw; wait for [f] instead of assuming.
    Future<bool> waitFor(Finder f, {int rounds = 30}) async {
      for (var i = 0; i < rounds && f.evaluate().isEmpty; i++) {
        await settle(600);
      }
      return f.evaluate().isNotEmpty;
    }

    await tester.pumpWidget(const ProviderScope(child: WaisApp()));
    await settle(2000);
    final container = ProviderScope.containerOf(
      tester.element(find.byType(WaisApp)),
    );
    final db = container.read(databaseProvider);
    await tester.runAsync(() => seedSampleData(db));
    final repo = container.read(settingsRepoProvider);
    await tester.runAsync(() async {
      await repo.set(SettingKeys.setupHidden, '1');
      await repo.set(SettingKeys.tourDone, '1');
      await repo.set(SettingKeys.themeMode, 'light');
      await repo.set(
        SettingKeys.milestonesSeen,
        MilestoneId.values.map((m) => m.name).join(','),
      );
    });
    await settle(2000);

    GoRouter router() =>
        GoRouter.of(tester.element(find.byType(Scaffold).first));
    await binding.convertFlutterSurfaceToImage();
    Future<void> shot(String name) async {
      await settle(1200);
      await binding.takeScreenshot(name);
    }

    Future<void> go(String path) async {
      router().go(path);
      await settle(1500);
    }

    Future<void> tab(String label) async {
      await waitFor(find.text(label));
      await tester.tap(find.text(label).first);
      await settle(1200);
    }

    await go('/trans');
    await shot('01_journal_days');
    if (await waitFor(find.byIcon(Icons.close), rounds: 4)) {
      await tester.tap(
        find.byIcon(Icons.close).first,
      ); // put the weekly recap away for the other shots
      await settle(800);
    }
    await tab('Calendar');
    await shot('02_journal_calendar');
    await tab('Overview');
    await shot('03_journal_overview');
    await go('/stats');
    await shot('04_insights');
    await go('/accounts');
    await shot('05_accounts');
    await go('/goals');
    await shot('06_goals');
    await waitFor(find.text('Emergency fund'));
    await tester.tap(find.text('Emergency fund').first);
    await settle(1500);
    await shot('07_goal_linked_to_account');
    await go('/milestones');
    await shot('08_milestones');
    final events = await tester.runAsync(() => db.select(db.events).get());
    await go('/events/${events!.first.id}');
    await shot('09_event');
    router().push('/transactions/new');
    await settle(1500);
    final amount = find.byType(TextField);
    if (amount.evaluate().isNotEmpty) {
      await tester.enterText(amount.first, '120 + 45.50');
      await settle(800);
    }
    await shot('10_new_transaction');
    router().pop();
    await settle(800);
    await go('/more');
    await shot('11_more');
    await tester.runAsync(() => repo.set(SettingKeys.themeMode, 'dark'));
    await go('/trans');
    await shot('12_journal_dark');
  });
}
