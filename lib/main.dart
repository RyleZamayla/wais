import 'package:flutter/foundation.dart' show kDebugMode;
import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'app_router.dart';
import 'core/constants.dart';
import 'core/db/database.dart';
import 'core/db/perf_data.dart';
import 'core/db/providers.dart';
import 'core/db/seed.dart';
import 'core/theme/app_theme.dart';
import 'core/widgets/app_lifecycle_hooks.dart';
import 'core/widgets/home_widget_sync.dart';
import 'core/widgets/inactivity_sync.dart';
import 'core/widgets/plan_reminder_sync.dart';
import 'core/widgets/reminder_sync.dart';
import 'features/lock/lock_gate.dart';
import 'features/tour/tour_host.dart';
import 'core/widgets/tap_to_dismiss_keyboard.dart';
import 'core/widgets/money_text_field.dart';
import 'l10n/app_localizations.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  if (kPerfData) {
    // A test build (see perf_data.dart): a separate database, filled with years of history.
    final db = AppDatabase();
    await seedPerfData(db);
    runApp(ProviderScope(overrides: [databaseProvider.overrideWithValue(db)], child: const WaisApp()));
    return;
  }
  if (kDebugMode && const bool.fromEnvironment('SEED_SAMPLE')) {
    // A debug launch that starts with the sample data loaded (flutter run --dart-define=SEED_SAMPLE=true),
    // the same as More > Load sample data. It replaces what the app holds, so it is never on in a release build.
    final db = AppDatabase();
    await seedSampleData(db);
    runApp(ProviderScope(overrides: [databaseProvider.overrideWithValue(db)], child: const WaisApp()));
    return;
  }
  runApp(const ProviderScope(child: WaisApp()));
}

class WaisApp extends ConsumerStatefulWidget {
  const WaisApp({super.key});

  @override
  ConsumerState<WaisApp> createState() => _WaisAppState();
}

class _WaisAppState extends ConsumerState<WaisApp> {
  final _router = createAppRouter();

  @override
  void dispose() {
    _router.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final settings = ref.watch(settingsMapProvider).value;
    final accent = accentFor(settings?[SettingKeys.accent]);
    return MaterialApp.router(
      title: kAppName,
      debugShowCheckedModeBanner: false,
      theme: AppTheme.light(accent: accent),
      darkTheme: AppTheme.dark(accent: accent),
      locale: localeOf(settings),
      themeMode: themeModeFor(settings?[SettingKeys.themeMode]),
      routerConfig: _router,
      builder: (context, child) => LockGate(child: AppLifecycleHooks(child: ReminderSync(child: InactivitySync(child: PlanReminderSync(child: HomeWidgetSync(child: TourHost(router: _router, child: TapToDismissKeyboard(child: MoneyKeypadHost(child: child ?? const SizedBox.shrink()))))))))),
      localizationsDelegates: const [
        AppLocalizations.delegate,
        GlobalMaterialLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
      ],
      supportedLocales: AppLocalizations.supportedLocales,
    );
  }
}
