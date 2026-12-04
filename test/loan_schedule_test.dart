import 'package:flutter_test/flutter_test.dart';
import 'package:wais/core/db/tables.dart';
import 'package:wais/core/utils/loan.dart';

void main() {
  final first = DateTime(2026, 1, 31);

  test('no interest splits the principal evenly and the last step takes the rounding', () {
    final s = buildLoanSchedule(principal: 100000, terms: 3, frequency: PlanFrequency.monthly, first: first);
    expect(s.steps.map((e) => e.principal), [33333, 33333, 33334]);
    expect(s.totalInterest, 0);
    expect(s.totalPrincipal, 100000);
  });

  test('flat interest charges the rate on the original amount for each year of the term', () {
    // 12% a year on 100,000.00 for 12 months = 12,000.00, spread evenly.
    final s = buildLoanSchedule(
        principal: 10000000, terms: 12, frequency: PlanFrequency.monthly, first: first, interestType: InterestType.flat, annualRate: 12);
    expect(s.totalInterest, 1200000);
    expect(s.steps.every((e) => e.interest == 100000), isTrue);
    expect(s.regularPayment, 833333 + 100000);
    expect(s.totalPrincipal, 10000000);
  });

  test('reducing interest follows the balance and pays the loan off exactly', () {
    final s = buildLoanSchedule(
        principal: 1000000, terms: 12, frequency: PlanFrequency.monthly, first: first, interestType: InterestType.reducing, annualRate: 12);
    expect(s.totalPrincipal, 1000000);
    // First month's interest is 1% of the full balance.
    expect(s.steps.first.interest, 10000);
    // The standard payment for 10,000.00 at 12% over 12 months is about 888.49.
    expect(s.regularPayment, closeTo(88849, 2));
    expect(s.steps.last.interest, lessThan(s.steps.first.interest));
  });

  test('monthly dates keep the original day, clamped to short months', () {
    expect(loanDueDate(first, PlanFrequency.monthly, 0), DateTime(2026, 1, 31));
    expect(loanDueDate(first, PlanFrequency.monthly, 1), DateTime(2026, 2, 28));
    expect(loanDueDate(first, PlanFrequency.monthly, 2), DateTime(2026, 3, 31));
    expect(loanDueDate(first, PlanFrequency.monthly, 12), DateTime(2027, 1, 31));
  });

  test('weekly and two-weekly dates step by days', () {
    expect(loanDueDate(DateTime(2026, 12, 28), PlanFrequency.weekly, 1), DateTime(2027, 1, 4));
    expect(loanDueDate(DateTime(2026, 12, 28), PlanFrequency.biweekly, 2), DateTime(2027, 1, 25));
  });

  test('nothing is built from an empty loan', () {
    expect(buildLoanSchedule(principal: 0, terms: 3, frequency: PlanFrequency.monthly, first: first).steps, isEmpty);
    expect(buildLoanSchedule(principal: 100, terms: 0, frequency: PlanFrequency.monthly, first: first).steps, isEmpty);
  });
}
