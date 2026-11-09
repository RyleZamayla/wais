import 'package:go_router/go_router.dart';

import 'core/widgets/placeholder_screen.dart';
import 'features/settings/settings_screen.dart';
import 'l10n/app_localizations.dart';
import 'shell.dart';

final appRouter = GoRouter(
  initialLocation: '/trans',
  routes: [
    StatefulShellRoute.indexedStack(
      builder: (context, state, shell) => AppShell(shell: shell),
      branches: [
        StatefulShellBranch(routes: [
          GoRoute(path: '/trans', builder: (c, s) => PlaceholderScreen(title: AppLocalizations.of(c)!.transTitle)),
        ]),
        StatefulShellBranch(routes: [
          GoRoute(path: '/stats', builder: (c, s) => PlaceholderScreen(title: AppLocalizations.of(c)!.tabStats)),
        ]),
        StatefulShellBranch(routes: [
          GoRoute(path: '/accounts', builder: (c, s) => PlaceholderScreen(title: AppLocalizations.of(c)!.tabAccounts)),
        ]),
        StatefulShellBranch(routes: [
          GoRoute(path: '/more', builder: (c, s) => const SettingsScreen()),
        ]),
      ],
    ),
  ],
);
