import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import 'features/transactions/transaction_providers.dart';
import 'l10n/app_localizations.dart';
import 'features/tour/tour_targets.dart';

class AppShell extends ConsumerStatefulWidget {
  const AppShell({super.key, required this.shell});
  final StatefulNavigationShell shell;

  @override
  ConsumerState<AppShell> createState() => _AppShellState();
}

class _AppShellState extends ConsumerState<AppShell> {
  static const _doubleTap = Duration(milliseconds: 400);
  DateTime? _lastJournalTap;

  void _select(int i) {
    final shell = widget.shell;
    if (i == 0) {
      // Two quick taps on Journal take it back to its Days tab.
      final now = DateTime.now();
      final last = _lastJournalTap;
      if (last != null && now.difference(last) <= _doubleTap) {
        ref.read(journalDaysRequestProvider.notifier).request();
        _lastJournalTap = null;
      } else {
        _lastJournalTap = now;
      }
    }
    shell.goBranch(i, initialLocation: i == shell.currentIndex);
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context)!;
    return Scaffold(
      body: widget.shell,
      bottomNavigationBar: NavigationBar(
        selectedIndex: widget.shell.currentIndex,
        onDestinationSelected: _select,
        destinations: [
          NavigationDestination(icon: const Icon(Icons.menu_book_outlined), selectedIcon: const Icon(Icons.menu_book), label: l.transTitle),
          NavigationDestination(key: tourKey(TourTarget.navStats), icon: const Icon(Icons.bar_chart_outlined), selectedIcon: const Icon(Icons.bar_chart), label: l.tabStats),
          NavigationDestination(key: tourKey(TourTarget.navAccounts), icon: const Icon(Icons.account_balance_wallet_outlined), selectedIcon: const Icon(Icons.account_balance_wallet), label: l.tabAccounts),
          NavigationDestination(key: tourKey(TourTarget.navMore), icon: const Icon(Icons.more_horiz), label: l.tabMore),
        ],
      ),
    );
  }
}
