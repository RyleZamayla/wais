import '../db/tables.dart';
import 'period.dart';

/// One planned payment of a loan.
class LoanStep {
  const LoanStep({required this.seq, required this.dueDate, required this.principal, required this.interest});
  final int seq;
  final DateTime dueDate;
  final int principal, interest;
  int get total => principal + interest;
}

/// A worked-out loan: its steps and totals.
class LoanSchedule {
  const LoanSchedule(this.steps);
  final List<LoanStep> steps;
  int get totalInterest => steps.fold(0, (s, e) => s + e.interest);
  int get totalPrincipal => steps.fold(0, (s, e) => s + e.principal);
  int get totalPayable => totalPrincipal + totalInterest;

  /// The usual (first) payment; the last one may differ by a few cents of rounding.
  int get regularPayment => steps.isEmpty ? 0 : steps.first.total;
}

/// The date of instalment [index] (0 = [first]). Monthly steps keep the first date's day of the
/// month, clamped to the month's length (the 31st becomes the 28th in February, then 31st again).
DateTime loanDueDate(DateTime first, PlanFrequency f, int index) {
  final d = dateOnly(first);
  switch (f) {
    case PlanFrequency.weekly:
      return DateTime(d.year, d.month, d.day + 7 * index);
    case PlanFrequency.biweekly:
      return DateTime(d.year, d.month, d.day + 14 * index);
    case PlanFrequency.monthly:
      final month = d.month + index;
      final last = DateTime(d.year, month + 1, 0).day;
      return DateTime(d.year, month, d.day > last ? last : d.day);
  }
}

int periodsPerYear(PlanFrequency f) => switch (f) {
      PlanFrequency.weekly => 52,
      PlanFrequency.biweekly => 26,
      PlanFrequency.monthly => 12,
    };

/// Builds the schedule of a loan, all amounts in minor units.
///
/// - [InterestType.none]: the principal split evenly.
/// - [InterestType.flat]: [annualRate] percent of the original principal for every year of the
///   term, spread evenly (the way many lending apps and coops quote it).
/// - [InterestType.reducing]: [annualRate] percent a year charged on what is still owed, with
///   equal payments (a standard amortised loan).
///
/// Rounding leftovers go on the last step, so the principal always adds up exactly.
LoanSchedule buildLoanSchedule({
  required int principal,
  required int terms,
  required PlanFrequency frequency,
  required DateTime first,
  InterestType interestType = InterestType.none,
  double annualRate = 0,
}) {
  if (principal <= 0 || terms <= 0) return const LoanSchedule([]);
  final ppy = periodsPerYear(frequency);
  final steps = <LoanStep>[];

  if (interestType == InterestType.reducing && annualRate > 0) {
    final r = annualRate / 100 / ppy;
    final payment = principal * r / (1 - _pow(1 + r, -terms));
    var balance = principal;
    for (var i = 0; i < terms; i++) {
      final isLast = i == terms - 1;
      final interest = (balance * r).round();
      var princ = isLast ? balance : (payment.round() - interest);
      if (princ < 0) princ = 0;
      if (princ > balance) princ = balance;
      steps.add(LoanStep(seq: i + 1, dueDate: loanDueDate(first, frequency, i), principal: princ, interest: interest));
      balance -= princ;
    }
    return LoanSchedule(steps);
  }

  final totalInterest = interestType == InterestType.flat && annualRate > 0
      ? (principal * (annualRate / 100) * (terms / ppy)).round()
      : 0;
  var princLeft = principal, intLeft = totalInterest;
  for (var i = 0; i < terms; i++) {
    final isLast = i == terms - 1;
    final princ = isLast ? princLeft : principal ~/ terms;
    final interest = isLast ? intLeft : totalInterest ~/ terms;
    steps.add(LoanStep(seq: i + 1, dueDate: loanDueDate(first, frequency, i), principal: princ, interest: interest));
    princLeft -= princ;
    intLeft -= interest;
  }
  return LoanSchedule(steps);
}

double _pow(double base, int exp) {
  var result = 1.0;
  final n = exp.abs();
  for (var i = 0; i < n; i++) {
    result *= base;
  }
  return exp < 0 ? 1 / result : result;
}

/// Spreads a [rebate] over steps with these [interests], in proportion to each one's interest.
/// Never more than the total interest, never negative; rounding leftovers go on the last step that
/// has interest, so the shares add up exactly.
List<int> allocateRebate(List<int> interests, int rebate) {
  final total = interests.fold<int>(0, (s, i) => s + i);
  final target = rebate.clamp(0, total);
  final out = List<int>.filled(interests.length, 0);
  if (target == 0) return out;
  var given = 0;
  var last = -1;
  for (var i = 0; i < interests.length; i++) {
    if (interests[i] <= 0) continue;
    out[i] = target * interests[i] ~/ total;
    given += out[i];
    last = i;
  }
  out[last] += target - given;
  return out;
}
