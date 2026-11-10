import 'dart:math';

import 'package:drift/drift.dart';

import '../utils/period.dart';
import 'database.dart';
import 'defaults.dart';
import 'tables.dart';

/// One row to be saved, kept in memory until everything has been worked out.
class _Row {
  _Row(this.date, this.type, this.amount, this.account, {this.to, this.cat, this.fee = 0, this.note, this.desc, this.starred = false, this.tags = const [], this.rule});
  final DateTime date;
  final TxType type;
  final int amount, account;
  final int? to, cat;
  final int fee;
  final String? note, desc;
  final bool starred;
  final List<String> tags;

  /// "rent" or "phone": ties the row to a repeat rule.
  final String? rule;
}

/// Made-up sample data for trying every screen. Never real figures.
///
/// About three months of everyday life: from 1 September (of the latest September not after
/// today) up to [today]. The same [seed] always gives the same data, and nothing is dated in the
/// future. Existing accounts, categories, transactions, tags, repeats and budgets are replaced.
Future<void> seedSampleData(AppDatabase db, {DateTime? today, int seed = 2026}) async {
  final end = dateOnly(today ?? DateTime.now());
  final start = DateTime(end.month >= 9 ? end.year : end.year - 1, 9, 1);
  final rnd = Random(seed);
  int pesos(int min, int max) => (min + rnd.nextInt(max - min + 1)) ~/ 5 * 5 * 100; // rounded to 5 pesos, in centavos
  bool chance(double p) => rnd.nextDouble() < p;

  await db.transaction(() async {
    await db.delete(db.transactions).go(); // tags and photo rows go with them
    await db.delete(db.recurringRules).go();
    await db.delete(db.budgets).go();
    await db.delete(db.tags).go();
    await db.delete(db.accounts).go();
    await db.delete(db.categories).go();
    await db.delete(db.accountGroups).go();
    await insertDefaultGroups(db);
    await insertDefaultCategories(db);

    final groups = await db.select(db.accountGroups).get();
    int group(String n) => groups.firstWhere((x) => x.name == n).id;
    Future<int> account(String group_, String name, int openingPesos, {int? stmt, int? due, int? limitPesos}) =>
        db.into(db.accounts).insert(AccountsCompanion.insert(
            groupId: group(group_), name: name, openingBalance: Value(openingPesos * 100),
            statementDay: Value(stmt), paymentDueDay: Value(due), creditLimit: Value(limitPesos == null ? null : limitPesos * 100)));
    final wallet = await account('Cash', 'Wallet', 5000);
    final bank = await account('Accounts', 'Sample Bank', 40000);
    final ewallet = await account('Accounts', 'E-Wallet', 6000);
    final savings = await account('Savings', 'Sample Savings', 100000);
    final card = await account('Card', 'Sample Card', 0, stmt: 20, due: 10, limitPesos: 60000);
    final loan = await account('Loan and Insurance', 'Personal loan', -30000); // owed: a second liability next to the card

    // Categories: the starting set, plus a few subcategories to show them off.
    var cats = await db.select(db.categories).get();
    Category find(String n, TxType t) => cats.firstWhere((c) => c.name == n && c.type == t);
    Future<int> sub(String name, String parent) async {
      final p = find(parent, TxType.expense);
      return db.into(db.categories).insert(CategoriesCompanion.insert(
          name: name, type: TxType.expense, parentId: Value(p.id), iconCode: Value(p.iconCode), colorValue: Value(p.colorValue)));
    }
    final groceries = await sub('Groceries', 'Food');
    final diningOut = await sub('Dining out', 'Food');
    final fuel = await sub('Fuel', 'Transport');
    final streaming = await sub('Streaming', 'Entertainment');
    cats = await db.select(db.categories).get();
    int income(String n) => find(n, TxType.income).id;
    int expense(String n) => find(n, TxType.expense).id;
    final food = expense('Food'), transport = expense('Transport'), shopping = expense('Shopping'), bills = expense('Bills');
    final health = expense('Health'), fun = expense('Entertainment'), home = expense('Home');

    final rows = <_Row>[];
    final cardCharges = <(DateTime, int)>[]; // what went on the card, to work out each month's statement
    var cardPaid = 0;
    void spend(DateTime d, int amount, int acct, int cat, String note, {String? desc, bool starred = false, List<String> tags = const [], String? rule}) {
      rows.add(_Row(d, TxType.expense, amount, acct, cat: cat, note: note, desc: desc, starred: starred, tags: tags, rule: rule));
      if (acct == card) cardCharges.add((d, amount));
    }

    for (var d = start; !d.isAfter(end); d = DateTime(d.year, d.month, d.day + 1)) {
      final weekday = d.weekday; // 1 = Monday ... 7 = Sunday
      final firstSept = d.month == start.month && d.year == start.year;

      // Fixed monthly items
      if (d.day == 1) spend(d, 1200000, bank, home, 'Rent', rule: 'rent');
      if (d.day == 5) rows.add(_Row(d, TxType.income, 6000000, bank, cat: income('Salary'), note: 'Monthly pay', tags: const ['Work']));
      if (d.day == 6) rows.add(_Row(d, TxType.transfer, 500000, bank, to: savings, note: 'Savings'));
      if (d.day == 15) rows.add(_Row(d, TxType.transfer, 250000, bank, to: loan, note: 'Loan repayment'));
      if (d.day == 8) spend(d, 129900, bank, bills, 'Internet', desc: firstSept ? 'Fibre plan, 300 Mbps' : null);
      if (d.day == 10) {
        // Pay the last statement (charges up to the 20th of last month), not what has been spent since,
        // so the card always carries a live balance and "due" and "used" have something to show.
        final cutoff = DateTime(d.year, d.month - 1, 20);
        final billed = cardCharges.where((c) => !c.$1.isAfter(cutoff)).fold<int>(0, (a, c) => a + c.$2);
        final pay = (billed - cardPaid) ~/ 100 * 100;
        if (pay > 0) {
          rows.add(_Row(d, TxType.transfer, pay, bank, to: card, note: 'Card payment'));
          cardPaid += pay;
        }
      }
      if (d.day == 12) spend(d, 250000, card, shopping, 'Phone plan', desc: 'Phone on a 12-month plan', rule: 'phone');
      if (d.day == 15) spend(d, pesos(2400, 3200), bank, bills, 'Electricity');
      if (d.day == 17) spend(d, pesos(400, 520), bank, bills, 'Water');
      if (d.day == 20) spend(d, 54900, card, streaming, 'Netflix');
      if (d.day == 22) spend(d, 150000, card, fuel, 'Fuel');
      if (d.month == 10 && d.day == 15) rows.add(_Row(d, TxType.income, 500000, bank, cat: income('Bonus'), note: 'Performance bonus', desc: 'Mid-year performance bonus', starred: true, tags: const ['Work']));
      if (d.month == 10 && d.day == 28) rows.add(_Row(d, TxType.income, 125000, savings, cat: income('Investments'), note: 'Dividend'));

      // A weekend away in October
      if (d.month == 10 && d.day == 17) spend(d, 420000, card, transport, 'Flight', tags: const ['Trip']);
      if (d.month == 10 && d.day == 18) spend(d, 540000, card, fun, 'Hotel', desc: 'Weekend in Baguio with the family', starred: true, tags: const ['Trip', 'Family']);
      if (d.month == 10 && d.day == 19) spend(d, 185000, card, diningOut, 'Trip meals', tags: const ['Trip']);

      // Cash and e-wallet top-ups (transfers with a fee)
      if (d.day == 3 || d.day == 17) rows.add(_Row(d, TxType.transfer, 300000, bank, to: ewallet, fee: 1500, note: 'Top up'));
      if (d.day == 11 || d.day == 25) rows.add(_Row(d, TxType.transfer, 400000, bank, to: wallet, fee: 1800, note: 'ATM cash'));

      // Weekly and daily routine
      if (weekday == DateTime.saturday) {
        final onCard = (d.difference(start).inDays ~/ 7).isEven;
        spend(d, pesos(1800, 2600), onCard ? card : ewallet, groceries, 'Groceries', tags: chance(0.5) ? const ['Family'] : const []);
      }
      if (weekday <= DateTime.friday) {
        if (chance(0.85)) spend(d, pesos(80, 220), wallet, transport, 'Commute');
        if (chance(0.75)) spend(d, pesos(120, 280), wallet, diningOut, 'Lunch');
        if (chance(0.3)) spend(d, pesos(120, 180), ewallet, diningOut, 'Coffee');
      }
      if (weekday == DateTime.friday && chance(0.6)) spend(d, pesos(600, 1400), card, diningOut, 'Dinner out');
      if (weekday == DateTime.saturday && chance(0.5)) spend(d, pesos(500, 1200), card, diningOut, 'Dinner out');
      if (weekday == DateTime.sunday && chance(0.45)) spend(d, pesos(300, 900), ewallet, fun, chance(0.5) ? 'Movie' : 'Weekend outing');
      if (d.day == 9 && chance(0.7)) spend(d, pesos(300, 900), wallet, health, 'Pharmacy');
      if (chance(0.05)) spend(d, pesos(1200, 4200), card, shopping, 'Shopping', desc: chance(0.25) ? 'Clothes and a few things for the house' : null, starred: chance(0.1));
      if (chance(0.05)) rows.add(_Row(d, TxType.expense, pesos(30, 150), wallet)); // no note, no category
    }

    // Save everything in date order, with tags.
    final tagIds = <String, int>{};
    for (final name in const ['Work', 'Family', 'Trip']) {
      tagIds[name] = await db.into(db.tags).insert(TagsCompanion.insert(name: name));
    }
    final ruleRows = <String, List<int>>{'rent': [], 'phone': []};
    rows.sort((a, b) => a.date.compareTo(b.date));
    for (final r in rows) {
      final id = await db.into(db.transactions).insert(TransactionsCompanion.insert(
            type: r.type, date: r.date, amount: r.amount, accountId: r.account, toAccountId: Value(r.to), categoryId: Value(r.cat),
            feeMinor: Value(r.fee), note: Value(r.note), description: Value(r.desc), bookmarked: Value(r.starred)));
      for (final t in r.tags) {
        await db.into(db.transactionTags).insert(TransactionTagsCompanion.insert(transactionId: id, tagId: tagIds[t]!));
      }
      if (r.rule != null) ruleRows[r.rule!]!.add(id);
    }

    // Repeats: rent every month, and a 12-month phone plan, each due again after today.
    Future<void> rule(String key, {required int amount, required int acct, required int cat, required String note, required int day, int? total}) async {
      final made = ruleRows[key]!;
      if (made.isEmpty) return;
      final nextThisMonth = DateTime(end.year, end.month, day);
      final next = nextThisMonth.isAfter(end) ? nextThisMonth : DateTime(end.year, end.month + 1, day);
      final id = await db.into(db.recurringRules).insert(RecurringRulesCompanion.insert(
            type: TxType.expense, amount: amount, accountId: acct, categoryId: Value(cat), note: Value(note),
            frequency: 'monthly', installmentsTotal: Value(total), nextDate: next, anchorDay: Value(day), occurrences: Value(made.length)));
      for (final txId in made) {
        await (db.update(db.transactions)..where((t) => t.id.equals(txId))).write(TransactionsCompanion(recurringRuleId: Value(id)));
      }
    }
    await rule('rent', amount: 1200000, acct: bank, cat: home, note: 'Rent', day: 1);
    await rule('phone', amount: 250000, acct: card, cat: shopping, note: 'Phone plan', day: 12, total: 12);

    // Budgets so the Summary and Budget views have something to compare against.
    Future<void> budget(int amountPesos, [int? cat]) =>
        db.into(db.budgets).insert(BudgetsCompanion.insert(amount: amountPesos * 100, categoryId: Value(cat)));
    await budget(30000);
    await budget(9000, food);
    await budget(4500, transport);
    await budget(3500, fun);
    await budget(6000, bills);
    await budget(3000, shopping);
  });
}
