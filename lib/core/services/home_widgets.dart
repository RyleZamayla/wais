import 'package:flutter/services.dart';

import '../../l10n/app_localizations.dart';
import '../utils/money.dart';
import '../utils/widget_snapshot.dart';

/// The kinds of home screen widget, named as the native side names them.
enum WidgetKind { today, budget, goal, quickAdd }

/// The link to the phone's home screen widgets. The app hands over a finished payload of text and
/// numbers; the native widgets only draw it, so they never need the database.
abstract class HomeWidgetBridge {
  /// Stores the latest payload and redraws any widgets on the home screen.
  Future<void> update(Map<String, Object?> payload);

  /// Whether the launcher can be asked to add a widget (Android 8+ with a launcher that allows it).
  Future<bool> canPin();

  /// Asks the launcher to add a widget. The system shows its own confirmation. False when it could not.
  Future<bool> pin(WidgetKind kind);
}

/// Talks to the native side over a method channel. Anywhere without widgets (tests, desktop,
/// a platform that has not got them yet) every call quietly does nothing.
class ChannelHomeWidgetBridge implements HomeWidgetBridge {
  static const _channel = MethodChannel('wais/widgets');

  @override
  Future<void> update(Map<String, Object?> payload) async {
    try {
      await _channel.invokeMethod<void>('update', payload);
    } on MissingPluginException {
      // No widgets here.
    } on PlatformException {
      // A widget that cannot be refreshed must never get in the way of the app.
    }
  }

  @override
  Future<bool> canPin() async {
    try {
      return await _channel.invokeMethod<bool>('canPin') ?? false;
    } on MissingPluginException {
      return false;
    } on PlatformException {
      return false;
    }
  }

  @override
  Future<bool> pin(WidgetKind kind) async {
    try {
      return await _channel.invokeMethod<bool>('pin', kind.name) ?? false;
    } on MissingPluginException {
      return false;
    } on PlatformException {
      return false;
    }
  }
}

String _two(int n) => n.toString().padLeft(2, '0');
String _dayKey(DateTime d) => '${d.year}-${_two(d.month)}-${_two(d.day)}';

const _dots = '••••';

List<double> _weekShape(List<int> days) {
  final top = days.fold<int>(0, (a, b) => b > a ? b : a);
  return [for (final d in days) top <= 0 ? 0.0 : d / top];
}

/// Everything the native widgets show, as ready-to-draw text and numbers. [hidden] swaps every
/// amount for dots (rings and counts stay). The native side compares `day` and `monthStart` with
/// today's date and shows a dash for figures that belong to an earlier day or month.
Map<String, Object?> widgetPayload(
  WidgetSnapshot s,
  AppLocalizations l,
  MoneyFormatter money, {
  required bool hidden,
}) {
  // Widgets are glanced at, so no cents; the goal line is shorter still.
  String m(int minor) => hidden ? _dots : money.whole(minor);
  String short(int minor) => hidden ? _dots : money.short(minor);
  final goal = s.goal, progress = s.goalProgress;
  final left = s.budgetLeft;
  return {
    'version': 1,
    'day': _dayKey(s.day),
    'monthStart': _dayKey(s.monthStart),
    'monthEnd': _dayKey(
      DateTime(s.day.year, s.day.month, s.day.day + s.daysLeftInMonth),
    ), // first day of the next budget month
    'hidden': hidden,
    'lblToday': l.widgetToday,
    'lblAdd': l.widgetAdd,
    'lblOpen': l.widgetOpenToUpdate,
    'lblBudget': l.widgetBudget,
    'lblSpent': l.widgetSpent,
    // Today and streak
    'todaySpent': m(s.todaySpent),
    'todayNote': s.todayLogged ? l.widgetLogged : l.widgetNothingLogged,
    'streak': s.streak,
    'streakText': s.streak > 0 ? l.streakDays(s.streak) : l.streakStart,
    'streakDone': s.streakDone,
    // Shape of the last seven days (0 to 1 against the busiest day); bars only, so safe to show while amounts are hidden.
    'week': _weekShape(s.last7),
    // Month budget
    'hasBudget': s.hasBudget,
    'budgetBig': s.hasBudget ? m(left < 0 ? -left : left) : l.widgetSetBudget,
    'budgetSub': !s.hasBudget
        ? ''
        : (s.overBudget
              ? l.widgetOverBudget
              : l.widgetLeftOf(m(s.budgetTotal))),
    'budgetFraction': s.budgetFraction,
    'budgetOver': s.overBudget,
    'budgetDays': l.widgetDaysLeft(s.daysLeftInMonth),
    // Savings goal
    'hasGoal': goal != null,
    'goalName': goal?.name ?? l.widgetNoGoal,
    'goalBig': progress == null
        ? ''
        : (progress.reached
              ? l.widgetGoalReached
              : '${(progress.fraction * 100).floor()}%'),
    'goalSub': progress == null
        ? ''
        : l.widgetGoalOf(short(progress.saved), short(progress.target)),
    'goalFraction': progress?.fraction ?? 0.0,
    'goalReached': progress?.reached ?? false,
    'goalColor': goal?.colorValue ?? 0xFF2EC4B6,
  };
}
