import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'tour_steps.dart';

/// The step the app tour is on (an index into [TourStepId.values]), or null when no tour is running.
class TourController extends Notifier<int?> {
  @override
  int? build() => null;

  void start() => state = 0;

  void stop() => state = null;

  bool get isLast => state == TourStepId.values.length - 1;

  void next() {
    final s = state;
    if (s == null) return;
    state = s + 1 < TourStepId.values.length ? s + 1 : null;
  }

  void back() {
    final s = state;
    if (s != null && s > 0) state = s - 1;
  }
}

final tourProvider = NotifierProvider<TourController, int?>(TourController.new);
