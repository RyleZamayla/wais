import 'package:go_router/go_router.dart';

import 'core/db/tables.dart';
import 'features/stats/stats_detail_screen.dart';
import 'features/stats/stats_screen.dart';
import 'features/transactions/bookmarks_screen.dart';
import 'features/transactions/filter_screen.dart';
import 'features/transactions/search_screen.dart';
import 'features/transactions/transaction_form_screen.dart';
import 'features/transactions/transactions_home_screen.dart';
import 'features/accounts/account_detail_screen.dart';
import 'features/accounts/account_form_screen.dart';
import 'features/accounts/account_groups_screen.dart';
import 'features/accounts/accounts_screen.dart';
import 'features/settings/budget_setting_screen.dart';
import 'features/settings/category_settings_screen.dart';
import 'features/settings/settings_screen.dart';
import 'shell.dart';

/// Each app instance owns its router (keeps tests and hot restarts isolated).
GoRouter createAppRouter() => GoRouter(
  initialLocation: '/trans',
  routes: [
    StatefulShellRoute.indexedStack(
      builder: (context, state, shell) => AppShell(shell: shell),
      branches: [
        StatefulShellBranch(routes: [
          GoRoute(path: '/trans', builder: (c, s) => const TransactionsHomeScreen()),
        ]),
        StatefulShellBranch(routes: [
          GoRoute(path: '/stats', builder: (c, s) => const StatsScreen()),
        ]),
        StatefulShellBranch(routes: [
          GoRoute(path: '/accounts', builder: (c, s) => const AccountsScreen()),
        ]),
        StatefulShellBranch(routes: [
          GoRoute(path: '/more', builder: (c, s) => const SettingsScreen()),
        ]),
      ],
    ),
    // '/transactions/new', '/search' and '/bookmarks' must precede '/transactions/:id'. Optional ?copy=<id> pre-fills from a transaction.
    GoRoute(
      path: '/transactions/new',
      builder: (c, s) => TransactionFormScreen(copyFromId: int.tryParse(s.uri.queryParameters['copy'] ?? '')),
    ),
    GoRoute(path: '/transactions/search', builder: (c, s) => const SearchScreen()),
    GoRoute(path: '/transactions/bookmarks', builder: (c, s) => const BookmarksScreen()),
    GoRoute(path: '/filter', builder: (c, s) => const FilterScreen()),
    GoRoute(path: '/transactions/:id', builder: (c, s) => TransactionFormScreen(txId: int.parse(s.pathParameters['id']!))),
    // Full-screen routes (no bottom bar). '/accounts/add' must precede '/accounts/:id'.
    GoRoute(path: '/accounts/add', builder: (c, s) => const AccountFormScreen()),
    GoRoute(path: '/accounts/:id', builder: (c, s) => AccountDetailScreen(accountId: int.parse(s.pathParameters['id']!))),
    GoRoute(path: '/accounts/:id/edit', builder: (c, s) => AccountFormScreen(accountId: int.parse(s.pathParameters['id']!))),
    GoRoute(
      path: '/stats/category',
      builder: (c, s) => StatsDetailScreen.category(
        type: s.uri.queryParameters['type'] == 'income' ? TxType.income : TxType.expense,
        categoryId: int.tryParse(s.uri.queryParameters['id'] ?? '') ?? -1,
      ),
    ),
    GoRoute(
      path: '/stats/note',
      builder: (c, s) => StatsDetailScreen.note(
        type: s.uri.queryParameters['type'] == 'income' ? TxType.income : TxType.expense,
        noteKey: s.uri.queryParameters['text'] ?? '',
      ),
    ),
    GoRoute(path: '/more/budget', builder: (c, s) => const BudgetSettingScreen()),
    GoRoute(path: '/more/account-groups', builder: (c, s) => const AccountGroupsScreen()),
    GoRoute(
      path: '/more/categories/:type',
      builder: (c, s) => CategorySettingsScreen(type: s.pathParameters['type'] == 'income' ? TxType.income : TxType.expense),
    ),
  ],
);
