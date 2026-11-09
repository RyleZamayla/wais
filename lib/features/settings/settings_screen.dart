import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/db/providers.dart';
import '../../core/db/seed.dart';
import '../../l10n/app_localizations.dart';

class SettingsScreen extends ConsumerWidget {
  const SettingsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = AppLocalizations.of(context)!;
    return Scaffold(
      appBar: AppBar(title: Text(l.settingsTitle)),
      body: ListView(children: [
        ListTile(
          leading: const Icon(Icons.add_circle_outline),
          title: Text(l.incomeCategorySetting),
          onTap: () => context.push('/more/categories/income'),
        ),
        ListTile(
          leading: const Icon(Icons.remove_circle_outline),
          title: Text(l.expenseCategorySetting),
          onTap: () => context.push('/more/categories/expense'),
        ),
        ListTile(
          leading: const Icon(Icons.savings_outlined),
          title: Text(l.budgetSetting),
          onTap: () => context.push('/more/budget'),
        ),
        ListTile(
          leading: const Icon(Icons.account_balance_wallet_outlined),
          title: Text(l.accountsSetting),
          subtitle: Text(l.accountGroups),
          onTap: () => context.push('/more/account-groups'),
        ),
        ListTile(
          leading: const Icon(Icons.auto_awesome_outlined),
          title: Text(l.myFeatures),
          subtitle: Text(l.comingInPhase),
        ),
        if (kDebugMode)
          ListTile(
            leading: const Icon(Icons.bug_report_outlined),
            title: Text(l.seedData),
            onTap: () async {
              final messenger = ScaffoldMessenger.of(context);
              await seedSampleData(ref.read(databaseProvider));
              messenger.showSnackBar(SnackBar(content: Text(l.seedDone)));
            },
          ),
      ]),
    );
  }
}
