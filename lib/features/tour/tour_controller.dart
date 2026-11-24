import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/db/providers.dart';
import 'tour_steps.dart';

/// The step the app tour is on (an index into [TourStepId.values]), or null when no tour is running.
class TourController extends Notifier<int?> {
  @override
  int? build() => null;

  void start() => state = 0;

  void stop() => state = null;

  bool get isLast => state == TourStepId.values.length - 1;

  /// The new-transaction form only has an amount to point at once there is an account to add the
  /// entry to, so without one the tour steps over the form.
  bool _skipped(int i) => TourStepId.values[i].path == formPath && (ref.read(accountsProvider).value ?? const []).isEmpty;

  void next() {
    final s = state;
    if (s == null) return;
    var n = s + 1;
    while (n < TourStepId.values.length && _skipped(n)) {
      n++;
    }
    state = n < TourStepId.values.length ? n : null;
  }

  void back() {
    final s = state;
    if (s == null || s == 0) return;
    var n = s - 1;
    while (n > 0 && _skipped(n)) {
      n--;
    }
    state = n;
  }
}

final tourProvider = NotifierProvider<TourController, int?>(TourController.new);

/// The Journal tab the running tour wants showing (see [TourStepId.journalTab]); null when no tour is
/// running, and then the Journal keeps whatever tab the user is on.
class TourJournalTab extends Notifier<int?> {
  @override
  int? build() => null;

  void want(int? tab) => state = tab;
}

final tourJournalTabProvider = NotifierProvider<TourJournalTab, int?>(TourJournalTab.new);
