import 'package:go_router/go_router.dart';

import 'core/db/tables.dart';
import 'features/stats/stats_detail_screen.dart';
import 'features/stats/stats_screen.dart';
import 'features/transactions/bookmarks_screen.dart';
import 'features/transactions/filter_screen.dart';
import 'features/transactions/group_expenses_screen.dart';
import 'features/transactions/search_screen.dart';
import 'features/transactions/transaction_form_screen.dart';
import 'features/transactions/transactions_home_screen.dart';
import 'features/milestones/milestones_screen.dart';
import 'features/goals/goal_detail_screen.dart';
import 'features/goals/goal_form_screen.dart';
import 'features/goals/goals_screen.dart';
import 'features/plans/circle_form_screen.dart';
import 'features/plans/coop_form_screen.dart';
import 'features/plans/loan_form_screen.dart';
import 'features/plans/plan_detail_screen.dart';
import 'features/plans/plan_edit_screen.dart';
import 'features/plans/plan_reminders_screen.dart';
import 'features/plans/plans_screen.dart';
import 'features/events/event_detail_screen.dart';
import 'features/events/event_form_screen.dart';
import 'features/events/events_screen.dart';
import 'features/accounts/account_detail_screen.dart';
import 'features/accounts/account_form_screen.dart';
import 'features/accounts/account_groups_screen.dart';
import 'features/accounts/accounts_screen.dart';
import 'features/settings/about_screen.dart';
import 'features/settings/privacy_screen.dart';
import 'features/settings/widgets_screen.dart';
import 'features/settings/alarm_screen.dart';
import 'features/settings/inactivity_screen.dart';
import 'features/settings/backup_screen.dart';
import 'features/settings/budget_setting_screen.dart';
import 'features/settings/category_settings_screen.dart';
import 'features/settings/copy_paste_screen.dart';
import 'features/settings/currency_screens.dart';
import 'features/settings/passcode_screens.dart';
import 'features/settings/repeat_setting_screen.dart';
import 'features/settings/style_language_screens.dart';
import 'features/settings/tag_settings_screen.dart';
import 'features/settings/transaction_settings_screen.dart';
import 'features/settings/settings_screen.dart';
import 'shell.dart';
import 'features/setup/setup_widgets.dart';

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
      builder: (c, s) => TransactionFormScreen(
        copyFromId: int.tryParse(s.uri.queryParameters['copy'] ?? ''),
        initialEventId: int.tryParse(s.uri.queryParameters['event'] ?? ''),
      ),
    ),
    GoRoute(path: '/transactions/group/:id', builder: (c, s) => GroupExpensesScreen(groupId: int.parse(s.pathParameters['id']!))),
    GoRoute(path: '/transactions/search', builder: (c, s) => const SearchScreen()),
    GoRoute(path: '/transactions/bookmarks', builder: (c, s) => const BookmarksScreen()),
    GoRoute(path: '/filter', builder: (c, s) => const FilterScreen()),
    GoRoute(path: '/transactions/:id', builder: (c, s) => TransactionFormScreen(txId: int.parse(s.pathParameters['id']!))),
    // Planned events. '/events/new' must precede '/events/:id'.
    GoRoute(path: '/events/new', builder: (c, s) => EventFormScreen(pickMode: s.uri.queryParameters['pick'] == '1')),
    GoRoute(path: '/events/:id', builder: (c, s) => EventDetailScreen(eventId: int.parse(s.pathParameters['id']!))),
    GoRoute(path: '/events/:id/edit', builder: (c, s) => EventFormScreen(eventId: int.parse(s.pathParameters['id']!))),
    GoRoute(path: '/more/getting-started', builder: (c, s) => const GettingStartedScreen()),
    GoRoute(path: '/milestones', builder: (c, s) => const MilestonesScreen()),
    // Savings goals. '/goals/new' must precede '/goals/:id'.
    GoRoute(path: '/goals', builder: (c, s) => const GoalsScreen()),
    GoRoute(path: '/goals/new', builder: (c, s) => const GoalFormScreen()),
    GoRoute(path: '/goals/:id', builder: (c, s) => GoalDetailScreen(goalId: int.parse(s.pathParameters['id']!))),
    GoRoute(path: '/goals/:id/edit', builder: (c, s) => GoalFormScreen(goalId: int.parse(s.pathParameters['id']!))),
    // Plans (loans, circles). '/plans/new-...' must precede '/plans/:id'.
    GoRoute(path: '/plans', builder: (c, s) => const PlansScreen()),
    GoRoute(
      path: '/plans/new-loan',
      builder: (c, s) => LoanFormScreen(
        kind: s.uri.queryParameters['kind'] == 'lent' ? PlanKind.loanLent : PlanKind.loanBorrowed,
        adoptAccountId: int.tryParse(s.uri.queryParameters['adopt'] ?? ''),
      ),
    ),
    GoRoute(path: '/plans/reminders', builder: (c, s) => const PlanRemindersScreen()),
    GoRoute(path: '/plans/new-circle', builder: (c, s) => const CircleFormScreen()),
    GoRoute(path: '/plans/new-coop', builder: (c, s) => const CoopFormScreen()),
    GoRoute(path: '/plans/:id', builder: (c, s) => PlanDetailScreen(planId: int.parse(s.pathParameters['id']!))),
    GoRoute(path: '/plans/:id/edit', builder: (c, s) => PlanEditScreen(planId: int.parse(s.pathParameters['id']!))),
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
    GoRoute(path: '/more/transaction-settings', builder: (c, s) => const TransactionSettingsScreen()),
    GoRoute(path: '/more/style', builder: (c, s) => const StyleScreen()),
    GoRoute(path: '/more/widgets', builder: (c, s) => const WidgetsScreen()),
    GoRoute(path: '/more/about', builder: (c, s) => const AboutScreen()),
    GoRoute(path: '/more/privacy', builder: (c, s) => const PrivacyScreen()),
    GoRoute(path: '/more/language', builder: (c, s) => const LanguageScreen()),
    GoRoute(path: '/more/alarm', builder: (c, s) => const AlarmScreen()),
    GoRoute(path: '/more/inactivity', builder: (c, s) => const InactivityScreen()),
    GoRoute(path: '/more/backup', builder: (c, s) => const BackupScreen()),
    GoRoute(path: '/more/passcode', builder: (c, s) => const PasscodeScreen()),
    GoRoute(path: '/more/passcode/flow', builder: (c, s) => PasscodeFlowScreen(mode: s.uri.queryParameters['mode'] ?? 'set')),
    GoRoute(path: '/more/repeat', builder: (c, s) => const RepeatSettingScreen()),
    GoRoute(path: '/more/copy-paste', builder: (c, s) => const CopyPasteScreen()),
    GoRoute(path: '/more/tags', builder: (c, s) => const TagSettingsScreen()),
    GoRoute(path: '/more/currency', builder: (c, s) => const MainCurrencyScreen()),
    GoRoute(path: '/more/events', builder: (c, s) => const EventsScreen()),
    GoRoute(path: '/more/budget', builder: (c, s) => const BudgetSettingScreen()),
    GoRoute(path: '/more/account-groups', builder: (c, s) => const AccountGroupsScreen()),
    GoRoute(
      path: '/more/categories/:type',
      builder: (c, s) => CategorySettingsScreen(type: s.pathParameters['type'] == 'income' ? TxType.income : TxType.expense),
    ),
  ],
);
