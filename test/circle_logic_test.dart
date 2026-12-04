import 'package:flutter_test/flutter_test.dart';
import 'package:wais/core/db/tables.dart';
import 'package:wais/core/utils/circle.dart';

void main() {
  final first = DateTime(2026, 1, 15);

  test('the pot is everyone in, or everyone but the receiver', () {
    expect(circlePot(members: 10, contribution: 100000, receiverPays: true), 1000000);
    expect(circlePot(members: 10, contribution: 100000, receiverPays: false), 900000);
  });

  test('one round per member, dated by the frequency, with the pot on your turn', () {
    final r = buildCircleRounds(members: 4, contribution: 50000, myTurn: 3, receiverPays: true, frequency: PlanFrequency.monthly, first: first);
    expect(r.map((e) => e.round), [1, 2, 3, 4]);
    expect(r.map((e) => e.date.month), [1, 2, 3, 4]);
    expect(r.map((e) => e.payout), [0, 0, 200000, 0]);
    expect(r.every((e) => e.myContribution == 50000), isTrue);
  });

  test('when the receiver does not pay, your own round has no contribution and a smaller pot', () {
    final r = buildCircleRounds(members: 4, contribution: 50000, myTurn: 2, receiverPays: false, frequency: PlanFrequency.weekly, first: first);
    expect(r[1].myContribution, 0);
    expect(r[1].payout, 150000);
    expect(r.where((e) => e.myContribution > 0), hasLength(3));
  });

  test('your position runs negative after you take the pot and back to zero at the end', () {
    final r = buildCircleRounds(members: 4, contribution: 50000, myTurn: 1, receiverPays: true, frequency: PlanFrequency.monthly, first: first);
    expect(circlePositionAfter(r, 0), 0);
    expect(circlePositionAfter(r, 1), 50000 - 200000);
    expect(circlePositionAfter(r, 4), 0);
    final late = buildCircleRounds(members: 4, contribution: 50000, myTurn: 4, receiverPays: true, frequency: PlanFrequency.monthly, first: first);
    expect(circlePositionAfter(late, 3), 150000); // put in, nothing back yet
    expect(circlePositionAfter(late, 4), 0);
  });

  test('a circle that cannot exist builds nothing', () {
    expect(buildCircleRounds(members: 1, contribution: 100, myTurn: 1, receiverPays: true, frequency: PlanFrequency.monthly, first: first), isEmpty);
    expect(buildCircleRounds(members: 4, contribution: 100, myTurn: 5, receiverPays: true, frequency: PlanFrequency.monthly, first: first), isEmpty);
  });
}
