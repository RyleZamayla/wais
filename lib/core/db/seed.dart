import 'dart:math';

import 'package:drift/drift.dart';

import '../utils/money.dart';
import '../utils/period.dart';
import '../utils/plan_accounts.dart';
import '../utils/recurrence.dart';
import 'database.dart';
import 'defaults.dart';
import 'drift_repositories.dart';
import 'repositories.dart';
import 'tables.dart';

/// One row to be saved, kept in memory until everything has been worked out.
class _Row {
  _Row(this.date, this.type, this.amount, this.account, {
    this.to, this.cat, this.fee = 0, this.note, this.starred = false, this.tags = const [], this.rule,
    this.event, this.item, this.fxCurrency, this.fxMinor, this.fxRate,
  });
  final DateTime date;
  final TxType type;
  final int amount, account;
  final int? to, cat;
  final int fee;
  final String? note;
  final bool starred;
  final List<String> tags;

  /// "rent", "phone", "netflix" or "gym": ties the row to a repeat rule.
  final String? rule;

  /// The planned event (and budget item) the row counts towards.
  final int? event, item;

  /// Set when it was paid in another currency: what was paid, and the rate that gave [amount].
  final String? fxCurrency;
  final int? fxMinor;
  final double? fxRate;

  /// The order it was made in, so rows on the same day keep their order.
  int seq = 0;
}

