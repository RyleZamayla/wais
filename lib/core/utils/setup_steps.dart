/// The getting-started checklist. Every step ticks itself from what the app can see; ids are not stored.
enum SetupStepId { tour, account, transaction, budget, backup, reminder, passcode, goal }

class SetupStep {
  const SetupStep(this.id, this.done);
  final SetupStepId id;
  final bool done;
}

/// Someone with this many transactions or more has clearly found their way around, so the card on
/// the Journal tab stays away (the checklist is still under More > Getting started).
const int kEstablishedTransactions = 30;

List<SetupStep> computeSetupSteps({
  required bool tourDone,
  required int accounts,
  required int manualTransactions,
  required bool hasBudget,
  required bool backedUp,
  required bool reminderOn,
  required bool passcodeOn,
  required int goals,
}) =>
    [
      SetupStep(SetupStepId.tour, tourDone),
      SetupStep(SetupStepId.account, accounts > 0),
      SetupStep(SetupStepId.transaction, manualTransactions > 0),
      SetupStep(SetupStepId.budget, hasBudget),
      SetupStep(SetupStepId.backup, backedUp),
      SetupStep(SetupStepId.reminder, reminderOn),
      SetupStep(SetupStepId.passcode, passcodeOn),
      SetupStep(SetupStepId.goal, goals > 0),
    ];

/// The card on the Journal tab is for people who are still getting started: not closed by the
/// user, not finished, and not already an established user.
bool setupCardVisible({required List<SetupStep> steps, required bool hidden, required int totalTransactions}) =>
    !hidden && totalTransactions < kEstablishedTransactions && steps.any((s) => !s.done);
