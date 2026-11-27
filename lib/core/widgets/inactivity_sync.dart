import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../l10n/app_localizations.dart';
import '../db/providers.dart';
import '../services/inactivity_sync.dart';

/// Keeps the inactive-account notifications in step with what has been logged. They are planned
/// again when the app opens or comes back to the foreground (a new day may have begun), and
/// whenever a transaction, an account, the on/off switch or the notification time changes.
/// While the feature is off, anything left scheduled is cleared.
class InactivitySync extends ConsumerStatefulWidget {
  const InactivitySync({super.key, required this.child});
  final Widget child;

  @override
  ConsumerState<InactivitySync> createState() => _InactivitySyncState();
}

class _InactivitySyncState extends ConsumerState<InactivitySync> with WidgetsBindingObserver {
  /// What was last scheduled, to act only on a change. Null forces a new schedule.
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
    if (state == AppLifecycleState.resumed && mounted) setState(() => _last = null);
  }

  @override
  Widget build(BuildContext context) {
    final settings = ref.watch(settingsMapProvider).value;
    final accounts = ref.watch(accountsProvider).value;
    final txs = ref.watch(allTransactionsProvider).value;
    final now = ref.watch(clockProvider)();
    final l = AppLocalizations.of(context);
    if (settings != null && accounts != null && txs != null && l != null) {
      final scheduler = ref.read(reminderSchedulerProvider);
      if (!flagOfOptIn(settings, SettingKeys.inactivityEnabled)) {
        if (_last != 'off') {
          _last = 'off';
          WidgetsBinding.instance.addPostFrameCallback((_) async {
            try {
              await scheduler.cancelInactivity();
            } catch (_) {
              // Clearing notifications must never get in the way of the app.
            }
          });
        }
      } else {
        final alerts = inactivityAlerts(l: l, settings: settings, accounts: accounts, transactions: txs, now: now);
        final signature = [for (final a in alerts) '${a.accountId}|${a.when.toIso8601String()}|${a.weekly}|${a.title}'].join(';');
        if (signature != _last) {
          _last = signature;
          WidgetsBinding.instance.addPostFrameCallback((_) async {
            try {
              await scheduler.scheduleInactivity(alerts);
            } catch (_) {
              // A notification that cannot be scheduled must never get in the way of the app.
            }
          });
        }
      }
    }
    return widget.child;
  }
}
