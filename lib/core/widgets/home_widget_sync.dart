import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../l10n/app_localizations.dart';
import '../db/providers.dart';
import '../services/home_widgets.dart';
import '../utils/streak.dart';
import '../utils/widget_snapshot.dart';

/// Keeps the home screen widgets in step with the data. Whenever something a widget shows changes,
/// or the app comes back to the foreground (a new day may have begun), the latest figures are
/// handed to the native side. Amounts are hidden while the passcode is on, or when the user chose to.
class HomeWidgetSync extends ConsumerStatefulWidget {
  const HomeWidgetSync({super.key, required this.child});
  final Widget child;

  @override
  ConsumerState<HomeWidgetSync> createState() => _HomeWidgetSyncState();
}

class _HomeWidgetSyncState extends ConsumerState<HomeWidgetSync>
    with WidgetsBindingObserver {
  /// What was last sent, to send only on a change. Null forces a new send.
  String? _last;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed && mounted) {
      setState(() => _last = null);
    }
  }

  @override
  Widget build(BuildContext context) {
    final settings = ref.watch(settingsMapProvider).value;
    final txs = ref.watch(allTransactionsProvider).value;
    final accounts = ref.watch(accountsProvider).value;
    final budgets = ref.watch(budgetsProvider).value;
    final goals = ref.watch(goalsProvider).value;
    final contributions = ref.watch(goalContributionsProvider).value;
    final now = ref.watch(clockProvider)();
    final l = AppLocalizations.of(context);
    if (settings != null &&
        txs != null &&
        accounts != null &&
        budgets != null &&
        goals != null &&
        contributions != null &&
        l != null) {
      final snapshot = buildWidgetSnapshot(
        transactions: txs,
        restDays: parseRestDays(settings[SettingKeys.restDays]),
        budgets: budgets,
        goals: goals,
        contributions: contributions,
        accounts: accounts,
        today: now,
        monthStartDay: monthStartDayOf(settings),
      );
      final hidden =
          flagOfOptIn(settings, SettingKeys.widgetHideAmounts) ||
          flagOfOptIn(settings, SettingKeys.lockEnabled);
      final payload = widgetPayload(
        snapshot,
        l,
        moneyOf(settings),
        hidden: hidden,
      );
      final signature = jsonEncode(payload);
      if (signature != _last) {
        _last = signature;
        final bridge = ref.read(homeWidgetBridgeProvider);
        WidgetsBinding.instance.addPostFrameCallback(
          (_) => bridge.update(payload),
        );
      }
    }
    return widget.child;
  }
}
