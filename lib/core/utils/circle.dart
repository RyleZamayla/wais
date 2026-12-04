import '../db/tables.dart';
import 'loan.dart';

/// One round of a savings circle (paluwagan): everyone puts in, one member takes the pot.
class CircleRound {
  const CircleRound({required this.round, required this.date, required this.myContribution, required this.payout});
  final int round; // 1-based; the member whose turn it is takes the pot in this round
  final DateTime date;

  /// What you put in this round; 0 when you take the pot and the circle does not ask the receiver to pay.
  final int myContribution;

  /// What you receive this round; 0 unless it is your turn.
  final int payout;
}

/// The pot one member takes: every member's contribution, or every other member's when the
/// receiver does not pay into their own round ([receiverPays] false).
int circlePot({required int members, required int contribution, required bool receiverPays}) =>
    contribution * (receiverPays ? members : members - 1);

/// The rounds of a circle with [members] people (and so [members] rounds). [myTurn] is the round
/// in which you take the pot.
List<CircleRound> buildCircleRounds({
  required int members,
  required int contribution,
  required int myTurn,
  required bool receiverPays,
  required PlanFrequency frequency,
  required DateTime first,
}) {
  if (members < 2 || contribution <= 0 || myTurn < 1 || myTurn > members) return const [];
  final pot = circlePot(members: members, contribution: contribution, receiverPays: receiverPays);
  return [
    for (var k = 1; k <= members; k++)
      CircleRound(
        round: k,
        date: loanDueDate(first, frequency, k - 1),
        myContribution: k == myTurn && !receiverPays ? 0 : contribution,
        payout: k == myTurn ? pot : 0,
      ),
  ];
}

/// Where your account with the circle stands after the first [done] rounds: what you put in, less
/// the pot if you have already had it. Negative = you took the pot and still owe the later rounds.
int circlePositionAfter(List<CircleRound> rounds, int done) {
  var bal = 0;
  for (final r in rounds.take(done)) {
    bal += r.myContribution - r.payout;
  }
  return bal;
}
