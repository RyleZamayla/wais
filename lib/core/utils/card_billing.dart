import '../db/repositories.dart';
import 'balance.dart';
import 'period.dart';

/// Billing-cycle view of a credit card.
class CardBilling {
  const CardBilling({
    required this.outstanding, required this.payable,
    this.dueDate, this.daysToDue, this.utilization, this.lastStatement,
  });

  /// Everything currently owed (never negative).
  final int outstanding;

  /// What is still unpaid from the last statement.
  final int payable;
  final DateTime? dueDate, lastStatement;

  /// Days until [dueDate] (negative = overdue). Null when nothing is payable or no due day is set.
  final int? daysToDue;

  /// outstanding / credit limit, when a limit is set.
  final double? utilization;
}

/// [txs] may include transactions for other accounts; they are ignored.
CardBilling computeCardBilling({
  required AccountInfo account,
  required List<TxRecord> txs,
  required DateTime today,
}) {
  final id = account.id;
  final outstanding = account.balance < 0 ? -account.balance : 0;
  final mine = txs.where((t) => t.accountId == id || t.toAccountId == id).toList();
  final limit = account.creditLimit;
  final utilization = (limit != null && limit > 0) ? outstanding / limit : null;

  int payable = outstanding;
  DateTime? lastStatement;
  final stmtDay = account.statementDay;
  if (stmtDay != null) {
    lastStatement = previousDayOfMonth(today, stmtDay);
    final cutoff = lastStatement.add(const Duration(days: 1)); // statement day itself is included
    var atStatement = account.openingBalance;
    var paymentsSince = 0;
    for (final t in mine) {
      final e = txEffect(t, id);
      if (t.date.isBefore(cutoff)) {
        atStatement += e;
      } else if (e > 0) {
        paymentsSince += e;
      }
    }
    final owedAtStatement = atStatement < 0 ? -atStatement : 0;
    payable = owedAtStatement - paymentsSince;
    if (payable < 0) payable = 0;
    if (payable > outstanding) payable = outstanding;
  }

  DateTime? due;
  int? days;
  final dueDay = account.paymentDueDay;
  if (dueDay != null && payable > 0) {
    // The first due day after the statement closed.
    due = lastStatement != null
        ? nextDayOfMonth(lastStatement.add(const Duration(days: 1)), dueDay)
        : nextDayOfMonth(today, dueDay);
    days = daysBetween(today, due);
  }

  return CardBilling(
    outstanding: outstanding, payable: payable, dueDate: due,
    daysToDue: days, utilization: utilization, lastStatement: lastStatement,
  );
}