/// Made-up sample data for trying every screen. Never real figures.
///
/// A full year of everyday life for someone who tracks everything: from 1 January of [today]'s year
/// up to [today], with several entries on most days (commute, meals, coffee, market runs, bills,
/// pay days, transfers). It also fills in the bigger features: subcategories, tags, planned events
/// with budget items, payments in other currencies, repeats and instalments, and monthly budgets.
///
/// The same [seed] always gives the same data, and nothing is dated in the future. Existing
/// accounts, categories, transactions, tags, repeats, events and budgets are replaced.
Future<void> seedSampleData(AppDatabase db, {DateTime? today, int seed = 2026}) async {
  final end = dateOnly(today ?? DateTime.now());
  final start = DateTime(end.year, 1, 1);
  final year = end.year;
  final rnd = Random(seed);
  int pesos(int min, int max) => (min + rnd.nextInt(max - min + 1)) ~/ 5 * 5 * 100; // rounded to 5 pesos, in centavos
  bool chance(double p) => rnd.nextDouble() < p;

  await db.transaction(() async {
    await db.delete(db.transactions).go(); // tags and photo rows go with them
    await db.delete(db.recurringRules).go();
    await db.delete(db.budgets).go();
    await db.delete(db.goalContributions).go();
    await db.delete(db.goals).go();
    await db.delete(db.planEntries).go();
    await db.delete(db.planMembers).go();
    await db.delete(db.plans).go();
    await db.delete(db.eventItems).go();
    await db.delete(db.events).go();
    await db.delete(db.tags).go();
    await db.delete(db.accounts).go();
    await db.delete(db.categories).go();
    await db.delete(db.accountGroups).go();
    await insertDefaultGroups(db);
    await insertDefaultCategories(db);

    // The retired loan group is not a default any more. The sample keeps one old-style loan in it, so
    // the "Plan in need to setup" marking can be seen.
    await db.into(db.accountGroups).insert(AccountGroupsCompanion.insert(
        name: kLegacyLoanGroupName, kind: AccountKind.asset, sortOrder: Value(kDefaultGroups.length)));
    final groups = await db.select(db.accountGroups).get();
    int group(String n) => groups.firstWhere((x) => x.name == n).id;
    Future<int> account(String group_, String name, int openingPesos, {int? stmt, int? due, int? limitPesos}) =>
        db.into(db.accounts).insert(AccountsCompanion.insert(
            groupId: group(group_), name: name, openingBalance: Value(openingPesos * 100),
            statementDay: Value(stmt), paymentDueDay: Value(due), creditLimit: Value(limitPesos == null ? null : limitPesos * 100)));
    // The year starts with some money in the bank, and a card bill carried over from December.
    final wallet = await account('Cash', 'Wallet', 3000);
    final bank = await account('Accounts', 'Sample Bank', 80000);
    final ewallet = await account('Accounts', 'E-Wallet', 2000);
    final savings = await account('Savings', 'Sample Savings', 150000);
    final card = await account('Card', 'Sample Card', -15000, stmt: 20, due: 10, limitPesos: 120000);
    final loan = await account(kLegacyLoanGroupName, 'Personal loan', -60000); // owed: a second liability next to the card
    final bal = <int, int>{wallet: 300000, bank: 8000000, ewallet: 200000, savings: 15000000, card: -1500000, loan: -6000000};

    // Categories: the starting set, plus subcategories so Stats has a second level to show.
    var cats = await db.select(db.categories).get();
    Category find(String n, TxType t) => cats.firstWhere((c) => c.name == n && c.type == t);
    final sub = <String, int>{};
    Future<void> subs(String parent, List<String> names) async {
      final p = find(parent, TxType.expense);
      for (final name in names) {
        sub[name] = await db.into(db.categories).insert(CategoriesCompanion.insert(
            name: name, type: TxType.expense, parentId: Value(p.id), iconCode: Value(p.iconCode), colorValue: Value(p.colorValue)));
      }
    }
    await subs('Food', ['Groceries', 'Dining out', 'Snacks & coffee']);
    await subs('Transport', ['Fuel', 'Commute', 'Ride-hailing']);
    await subs('Bills', ['Utilities', 'Internet & phone', 'Insurance']);
    await subs('Entertainment', ['Streaming', 'Outings']);
    await subs('Health', ['Pharmacy', 'Medical']);
    await subs('Shopping', ['Gifts', 'Personal care']);
    await subs('Home', ['Rent', 'Household']);
    cats = await db.select(db.categories).get();
    int income(String n) => find(n, TxType.income).id;
    int expense(String n) => find(n, TxType.expense).id;
    final food = expense('Food'), transport = expense('Transport'), shopping = expense('Shopping'), bills = expense('Bills');
    final health = expense('Health'), fun = expense('Entertainment'), home = expense('Home'), other = expense('Other');

    // Planned events, each with budget items. Spending on them leaves the monthly figures.
    final itemIds = <String, int>{};
    Future<int> event(String name, DateTime s, DateTime e, int icon, int color, List<(String, int, int?)> items) async {
      final id = await db.into(db.events).insert(EventsCompanion.insert(
          name: name, startDate: s, endDate: e, iconIndex: Value(icon), colorValue: Value(color), excludeFromMonthly: const Value(true)));
      for (var i = 0; i < items.length; i++) {
        itemIds['$name/${items[i].$1}'] = await db.into(db.eventItems).insert(EventItemsCompanion.insert(
            eventId: id, name: items[i].$1, amount: items[i].$2 * 100, sortOrder: Value(i), categoryId: Value(items[i].$3)));
      }
      return id;
    }
    final sg = await event('Singapore trip', DateTime(year, 3, 20), DateTime(year, 3, 24), 3, 0xFF2EC4B6, [
      ('Flights', 28000, transport), ('Hotel', 22000, null), ('Food', 12000, food), ('Activities', 8000, fun),
      ('Shopping', 6000, shopping), ('Local transport', 3000, null), ('Travel insurance', 1500, null),
    ]);
    final mum = await event("Mum's 60th birthday", DateTime(year, 6, 13), DateTime(year, 6, 13), 1, 0xFFF783AC, [
      ('Catering', 30000, food), ('Gift', 8000, shopping), ('Cake', 4500, null), ('Photographer', 5000, null), ('Decor', 3000, null),
    ]);
    final baguio = await event('Baguio weekend', DateTime(year, 10, 17), DateTime(year, 10, 19), 5, 0xFF4FC3F7, [
      ('Transport', 6000, transport), ('Hotel', 6000, null), ('Food', 4000, food), ('Activities', 2000, fun), ('Pasalubong', 1500, null),
    ]);
    final xmas = await event('Christmas', DateTime(year, 12, 24), DateTime(year, 12, 25), 4, 0xFFF0647E, [
      ('Gifts', 10000, shopping), ('Noche Buena', 8000, food), ('Decorations', 2500, null), ('Party contribution', 1500, null),
    ]);
    int item(String ev, String name) => itemIds['$ev/$name']!;

    // Days away from the usual routine: no commute or office lunches.
    final away = <DateTime>{
      for (var day = 20; day <= 24; day++) DateTime(year, 3, day),
      for (var day = 17; day <= 19; day++) DateTime(year, 10, day),
    };

    final rows = <_Row>[];
    final cardCharges = <(DateTime, int)>[]; // what went on the card, to work out each month's statement
    cardCharges.add((DateTime(year - 1, 12, 20), 1500000)); // the December bill brought into January
    var cardPaid = 0;
    var reimbursable = 0; // work lunches waiting to be paid back

    void add(_Row r) {
      r.seq = rows.length;
      rows.add(r);
      switch (r.type) {
        case TxType.expense:
          bal[r.account] = bal[r.account]! - r.amount;
        case TxType.income:
          bal[r.account] = bal[r.account]! + r.amount;
        case TxType.transfer:
          bal[r.account] = bal[r.account]! - r.amount - r.fee;
          bal[r.to!] = bal[r.to!]! + r.amount;
      }
    }

    // Cash and e-wallet fill up from the bank when they run low, so they are never overdrawn.
    void refill(DateTime d, int acct, int need) {
      if (acct == wallet && bal[wallet]! < need) add(_Row(d, TxType.transfer, 500000, bank, to: wallet, fee: 1800, note: 'ATM cash'));
      if (acct == ewallet && bal[ewallet]! < need) add(_Row(d, TxType.transfer, 300000, bank, to: ewallet, fee: 1500, note: 'Top up'));
    }

    void spend(DateTime d, int amount, int acct, int cat, String note, {
      bool starred = false, List<String> tags = const [], String? rule, int? ev, int? evItem,
      String? fxCurrency, int? fxMinor, double? fxRate,
    }) {
      refill(d, acct, amount);
      add(_Row(d, TxType.expense, amount, acct, cat: cat, note: note, starred: starred, tags: tags, rule: rule,
          event: ev, item: evItem, fxCurrency: fxCurrency, fxMinor: fxMinor, fxRate: fxRate));
      if (acct == card) cardCharges.add((d, amount));
    }

    // Exchange rates drift gently through the year, as main-currency pesos per one foreign unit.
    double rate(AppCurrency c, DateTime d) {
      final base = switch (c) { AppCurrency.usd => 57.2, AppCurrency.sgd => 43.0, AppCurrency.aud => 37.5, _ => 1.0 };
      final dayOfYear = d.difference(DateTime(d.year, 1, 1)).inDays;
      return double.parse((base * (1 + 0.03 * sin(dayOfYear / 37) + (rnd.nextDouble() - 0.5) * 0.004)).toStringAsFixed(4));
    }

    /// Paid in another currency: the main-currency amount comes from the rate on the day.
    void spendFx(DateTime d, AppCurrency cur, int minor, int acct, int cat, String note, {
      bool starred = false, List<String> tags = const [], int? ev, int? evItem,
    }) {
      final r = rate(cur, d);
      spend(d, (minor * r).round(), acct, cat, note,
          starred: starred, tags: tags, ev: ev, evItem: evItem, fxCurrency: cur.code, fxMinor: minor, fxRate: r);
    }

    void earn(DateTime d, int amount, int acct, String cat, String note, {bool starred = false, List<String> tags = const []}) =>
        add(_Row(d, TxType.income, amount, acct, cat: income(cat), note: note, starred: starred, tags: tags));

    // One-off happenings, filed under the day they fall on.
    final on = <DateTime, List<void Function(DateTime)>>{};
    void at(int month, int day, void Function(DateTime) f) => (on[DateTime(year, month, day)] ??= []).add(f);

    // Singapore, March: flights booked in January, then the trip itself in SGD (rates and amounts vary by day).
    at(1, 19, (d) => spend(d, 2480000, card, transport, 'Flights to Singapore', tags: const ['Trip'], ev: sg, evItem: item('Singapore trip', 'Flights')));
    at(3, 12, (d) => add(_Row(d, TxType.transfer, 3500000, savings, to: bank, note: 'Trip fund')));
    at(3, 18, (d) => spend(d, 85000, card, bills, 'Travel insurance', tags: const ['Trip'], ev: sg, evItem: item('Singapore trip', 'Travel insurance')));
    void sgp(int day, int minor, int cat, String note, String itemName, {bool starred = false}) =>
        at(3, day, (d) => spendFx(d, AppCurrency.sgd, minor, card, cat, note, starred: starred, tags: const ['Trip'], ev: sg, evItem: item('Singapore trip', itemName)));
    sgp(20, 14200, sub['Snacks & coffee']!, 'Airport snack', 'Food');
    sgp(20, 52000, fun, 'Hotel', 'Hotel', starred: true);
    sgp(20, 2000, transport, 'Transit card top-up', 'Local transport');
    sgp(20, 3200, sub['Dining out']!, 'Dinner at the hawker centre', 'Food');
    sgp(21, 1180, sub['Dining out']!, 'Hawker lunch', 'Food');
    sgp(21, 5600, sub['Outings']!, 'Gardens by the Bay', 'Activities');
    sgp(21, 4800, sub['Dining out']!, 'Dinner', 'Food');
    sgp(22, 7400, sub['Outings']!, 'Sentosa day pass', 'Activities');
    sgp(22, 1840, sub['Ride-hailing']!, 'Taxi', 'Local transport');
    sgp(22, 9600, sub['Dining out']!, 'Chilli crab dinner', 'Food', starred: true);
    sgp(23, 3400, sub['Dining out']!, 'Brunch', 'Food');
    sgp(23, 12800, sub['Gifts']!, 'Souvenirs', 'Shopping');
    sgp(23, 840, sub['Commute']!, 'MRT', 'Local transport');
    sgp(24, 1260, sub['Snacks & coffee']!, 'Breakfast', 'Food');
    sgp(24, 8500, shopping, 'Duty free', 'Shopping');

    // Mum's 60th, June: bought over a few weeks; the caterer ends up over budget.
    at(5, 24, (d) => spend(d, 650000, card, sub['Gifts']!, 'Gift for Mama', starred: true, tags: const ['Family', 'Birthday'], ev: mum, evItem: item("Mum's 60th birthday", 'Gift')));
    at(5, 30, (d) => spend(d, 1500000, bank, food, 'Catering deposit', tags: const ['Family', 'Birthday'], ev: mum, evItem: item("Mum's 60th birthday", 'Catering')));
    at(6, 6, (d) => spend(d, 420000, card, food, 'Cake order', tags: const ['Family', 'Birthday'], ev: mum, evItem: item("Mum's 60th birthday", 'Cake')));
    at(6, 12, (d) => spend(d, 280000, ewallet, home, 'Decorations', tags: const ['Family', 'Birthday'], ev: mum, evItem: item("Mum's 60th birthday", 'Decor')));
    at(6, 13, (d) {
      spend(d, 1680000, bank, food, 'Catering balance', tags: const ['Family', 'Birthday'], ev: mum, evItem: item("Mum's 60th birthday", 'Catering'));
      spend(d, 500000, bank, other, 'Photographer', tags: const ['Family', 'Birthday'], ev: mum, evItem: item("Mum's 60th birthday", 'Photographer'));
    });

    // Baguio, October: the same weekend as the event.
    at(10, 17, (d) {
      spend(d, 240000, card, transport, 'Bus tickets', tags: const ['Trip', 'Family'], ev: baguio, evItem: item('Baguio weekend', 'Transport'));
      spend(d, 185000, card, sub['Dining out']!, 'Dinner in Baguio', tags: const ['Trip'], ev: baguio, evItem: item('Baguio weekend', 'Food'));
    });
    at(10, 18, (d) {
      spend(d, 540000, card, sub['Outings']!, 'Hotel', starred: true, tags: const ['Trip', 'Family'], ev: baguio, evItem: item('Baguio weekend', 'Hotel'));
      spend(d, 95000, ewallet, sub['Outings']!, 'Strawberry farm', tags: const ['Trip', 'Family'], ev: baguio, evItem: item('Baguio weekend', 'Activities'));
    });
    at(10, 19, (d) => spend(d, 135000, wallet, shopping, 'Pasalubong', tags: const ['Trip'], ev: baguio, evItem: item('Baguio weekend', 'Pasalubong')));

    // Christmas is still ahead; a few things have been bought early.
    at(10, 28, (d) => spend(d, 120000, ewallet, sub['Gifts']!, 'Early gift', ev: xmas, evItem: item('Christmas', 'Gifts')));
    at(11, 7, (d) => spend(d, 195000, ewallet, sub['Household']!, 'Christmas lights', ev: xmas, evItem: item('Christmas', 'Decorations')));
    at(11, 11, (d) => spend(d, 230000, card, sub['Gifts']!, 'Gift for the nieces', tags: const ['Family'], ev: xmas, evItem: item('Christmas', 'Gifts')));

    // Other things that happened this year.
    at(2, 14, (d) => spend(d, 320000, card, sub['Dining out']!, 'Valentine dinner', starred: true, tags: const ['Date night']));
    at(2, 20, (d) => spendFx(d, AppCurrency.usd, 4900, card, other, 'Online course', tags: const ['Work']));
    at(4, 8, (d) => spend(d, 450000, bank, sub['Medical']!, 'Annual check-up'));
    at(4, 20, (d) => earn(d, 850000, bank, 'Other', 'Tax refund', starred: true));
    at(6, 15, (d) => earn(d, 2000000, bank, 'Bonus', 'Mid-year bonus', starred: true, tags: const ['Work']));
    at(7, 18, (d) => spend(d, 650000, card, sub['Medical']!, 'Dentist', starred: true));
    at(8, 8, (d) => spend(d, 380000, card, shopping, 'Laptop battery', tags: const ['Work']));
    at(8, 12, (d) => spendFx(d, AppCurrency.aud, 8550, card, shopping, 'Online order from Sydney'));
    at(8, 20, (d) => earn(d, 195000, ewallet, 'Other', 'Refund for a returned item'));
    at(9, 9, (d) {
      spend(d, 420000, card, sub['Dining out']!, 'Birthday dinner', tags: const ['Family', 'Birthday']);
      earn(d, 200000, ewallet, 'Other', 'Birthday gift from Tita', tags: const ['Family', 'Birthday']);
    });
    at(10, 15, (d) => earn(d, 1200000, bank, 'Bonus', 'Performance bonus', starred: true, tags: const ['Work']));

    final gym = WeekdayPattern(nth: 1, weekday: DateTime.monday); // first Monday of the month

    for (var d = start; !d.isAfter(end); d = DateTime(d.year, d.month, d.day + 1)) {
      final wd = d.weekday; // 1 = Monday ... 7 = Sunday
      final lastDay = DateTime(d.year, d.month + 1, 0).day;
      final travelling = away.contains(d);
      final half = d.month >= 7 ? 4300000 : 3900000; // a raise from July

      // Money coming in first, then the fixed monthly items.
      if (d.day == 5) earn(d, half, bank, 'Salary', 'Pay (1st half)', tags: const ['Work']);
      if (d.day == 20) earn(d, half, bank, 'Salary', 'Pay (2nd half)', tags: const ['Work']);
      if (d.day == lastDay) add(_Row(d, TxType.income, pesos(150, 260), savings, cat: income('Investments'), note: 'Savings interest'));
      if (d.day == 28 && const [3, 6, 9].contains(d.month)) earn(d, pesos(1250, 1800), savings, 'Investments', 'Dividend');
      if (d.day == 24 && chance(0.65)) earn(d, pesos(3000, 9000), bank, 'Other', 'Freelance project', tags: const ['Work']);
      if (d.day == 28 && reimbursable > 0) {
        earn(d, reimbursable, bank, 'Other', 'Expense reimbursement', tags: const ['Work', 'Reimbursable']);
        reimbursable = 0;
      }

      on[d]?.forEach((f) => f(d));

      if (d.day == 1) spend(d, 1200000, bank, sub['Rent']!, 'Rent', rule: 'rent');
      if (d.day == 2) spend(d, pesos(100, 300), ewallet, sub['Internet & phone']!, 'Mobile load');
      if (d.day == 3) spend(d, 14900, ewallet, sub['Streaming']!, 'Spotify');
      if (d.day == 8) spend(d, 129900, bank, sub['Internet & phone']!, 'Internet');
      if (d.day == 8) spend(d, pesos(1100, 1500), card, sub['Fuel']!, 'Fuel');
      if (d.day == 9 && chance(0.7)) spend(d, pesos(300, 900), wallet, sub['Pharmacy']!, 'Pharmacy');
      if (d.day == 10) {
        // Pay the last statement (charges up to the 20th of last month), not what has been spent since,
        // so the card always carries a live balance and "due" and "used" have something to show.
        final cutoff = DateTime(d.year, d.month - 1, 20);
        final billed = cardCharges.where((c) => !c.$1.isAfter(cutoff)).fold<int>(0, (a, c) => a + c.$2);
        final pay = billed - cardPaid; // exactly the statement, centavos included, so nothing is left overdue
        if (pay > 0) {
          add(_Row(d, TxType.transfer, pay, bank, to: card, note: 'Card payment'));
          cardPaid += pay;
        }
        if (const [1, 4, 7, 10].contains(d.month)) spend(d, 320000, bank, sub['Insurance']!, 'Insurance premium');
      }
      if (d.day == 12 && d.month >= 3) spend(d, 250000, card, sub['Internet & phone']!, 'Phone plan', rule: 'phone');
      if (d.day == 14) spend(d, pesos(350, 500), wallet, sub['Personal care']!, 'Haircut');
      if (d.day == 15) add(_Row(d, TxType.transfer, 400000, bank, to: loan, note: 'Loan repayment'));
      if (d.day == 15) {
        final summer = d.month == 4 || d.month == 5;
        spend(d, summer ? pesos(3200, 4200) : pesos(2400, 3000), bank, sub['Utilities']!, 'Electricity');
      }
      if (d.day == 16) add(_Row(d, TxType.transfer, 500000, bank, to: savings, note: 'Savings'));
      if (d.day == 17) spend(d, pesos(400, 520), bank, sub['Utilities']!, 'Water');
      if (d.day == 20) spend(d, 54900, card, sub['Streaming']!, 'Netflix', rule: 'netflix');
      if (d.day == 22) spend(d, pesos(1100, 1500), card, sub['Fuel']!, 'Fuel');
      if (d.day == 22 && d.month.isOdd) spend(d, 120000, wallet, sub['Household']!, 'Cooking gas');
      if (d.day == 25) spendFx(d, AppCurrency.usd, 299, card, sub['Internet & phone']!, 'Cloud storage');
      if (d.month >= 2 && d == nthWeekdayOfMonth(d.year, d.month, gym)) spend(d, 150000, bank, health, 'Gym membership', rule: 'gym');

      // Weekdays: commute, meals and the odd coffee.
      if (wd <= DateTime.friday && !travelling) {
        if (chance(0.35)) spend(d, pesos(60, 140), chance(0.5) ? wallet : ewallet, sub['Snacks & coffee']!, 'Breakfast');
        if (chance(0.92)) spend(d, pesos(60, 160), wallet, sub['Commute']!, 'Commute');
        if (chance(0.1)) spend(d, pesos(180, 450), ewallet, sub['Ride-hailing']!, 'Ride-hailing');
        if (chance(0.9)) spend(d, pesos(120, 280), wallet, sub['Dining out']!, 'Lunch');
        if (chance(0.35)) spend(d, pesos(120, 180), ewallet, sub['Snacks & coffee']!, 'Coffee');
        if (chance(0.3)) spend(d, pesos(40, 120), wallet, sub['Snacks & coffee']!, 'Snacks');
        if (chance(0.04)) {
          final lunch = pesos(600, 1500);
          spend(d, lunch, card, sub['Dining out']!, 'Client lunch', tags: const ['Work', 'Reimbursable']);
          reimbursable += lunch;
        }
        if (chance(0.88)) spend(d, pesos(60, 160), wallet, sub['Commute']!, 'Commute');
        if (wd == DateTime.wednesday && chance(0.5)) spend(d, pesos(300, 700), wallet, sub['Groceries']!, 'Market');
        if (wd == DateTime.friday && chance(0.6)) spend(d, pesos(600, 1400), card, sub['Dining out']!, 'Dinner out');
        if (wd == DateTime.friday && chance(0.25)) spend(d, pesos(300, 800), ewallet, sub['Dining out']!, 'Drinks with friends');
      }

      // Weekends.
      if (wd == DateTime.saturday) {
        final onCard = (d.difference(start).inDays ~/ 7).isEven;
        if (!travelling) {
          spend(d, pesos(2000, 3200), onCard ? card : ewallet, sub['Groceries']!, 'Groceries', tags: chance(0.5) ? const ['Family'] : const []);
          if (chance(0.5)) spend(d, pesos(500, 1200), card, sub['Dining out']!, 'Dinner out');
          if (chance(0.4)) spend(d, pesos(120, 180), ewallet, sub['Snacks & coffee']!, 'Coffee');
        }
      }
      if (wd == DateTime.sunday && !travelling) {
        if (chance(0.7)) spend(d, pesos(400, 900), wallet, sub['Groceries']!, 'Market');
        if (chance(0.5)) spend(d, pesos(150, 300), wallet, sub['Household']!, 'Laundry');
        if (chance(0.6)) spend(d, pesos(50, 100), wallet, other, 'Offering');
        if (chance(0.45)) spend(d, pesos(300, 900), ewallet, sub['Outings']!, chance(0.5) ? 'Movie' : 'Weekend outing');
        if (chance(0.4)) spend(d, pesos(300, 700), card, sub['Dining out']!, 'Family lunch', tags: const ['Family']);
      }

      // Now and then, any day.
      if (!travelling && chance(0.04)) {
        chance(0.25); // this draw once decided on a description; kept so every later amount stays the same
        spend(d, pesos(1200, 4200), card, shopping, 'Shopping', starred: chance(0.1));
      }
      if (chance(0.05)) {
        // No note and no category: the kind of entry that gets logged in a hurry.
        final amount = pesos(30, 150);
        refill(d, wallet, amount);
        add(_Row(d, TxType.expense, amount, wallet));
      }
    }

    // Save everything in date order, with tags.
    final tagIds = <String, int>{};
    for (final name in const ['Work', 'Family', 'Trip', 'Birthday', 'Reimbursable', 'Date night']) {
      tagIds[name] = await db.into(db.tags).insert(TagsCompanion.insert(name: name));
    }
    final ruleRows = <String, List<int>>{'rent': [], 'phone': [], 'netflix': [], 'gym': []};
    rows.sort((a, b) {
      final c = a.date.compareTo(b.date);
      return c != 0 ? c : a.seq.compareTo(b.seq);
    });
    for (final r in rows) {
      final id = await db.into(db.transactions).insert(TransactionsCompanion.insert(
            type: r.type, date: r.date, amount: r.amount, accountId: r.account, toAccountId: Value(r.to), categoryId: Value(r.cat),
            feeMinor: Value(r.fee), note: Value(r.note), bookmarked: Value(r.starred),
            eventId: Value(r.event), eventItemId: Value(r.item),
            foreignAmount: Value(r.fxMinor), foreignCurrency: Value(r.fxCurrency), fxRate: Value(r.fxRate)));
      for (final t in r.tags) {
        await db.into(db.transactionTags).insert(TransactionTagsCompanion.insert(transactionId: id, tagId: tagIds[t]!));
      }
      if (r.rule != null) ruleRows[r.rule!]!.add(id);
    }

    // Repeats: rent, the 12-month phone plan, Netflix and a gym on the first Monday, each due again after today.
    Future<void> rule(String key, {required int amount, required int acct, required int cat, required String note, int? day, WeekdayPattern? pattern, int? total}) async {
      final made = ruleRows[key]!;
      if (made.isEmpty) return;
      DateTime next;
      if (pattern != null) {
        next = firstWeekdayMatchOnOrAfter(end.add(const Duration(days: 1)), pattern);
      } else {
        final nextThisMonth = DateTime(end.year, end.month, day!);
        next = nextThisMonth.isAfter(end) ? nextThisMonth : DateTime(end.year, end.month + 1, day);
      }
      final id = await db.into(db.recurringRules).insert(RecurringRulesCompanion.insert(
            type: TxType.expense, amount: amount, accountId: acct, categoryId: Value(cat), note: Value(note),
            frequency: 'monthly', installmentsTotal: Value(total), nextDate: next, anchorDay: Value(day ?? next.day),
            weekdayNth: Value(pattern?.nth), weekdayDay: Value(pattern?.weekday), occurrences: Value(made.length)));
      for (final txId in made) {
        await (db.update(db.transactions)..where((t) => t.id.equals(txId))).write(TransactionsCompanion(recurringRuleId: Value(id)));
      }
    }
    await rule('rent', amount: 1200000, acct: bank, cat: sub['Rent']!, note: 'Rent', day: 1);
    await rule('phone', amount: 250000, acct: card, cat: sub['Internet & phone']!, note: 'Phone plan', day: 12, total: 12);
    await rule('netflix', amount: 54900, acct: card, cat: sub['Streaming']!, note: 'Netflix', day: 20);
    await rule('gym', amount: 150000, acct: bank, cat: health, note: 'Gym membership', pattern: gym);

    // Budgets so the Summary and Budget views have something to compare against.
    Future<void> budget(int amountPesos, [int? cat]) =>
        db.into(db.budgets).insert(BudgetsCompanion.insert(amount: amountPesos * 100, categoryId: Value(cat)));
    await budget(75000);
    await budget(28000, food);
    await budget(8000, transport);
    await budget(4000, fun);
    await budget(11000, bills);
    await budget(6000, shopping);
    await budget(4000, health);
    await budget(13000, home);

    // Savings goals, one of each kind: the emergency fund follows the Sample Savings account (its
    // progress is that account's balance, so it needs no deposits), the laptop is filled in by hand
    // with money put aside on the 5th of each month. Neither touches account balances.
    Future<void> goal(String name, int targetPesos, int iconIndex, int color, int firstMonth, {int? monthlyPesos, int? linkedAccount, DateTime? due}) async {
      final id = await db.into(db.goals).insert(GoalsCompanion.insert(
            name: name, target: targetPesos * 100, targetDate: Value(due), iconIndex: Value(iconIndex), colorValue: Value(color),
            createdAt: Value(DateTime(year, firstMonth, 1)), accountId: Value(linkedAccount),
          ));
      if (monthlyPesos == null) return;
      for (var m = firstMonth; m <= end.month; m++) {
        final d = DateTime(year, m, 5);
        if (d.isAfter(end)) break;
        await db.into(db.goalContributions).insert(GoalContributionsCompanion.insert(goalId: id, amount: monthlyPesos * 100, date: d, note: Value(m == firstMonth ? 'First deposit' : null)));
      }
    }
    await goal('Emergency fund', 300000, 8, 0xFF2EC4B6, 2, linkedAccount: savings, due: DateTime(year + 1, 3, 31));
    await goal('New laptop', 60000, 5, 0xFF6C7BFF, 1, monthlyPesos: 6000, due: DateTime(year, 12, 31));

    // Plans, one of each kind, already running so they post no transactions of their own: a phone
    // loan, a savings circle where you take the pot in round 8, and a coop membership.
    final plans = DriftPlanRepository(db);
    final phoneLoan = await plans.createLoan(LoanDraft(
      kind: PlanKind.loanBorrowed, name: 'Phone loan', counterparty: 'Sample Lending', principal: 3000000, terms: 12,
      frequency: PlanFrequency.monthly, firstDueDate: DateTime(year, 9, 20), interestType: InterestType.flat, annualRate: 12,
      existing: true, paidCount: 3, iconIndex: 8,
    ));
    // Two more instalments paid ahead today with part of the interest waived (a rebate), so the rebate
    // shows on the schedule, the Plans sheet and the loan's interest total.
    await plans.payAhead(phoneLoan, count: 2, rebate: 30000, accountId: bank, date: end);
    // A small loan to a friend: money owed to you, two payments in.
    await plans.createLoan(LoanDraft(
      kind: PlanKind.loanLent, name: 'Loan to Ana', counterparty: 'Ana', principal: 1200000, terms: 6,
      frequency: PlanFrequency.monthly, firstDueDate: DateTime(year, 10, 5), existing: true, paidCount: 2, iconIndex: 9,
    ));
    await plans.createCircle(CircleDraft(
      name: 'Office paluwagan', members: 10, contribution: 200000, frequency: PlanFrequency.monthly,
      firstDate: DateTime(year, 5, 15), myTurn: 8, existing: true, doneRounds: 7,
    ));
    await plans.createCoop(CoopDraft(
      name: 'Sample Coop', coopName: 'Sample Employees Coop', contribution: 100000, contributionBucket: PlanBucket.savings,
      frequency: PlanFrequency.monthly, firstDate: DateTime(year, end.month, 28), openingShare: 1500000, openingSavings: 800000,
    ));
  });
}
