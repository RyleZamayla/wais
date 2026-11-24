import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/db/providers.dart';
import '../../core/theme/app_theme.dart';
import '../../core/utils/period.dart';
import '../../core/utils/streak.dart';
import '../../l10n/app_localizations.dart';
import '../tour/tour_controller.dart';
import '../tour/tour_targets.dart';

/// A slim card at the top of the Trans tab: the logging streak, a way to mark a day with nothing
/// to log, and a shortcut to the savings goals.
class TodayCard extends ConsumerWidget {
  const TodayCard({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = AppLocalizations.of(context)!;
    final mc = Theme.of(context).extension<MoneyColors>()!;
    final txs = ref.watch(allTransactionsProvider).value;
    final settings = ref.watch(settingsMapProvider).value;
    // Wait for the data, so the card does not flash "Start a streak" while loading.
    if (txs == null || settings == null) return const SizedBox(height: 8);

    final today = dateOnly(ref.watch(clockProvider)());
    final rest = parseRestDays(settings[SettingKeys.restDays]);
    final streak = computeStreak(
      transactions: txs,
      restDays: rest,
      today: today,
    );
    // The tour points at the quiet-day button, which is otherwise gone once today is logged.
    final touring = ref.watch(tourProvider) != null;
    final hot = streak.current > 0;
    final color = hot ? AppColors.wallet : mc.muted;

    final title = hot ? l.streakDays(streak.current) : l.streakStart;
    final help = streak.todayDone
        ? l.streakDoneHelp(streak.longest)
        : (hot ? l.streakKeepHelp : l.streakStartHelp);

    Future<void> markQuietDay() async {
      final messenger = ScaffoldMessenger.of(context);
      final before = settings[SettingKeys.restDays];
      await ref.putSetting(
        SettingKeys.restDays,
        encodeRestDays({...rest, today}),
      );
      messenger
        ..hideCurrentSnackBar()
        ..showSnackBar(
          SnackBar(
            content: Text(l.streakRestMarked),
            action: SnackBarAction(
              label: l.undo,
              onPressed: () =>
                  ref.putSetting(SettingKeys.restDays, before ?? ''),
            ),
          ),
        );
    }

    return Padding(
      padding: const EdgeInsets.fromLTRB(12, 4, 12, 4),
      child: Material(
        key: tourKey(TourTarget.todayCard),
        color: Theme.of(context).colorScheme.surfaceContainer,
        borderRadius: BorderRadius.circular(14),
        child: Padding(
          padding: const EdgeInsets.fromLTRB(12, 8, 4, 8),
          child: Row(
            children: [
              Icon(
                streak.todayDone
                    ? Icons.local_fire_department
                    : Icons.local_fire_department_outlined,
                color: color,
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      style: const TextStyle(fontWeight: FontWeight.w600),
                    ),
                    Text(help, style: TextStyle(color: mc.muted, fontSize: 12)),
                  ],
                ),
              ),
              if (!streak.todayDone || touring)
                IconButton(
                  key: tourKey(TourTarget.quietDay),
                  tooltip: l.streakNothingToLog,
                  icon: const Icon(Icons.event_available_outlined),
                  onPressed: markQuietDay,
                ),
              IconButton(
                tooltip: l.goalsTitle,
                icon: const Icon(Icons.savings_outlined),
                onPressed: () => context.push('/goals'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
