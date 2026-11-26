import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/db/providers.dart';
import '../../core/services/home_widgets.dart';
import '../../core/theme/app_theme.dart';
import '../../l10n/app_localizations.dart';

/// More > Home screen widgets: how to add them, and whether they show amounts.
class WidgetsScreen extends ConsumerStatefulWidget {
  const WidgetsScreen({super.key});

  @override
  ConsumerState<WidgetsScreen> createState() => _WidgetsScreenState();
}

class _WidgetsScreenState extends ConsumerState<WidgetsScreen> {
  bool? _canPin;

  @override
  void initState() {
    super.initState();
    ref.read(homeWidgetBridgeProvider).canPin().then((v) {
      if (mounted) setState(() => _canPin = v);
    });
  }

  Future<void> _pin(WidgetKind kind) async {
    final l = AppLocalizations.of(context)!;
    final messenger = ScaffoldMessenger.of(context);
    final ok = await ref.read(homeWidgetBridgeProvider).pin(kind);
    if (!ok) {
      messenger.showSnackBar(SnackBar(content: Text(l.widgetsAddCouldNot)));
    }
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context)!;
    final mc = context.mc;
    final settings = ref.watch(settingsMapProvider).value;
    final locked = flagOfOptIn(settings, SettingKeys.lockEnabled);
    final hide = locked || flagOfOptIn(settings, SettingKeys.widgetHideAmounts);
    final kinds = {
      WidgetKind.today: (
        Icons.local_fire_department_outlined,
        l.widgetKindToday,
      ),
      WidgetKind.budget: (Icons.donut_large_outlined, l.widgetKindBudget),
      WidgetKind.goal: (Icons.savings_outlined, l.widgetKindGoal),
      WidgetKind.quickAdd: (Icons.add_circle_outline, l.widgetKindQuickAdd),
    };
    return Scaffold(
      appBar: AppBar(title: Text(l.widgetsTitle)),
      body: ListView(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
            child: Text(
              Theme.of(context).platform == TargetPlatform.iOS
                  ? l.widgetsHelpIos
                  : l.widgetsHelp,
              style: TextStyle(color: mc.muted, fontSize: 12),
            ),
          ),
          SwitchListTile(
            secondary: const Icon(Icons.visibility_off_outlined),
            title: Text(l.widgetsHideAmounts),
            subtitle: Text(
              locked ? l.widgetsLockedNote : l.widgetsHideAmountsHelp,
            ),
            value: hide,
            onChanged: locked
                ? null
                : (v) => ref.putSetting(
                    SettingKeys.widgetHideAmounts,
                    v ? '1' : '0',
                  ),
          ),
          const Divider(height: 24),
          for (final e in kinds.entries)
            ListTile(
              key: ValueKey('widget-${e.key.name}'),
              leading: Icon(e.value.$1),
              title: Text(e.value.$2),
              trailing: _canPin == true
                  ? TextButton(
                      onPressed: () => _pin(e.key),
                      child: Text(l.widgetsAddToHome),
                    )
                  : null,
            ),
        ],
      ),
    );
  }
}
