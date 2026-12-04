import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/db/providers.dart';
import '../../core/db/seed.dart';
import '../../core/theme/app_theme.dart';
import '../../core/widgets/wais_mark.dart';
import '../../l10n/app_localizations.dart';
import '../milestones/milestones_screen.dart';
import '../tour/tour_targets.dart';
import '../setup/setup_widgets.dart';
import '../tour/tour_controller.dart';

/// The More tab.
class SettingsScreen extends ConsumerWidget {
  const SettingsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = AppLocalizations.of(context)!;
    final settings = ref.watch(settingsMapProvider).value;
    final main = currencyOf(settings);

    Widget section(String title) => Padding(
          padding: const EdgeInsets.fromLTRB(16, 20, 16, 4),
          child: Text(title, style: TextStyle(color: context.mc.muted, fontSize: 12, fontWeight: FontWeight.w600)),
        );
    Widget tile(IconData icon, String title, String route, {String? subtitle, Key? key}) => ListTile(
          key: key,
          leading: Icon(icon),
          title: Text(title),
          subtitle: subtitle == null ? null : Text(subtitle),
          trailing: Icon(Icons.chevron_right, color: context.mc.muted),
          onTap: () => context.push(route),
        );
    final setup = setupOf(ref);
    final milestones = milestonesOf(ref);
    final unseen = unseenMilestones(milestones, settings);
    String onOff(bool v) => v ? l.on : l.off;

    return Scaffold(
      appBar: AppBar(title: Text(l.settingsTitle)),
      body: ListView(padding: const EdgeInsets.only(bottom: 32), children: [
        ListTile(
          contentPadding: const EdgeInsets.fromLTRB(16, 8, 16, 8),
          leading: const WaisMark(size: 44),
          title: Text(l.appName, style: Theme.of(context).textTheme.titleMedium),
          subtitle: Text(l.aboutTagline),
          onTap: () => context.push('/more/about'),
        ),
        tile(
          Icons.school_outlined,
          l.gettingStartedTitle,
          '/more/getting-started',
          subtitle: setup == null ? null : l.setupProgress(setup.steps.where((s) => s.done).length, setup.steps.length),
        ),
        ListTile(
          leading: const Icon(Icons.play_circle_outline),
          title: Text(l.appTourTitle),
          subtitle: Text(l.appTourSubtitle),
          trailing: Icon(Icons.chevron_right, color: context.mc.muted),
          onTap: () => ref.read(tourProvider.notifier).start(),
        ),
        section(l.sectionTrans),
        tile(Icons.menu_book_outlined, l.transactionSettings, '/more/transaction-settings'),
        tile(Icons.repeat, l.repeatSetting, '/more/repeat', key: tourKey(TourTarget.moreRepeat)),
        tile(Icons.content_copy_outlined, l.copyPasteSettings, '/more/copy-paste'),
        section(l.sectionCategoryAccounts),
        tile(Icons.add_circle_outline, l.incomeCategorySetting, '/more/categories/income'),
        tile(Icons.remove_circle_outline, l.expenseCategorySetting, '/more/categories/expense'),
        tile(Icons.account_balance_wallet_outlined, l.accountsSetting, '/more/account-groups', subtitle: l.accountGroups),
        tile(Icons.price_check_outlined, l.budgetSetting, '/more/budget'),
        tile(Icons.celebration_outlined, l.eventsTitle, '/more/events', key: tourKey(TourTarget.moreEvents)),
        tile(Icons.savings_outlined, l.goalsTitle, '/goals', key: tourKey(TourTarget.moreGoals), subtitle: l.goalsCount(ref.watch(goalsProvider).value?.length ?? 0)),
        tile(Icons.account_balance_outlined, l.plansTitle, '/plans', key: tourKey(TourTarget.morePlans), subtitle: l.plansCount(ref.watch(plansProvider).value?.length ?? 0)),
        ListTile(
          key: tourKey(TourTarget.moreMilestones),
          leading: Badge(isLabelVisible: unseen > 0, smallSize: 9, child: const Icon(Icons.emoji_events_outlined)),
          title: Text(l.milestonesTitle),
          subtitle: milestones == null
              ? null
              : Text(unseen > 0 ? l.milestonesNew(unseen) : l.milestonesCount(milestones.where((m) => m.earned).length, milestones.length)),
          trailing: Icon(Icons.chevron_right, color: context.mc.muted),
          onTap: () => context.push('/milestones'),
        ),
        tile(Icons.sell_outlined, l.tagSettings, '/more/tags'),
        section(l.sectionSettings),
        tile(Icons.settings_backup_restore, l.backupTitle, '/more/backup', key: tourKey(TourTarget.moreBackup)),
        tile(Icons.lock_outline, l.passcodeTitle, '/more/passcode', key: tourKey(TourTarget.morePasscode), subtitle: onOff(flagOfOptIn(settings, SettingKeys.lockEnabled))),
        tile(Icons.payments_outlined, l.mainCurrency, '/more/currency', subtitle: l.currencyOption(main.code, main.symbol)),
        tile(Icons.notifications_none, l.alarmSetting, '/more/alarm', key: tourKey(TourTarget.moreReminder), subtitle: onOff(flagOfOptIn(settings, SettingKeys.reminderEnabled))),
        tile(Icons.history_toggle_off, l.inactivitySetting, '/more/inactivity', subtitle: onOff(flagOfOptIn(settings, SettingKeys.inactivityEnabled))),
        tile(Icons.palette_outlined, l.styleSetting, '/more/style', key: tourKey(TourTarget.moreStyle)),
        tile(Icons.widgets_outlined, l.widgetsTitle, '/more/widgets', subtitle: l.widgetsSubtitle),
        tile(Icons.language, l.languageSetting, '/more/language'),
        tile(Icons.info_outline, l.aboutSetting, '/more/about'),
        tile(Icons.verified_user_outlined, l.privacySetting, '/more/privacy', subtitle: l.privacySettingSubtitle),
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
