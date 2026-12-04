import 'package:flutter_test/flutter_test.dart';
import 'package:wais/core/db/repositories.dart';
import 'package:wais/core/db/tables.dart';
import 'package:wais/core/utils/coop.dart';

PlanEntryInfo e(PlanEntryKind kind, int amount, int bucket, {bool paid = true}) => PlanEntryInfo(
      id: 1, planId: 1, seq: 1, kind: kind, dueDate: DateTime(2026, 1, 1), amount: amount,
      principalPart: 0, interestPart: 0, paid: paid, bucket: bucket,
    );

void main() {
  test('contributions and deposits add to their bucket, withdrawals take away', () {
    final b = coopBalances([
      e(PlanEntryKind.contribution, 10000, PlanBucket.shareCapital),
      e(PlanEntryKind.contribution, 10000, PlanBucket.shareCapital),
      e(PlanEntryKind.deposit, 50000, PlanBucket.savings),
      e(PlanEntryKind.withdrawal, 20000, PlanBucket.savings),
    ]);
    expect((b.shareCapital, b.savings, b.total), (20000, 30000, 50000));
  });

  test('steps that are not paid yet do not count', () {
    final b = coopBalances([e(PlanEntryKind.contribution, 10000, PlanBucket.shareCapital, paid: false)]);
    expect(b.total, 0);
  });

  test('a dividend kept in the coop adds to the bucket; one paid out never enters it', () {
    final b = coopBalances([
      e(PlanEntryKind.dividend, 3000, PlanBucket.shareCapital),
      e(PlanEntryKind.dividend, 1000, PlanBucket.savings),
      e(PlanEntryKind.dividend, 2000, PlanBucket.paidOut),
    ]);
    expect((b.shareCapital, b.savings), (3000, 1000));
    expect((b.dividendsKept, b.dividendsPaidOut, b.dividendsTotal), (4000, 2000, 6000));
  });

  test('a bucket never shows below zero', () {
    final b = coopBalances([e(PlanEntryKind.withdrawal, 500, PlanBucket.savings)]);
    expect(b.savings, 0);
  });

  test('other kinds of step are ignored', () {
    expect(coopBalances([e(PlanEntryKind.instalment, 999, 0), e(PlanEntryKind.payout, 999, 0)]).total, 0);
  });
}
