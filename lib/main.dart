import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'app_router.dart';
import 'core/constants.dart';
import 'core/theme/app_theme.dart';
import 'core/widgets/tap_to_dismiss_keyboard.dart';
import 'l10n/app_localizations.dart';

void main() {
  runApp(const ProviderScope(child: CashCompassApp()));
}

class CashCompassApp extends StatefulWidget {
  const CashCompassApp({super.key});

  @override
  State<CashCompassApp> createState() => _CashCompassAppState();
}

class _CashCompassAppState extends State<CashCompassApp> {
  final _router = createAppRouter();

  @override
  void dispose() {
    _router.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return MaterialApp.router(
      title: kAppName,
      debugShowCheckedModeBanner: false,
      theme: AppTheme.light(),
      darkTheme: AppTheme.dark(),
      themeMode: ThemeMode.dark, // dark by default; settings will switch this later
      routerConfig: _router,
      builder: (context, child) => TapToDismissKeyboard(child: child ?? const SizedBox.shrink()),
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
