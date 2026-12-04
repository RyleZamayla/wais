import 'package:drift/drift.dart';

import '../services/attachment_files.dart';
import '../utils/circle.dart';
import '../utils/coop.dart';
import '../utils/loan.dart';
import '../utils/plan_accounts.dart';
import '../utils/recurrence.dart';
import 'database.dart';
import 'repositories.dart';
import 'tables.dart';

class DriftAccountRepository implements AccountRepository {
  DriftAccountRepository(this.db);
  final AppDatabase db;

  @override
  Stream<List<AccountGroupInfo>> watchGroups() =>
      (db.select(db.accountGroups)..orderBy([(g) => OrderingTerm(expression: g.sortOrder), (g) => OrderingTerm(expression: g.id)]))
          .watch()
          .map((rows) => [for (final g in rows) AccountGroupInfo(id: g.id, name: g.name, kind: g.kind, sortOrder: g.sortOrder)]);

  @override
  Stream<List<AccountInfo>> watchAccounts() {
    // Re-run whenever groups, accounts or transactions change; balances are derived.
    return db
        .customSelect('SELECT 1', readsFrom: {db.accountGroups, db.accounts, db.transactions})
        .watch()
        .asyncMap((_) async {
      final groups = await db.select(db.accountGroups).get();
      final groupOrder = {for (final g in groups) g.id: g.sortOrder};
      final accs = await db.select(db.accounts).get()
        ..sort((a, b) {
          final c = (groupOrder[a.groupId] ?? 0).compareTo(groupOrder[b.groupId] ?? 0);
          return c != 0 ? c : (a.sortOrder != b.sortOrder ? a.sortOrder.compareTo(b.sortOrder) : a.id.compareTo(b.id));
        });
      final changes = await _balanceChanges();
      return [
        for (final a in accs)
          AccountInfo(
            id: a.id, groupId: a.groupId, name: a.name, description: a.description,
            openingBalance: a.openingBalance, hidden: a.hidden, includeInTotals: a.includeInTotals,
            statementDay: a.statementDay, paymentDueDay: a.paymentDueDay, creditLimit: a.creditLimit,
            inactivityDays: a.inactivityDays, inactivitySince: a.inactivitySince,
            balance: a.openingBalance + (changes[a.id] ?? 0),
          ),
      ];
    });
  }

  /// What every transaction does to every account (account id -> change), summed by the database so
  /// the whole history is never loaded into the app just to work out balances. Same rules as
  /// [balanceChanges]: income adds, expense takes away, a transfer takes amount + fee from the
  /// source and adds the amount to the destination.
  Future<Map<int, int>> _balanceChanges() async {
    final t = db.transactions;
    final amount = t.amount.sum(), fee = t.feeMinor.sum();
    final out = <int, int>{};
    void add(int id, int v) => out[id] = (out[id] ?? 0) + v;

    final bySource = await (db.selectOnly(t)
          ..addColumns([t.accountId, t.type, amount, fee])
          ..groupBy([t.accountId, t.type]))
        .get();
    for (final r in bySource) {
      final id = r.read(t.accountId)!;
      final a = (r.read(amount) ?? 0).toInt();
      switch (r.readWithConverter(t.type)!) {
        case TxType.income:
          add(id, a);
        case TxType.expense:
          add(id, -a);
        case TxType.transfer:
          add(id, -(a + (r.read(fee) ?? 0).toInt()));
      }
    }
    final toAccount = await (db.selectOnly(t)
          ..addColumns([t.toAccountId, amount])
          ..where(t.type.equalsValue(TxType.transfer) & t.toAccountId.isNotNull())
          ..groupBy([t.toAccountId]))
        .get();
    for (final r in toAccount) {
      add(r.read(t.toAccountId)!, (r.read(amount) ?? 0).toInt());
    }
    return out;
  }

  @override
  Future<int> addAccount(AccountDraft d) async {
    final maxOrder = await (db.selectOnly(db.accounts)
          ..addColumns([db.accounts.sortOrder.max()])
          ..where(db.accounts.groupId.equals(d.groupId)))
        .map((r) => r.read(db.accounts.sortOrder.max()))
        .getSingle();
    return db.into(db.accounts).insert(AccountsCompanion.insert(
          groupId: d.groupId, name: d.name, openingBalance: Value(d.openingBalance),
          description: Value(d.description), includeInTotals: Value(d.includeInTotals),
          statementDay: Value(d.statementDay), paymentDueDay: Value(d.paymentDueDay),
          creditLimit: Value(d.creditLimit), sortOrder: Value((maxOrder ?? -1) + 1),
        ));
  }

  @override
  Future<void> updateAccount(int id, AccountDraft d) =>
      (db.update(db.accounts)..where((a) => a.id.equals(id))).write(AccountsCompanion(
        groupId: Value(d.groupId), name: Value(d.name), openingBalance: Value(d.openingBalance),
        description: Value(d.description), includeInTotals: Value(d.includeInTotals),
        statementDay: Value(d.statementDay), paymentDueDay: Value(d.paymentDueDay),
        creditLimit: Value(d.creditLimit),
      ));

  @override
  Future<void> setInactivityAlert(int id, {int? days, DateTime? since}) =>
      (db.update(db.accounts)..where((a) => a.id.equals(id))).write(AccountsCompanion(inactivityDays: Value(days), inactivitySince: Value(days == null ? null : since)));

  @override
  Future<void> setHidden(int id, bool hidden) =>
      (db.update(db.accounts)..where((a) => a.id.equals(id))).write(AccountsCompanion(hidden: Value(hidden)));

  @override
  Future<void> reorderAccounts(List<int> orderedIds) => db.transaction(() async {
        for (var i = 0; i < orderedIds.length; i++) {
          await (db.update(db.accounts)..where((a) => a.id.equals(orderedIds[i]))).write(AccountsCompanion(sortOrder: Value(i)));
        }
      });

  @override
  Future<int> countTransactions(int accountId) async {
    final c = db.transactions.id.count();
    final q = db.selectOnly(db.transactions)
      ..addColumns([c])
      ..where(db.transactions.accountId.equals(accountId) | db.transactions.toAccountId.equals(accountId));
    return (await q.map((r) => r.read(c)).getSingle()) ?? 0;
  }

  @override
  Future<void> deleteAccount(int id) => db.transaction(() async {
        final doomed = await (db.select(db.transactions)..where((t) => t.accountId.equals(id) | t.toAccountId.equals(id))).get();
        await unlinkPlanEntries(db, [for (final t in doomed) t.id]);
        await (db.delete(db.plans)..where((p) => p.accountId.equals(id))).go();
        await (db.delete(db.transactions)..where((t) => t.accountId.equals(id) | t.toAccountId.equals(id))).go();
        await (db.delete(db.recurringRules)..where((r) => r.accountId.equals(id) | r.toAccountId.equals(id))).go();
        await (db.delete(db.accounts)..where((a) => a.id.equals(id))).go();
      });

  @override
  Future<int> addGroup(String name, AccountKind kind) async {
    final maxOrder = await (db.selectOnly(db.accountGroups)..addColumns([db.accountGroups.sortOrder.max()]))
        .map((r) => r.read(db.accountGroups.sortOrder.max()))
        .getSingle();
    return db.into(db.accountGroups).insert(
        AccountGroupsCompanion.insert(name: name, kind: kind, sortOrder: Value((maxOrder ?? -1) + 1)));
  }

  @override
  Future<void> updateGroup(int id, String name, AccountKind kind) =>
      (db.update(db.accountGroups)..where((g) => g.id.equals(id))).write(AccountGroupsCompanion(name: Value(name), kind: Value(kind)));

  @override
  Future<void> reorderGroups(List<int> orderedIds) => db.transaction(() async {
        for (var i = 0; i < orderedIds.length; i++) {
          await (db.update(db.accountGroups)..where((g) => g.id.equals(orderedIds[i]))).write(AccountGroupsCompanion(sortOrder: Value(i)));
        }
      });

  @override
  Future<bool> deleteGroup(int id) async {
    final c = db.accounts.id.count();
    final n = await (db.selectOnly(db.accounts)..addColumns([c])..where(db.accounts.groupId.equals(id)))
        .map((r) => r.read(c))
        .getSingle();
    if ((n ?? 0) > 0) return false;
    await (db.delete(db.accountGroups)..where((g) => g.id.equals(id))).go();
    return true;
  }
}

class DriftCategoryRepository implements CategoryRepository {
  DriftCategoryRepository(this.db);
  final AppDatabase db;

  @override
  Stream<List<CategoryInfo>> watchAll() =>
      (db.select(db.categories)..orderBy([(c) => OrderingTerm(expression: c.sortOrder), (c) => OrderingTerm(expression: c.id)]))
          .watch()
          .map((rows) => [
                for (final c in rows)
                  CategoryInfo(
                    id: c.id, parentId: c.parentId, name: c.name, type: c.type,
                    iconIndex: c.iconCode, colorValue: c.colorValue, sortOrder: c.sortOrder,
                  ),
              ]);

  @override
  Future<int> add(CategoryDraft d) async {
    final q = db.selectOnly(db.categories)
      ..addColumns([db.categories.sortOrder.max()])
      ..where(d.parentId == null
          ? db.categories.parentId.isNull() & db.categories.type.equalsValue(d.type)
          : db.categories.parentId.equals(d.parentId!));
    final maxOrder = await q.map((r) => r.read(db.categories.sortOrder.max())).getSingle();
    return db.into(db.categories).insert(CategoriesCompanion.insert(
          name: d.name, type: d.type, parentId: Value(d.parentId), iconCode: Value(d.iconIndex),
          colorValue: Value(d.colorValue), sortOrder: Value((maxOrder ?? -1) + 1),
        ));
  }

  @override
  Future<void> update(int id, CategoryDraft d) =>
      (db.update(db.categories)..where((c) => c.id.equals(id))).write(CategoriesCompanion(
        name: Value(d.name), iconCode: Value(d.iconIndex), colorValue: Value(d.colorValue),
      ));

  @override
  Future<void> reorder(List<int> orderedIds) => db.transaction(() async {
        for (var i = 0; i < orderedIds.length; i++) {
          await (db.update(db.categories)..where((c) => c.id.equals(orderedIds[i]))).write(CategoriesCompanion(sortOrder: Value(i)));
        }
      });

  Future<List<int>> _withChildren(int id) async {
    final kids = await (db.select(db.categories)..where((c) => c.parentId.equals(id))).get();
    return [id, ...kids.map((k) => k.id)];
  }

  @override
  Future<int> countUsage(int id) async {
    final ids = await _withChildren(id);
    final c = db.transactions.id.count();
    return (await (db.selectOnly(db.transactions)..addColumns([c])..where(db.transactions.categoryId.isIn(ids)))
            .map((r) => r.read(c))
            .getSingle()) ??
        0;
  }

  @override
  Future<void> delete(int id) => db.transaction(() async {
        final ids = await _withChildren(id);
        await (db.update(db.transactions)..where((t) => t.categoryId.isIn(ids))).write(const TransactionsCompanion(categoryId: Value(null)));
        await (db.update(db.recurringRules)..where((r) => r.categoryId.isIn(ids))).write(const RecurringRulesCompanion(categoryId: Value(null)));
        await (db.update(db.eventItems)..where((i) => i.categoryId.isIn(ids))).write(const EventItemsCompanion(categoryId: Value(null)));
        await (db.delete(db.budgets)..where((b) => b.categoryId.isIn(ids))).go();
        await (db.delete(db.categories)..where((c) => c.parentId.equals(id))).go();
        await (db.delete(db.categories)..where((c) => c.id.equals(id))).go();
      });
}

class DriftTransactionRepository implements TransactionRepository {
  DriftTransactionRepository(this.db, this.files);
  final AppDatabase db;
  final AttachmentFiles files;

  TxRecord _map(Transaction t) => TxRecord(
        id: t.id, type: t.type, date: t.date, amount: t.amount, accountId: t.accountId,
        toAccountId: t.toAccountId, categoryId: t.categoryId, feeMinor: t.feeMinor,
        note: t.note, description: t.description, bookmarked: t.bookmarked,
        recurringRuleId: t.recurringRuleId, eventId: t.eventId, eventItemId: t.eventItemId,
        foreignAmount: t.foreignAmount, foreignCurrency: t.foreignCurrency, fxRate: t.fxRate,
      );

  @override
  Stream<List<TxRecord>> watchAll() =>
      (db.select(db.transactions)..orderBy([(t) => OrderingTerm(expression: t.date), (t) => OrderingTerm(expression: t.id)]))
          .watch()
          .map((rows) => rows.map(_map).toList());

  @override
  Stream<List<TxRecord>> watchRange(DateTime s, DateTime e) =>
      (db.select(db.transactions)
            ..where((t) => t.date.isBiggerOrEqualValue(s) & t.date.isSmallerThanValue(e))
            ..orderBy([(t) => OrderingTerm.desc(t.date), (t) => OrderingTerm.desc(t.id)]))
          .watch()
          .map((rows) => rows.map(_map).toList());

  @override
  Stream<List<TxRecord>> watchForAccount(int accountId) =>
      (db.select(db.transactions)
            ..where((t) => t.accountId.equals(accountId) | t.toAccountId.equals(accountId))
            ..orderBy([(t) => OrderingTerm(expression: t.date), (t) => OrderingTerm(expression: t.id)]))
          .watch()
          .map((rows) => rows.map(_map).toList());

  @override
  Future<TxDetail?> getDetail(int id) async {
    final t = await (db.select(db.transactions)..where((x) => x.id.equals(id))).getSingleOrNull();
    if (t == null) return null;
    final tags = await (db.select(db.transactionTags)..where((x) => x.transactionId.equals(id))).get();
    final photos = await (db.select(db.attachments)
          ..where((x) => x.transactionId.equals(id))
          ..orderBy([(x) => OrderingTerm(expression: x.id)]))
        .get();
    RecurringRule? rule;
    if (t.recurringRuleId != null) {
      rule = await (db.select(db.recurringRules)..where((r) => r.id.equals(t.recurringRuleId!))).getSingleOrNull();
    }
    return TxDetail(
      record: _map(t),
      tagIds: [for (final x in tags) x.tagId],
      photoPaths: [for (final x in photos) x.localPath],
      frequency: rule == null ? null : Frequency.fromName(rule.frequency),
      weekdayPattern: rule == null ? null : WeekdayPattern.fromParts(rule.weekdayNth, rule.weekdayDay),
      installmentsTotal: rule?.installmentsTotal,
    );
  }

  Future<void> _replaceTags(int txId, List<int> tagIds) async {
    await (db.delete(db.transactionTags)..where((x) => x.transactionId.equals(txId))).go();
    for (final tagId in tagIds.toSet()) {
      await db.into(db.transactionTags).insert(TransactionTagsCompanion.insert(transactionId: txId, tagId: tagId));
    }
  }

  Future<int> _createRule(int txId, TxDraft d) async {
    final r = d.recurrence!;
    final wp = r.frequency == Frequency.daily ? null : r.weekdayPattern;
    final ruleId = await db.into(db.recurringRules).insert(RecurringRulesCompanion.insert(
          type: d.type, amount: d.amount, accountId: d.accountId,
          toAccountId: Value(d.toAccountId), categoryId: Value(d.categoryId), note: Value(d.note),
          frequency: r.frequency.name, installmentsTotal: Value(r.installments),
          nextDate: nextOccurrence(d.date, r.frequency, anchorDay: d.date.day, weekdayPattern: wp),
          anchorDay: Value(d.date.day), feeMinor: Value(d.feeMinor),
          weekdayNth: Value(wp?.nth), weekdayDay: Value(wp?.weekday),
        ));
    await (db.update(db.transactions)..where((t) => t.id.equals(txId))).write(TransactionsCompanion(recurringRuleId: Value(ruleId)));
    return ruleId;
  }

  @override
  Future<int> add(TxDraft d) => db.transaction(() async {
        final id = await db.into(db.transactions).insert(TransactionsCompanion.insert(
              type: d.type, date: d.date, amount: d.amount, accountId: d.accountId,
              toAccountId: Value(d.toAccountId), categoryId: Value(d.categoryId),
              feeMinor: Value(d.feeMinor), note: Value(d.note), description: Value(d.description),
              eventId: Value(d.eventId), eventItemId: Value(d.eventItemId),
              foreignAmount: Value(d.foreignAmount), foreignCurrency: Value(d.foreignCurrency), fxRate: Value(d.fxRate),
            ));
        await _replaceTags(id, d.tagIds);
        for (final path in d.photoPaths) {
          await db.into(db.attachments).insert(AttachmentsCompanion.insert(transactionId: id, localPath: path));
        }
        if (d.recurrence != null) await _createRule(id, d);
        return id;
      });

  @override
  Future<void> update(int id, TxDraft d) async {
    final removed = <String>[];
    await db.transaction(() async {
      final existing = await (db.select(db.transactions)..where((t) => t.id.equals(id))).getSingle();
      await (db.update(db.transactions)..where((t) => t.id.equals(id))).write(TransactionsCompanion(
        type: Value(d.type), date: Value(d.date), amount: Value(d.amount), accountId: Value(d.accountId),
        toAccountId: Value(d.toAccountId), categoryId: Value(d.categoryId), feeMinor: Value(d.feeMinor),
        note: Value(d.note), description: Value(d.description),
        eventId: Value(d.eventId), eventItemId: Value(d.eventItemId),
        foreignAmount: Value(d.foreignAmount), foreignCurrency: Value(d.foreignCurrency), fxRate: Value(d.fxRate),
      ));
      await _replaceTags(id, d.tagIds);

      final current = await (db.select(db.attachments)..where((a) => a.transactionId.equals(id))).get();
      final keep = d.photoPaths.toSet();
      for (final a in current) {
        if (!keep.contains(a.localPath)) {
          removed.add(a.localPath);
          await (db.delete(db.attachments)..where((x) => x.id.equals(a.id))).go();
        }
      }
      final have = current.map((a) => a.localPath).toSet();
      for (final path in d.photoPaths) {
        if (!have.contains(path)) {
          await db.into(db.attachments).insert(AttachmentsCompanion.insert(transactionId: id, localPath: path));
        }
      }
      if (d.recurrence != null && existing.recurringRuleId == null) await _createRule(id, d);
    });
    for (final path in removed) {
      await files.delete(path); // only after the database change succeeded
    }
  }

  @override
  Future<void> setBookmarked(int id, bool bookmarked) =>
      (db.update(db.transactions)..where((t) => t.id.equals(id))).write(TransactionsCompanion(bookmarked: Value(bookmarked)));

  @override
  Future<void> delete(int id) async {
    final photos = await (db.select(db.attachments)..where((a) => a.transactionId.equals(id))).get();
    await db.transaction(() async {
      await (db.delete(db.transactions)..where((t) => t.id.equals(id))).go(); // tags and attachment rows cascade
      await unlinkPlanEntries(db, [id]);
    });
    for (final a in photos) {
      await files.delete(a.localPath);
    }
  }
}

class DriftRecurringRepository implements RecurringRepository {
  DriftRecurringRepository(this.db);
  final AppDatabase db;

  RecurringInfo _map(RecurringRule r) => RecurringInfo(
        id: r.id, type: r.type, amount: r.amount, accountId: r.accountId, toAccountId: r.toAccountId,
        categoryId: r.categoryId, feeMinor: r.feeMinor, note: r.note, frequency: Frequency.fromName(r.frequency),
        installmentsTotal: r.installmentsTotal, occurrences: r.occurrences, nextDate: r.nextDate, paused: r.paused,
        weekdayPattern: WeekdayPattern.fromParts(r.weekdayNth, r.weekdayDay),
      );

  @override
  Stream<List<RecurringInfo>> watchAll() =>
      (db.select(db.recurringRules)..orderBy([(r) => OrderingTerm(expression: r.nextDate), (r) => OrderingTerm(expression: r.id)]))
          .watch()
          .map((rows) => rows.map(_map).toList());

  @override
  Future<void> setPaused(int id, bool paused) => db.transaction(() async {
        final r = await (db.select(db.recurringRules)..where((x) => x.id.equals(id))).getSingleOrNull();
        if (r == null) return;
        var next = r.nextDate;
        if (!paused) {
          // Do not backfill what was missed while paused.
          final today = DateTime.now();
          final todayOnly = DateTime(today.year, today.month, today.day);
          final freq = Frequency.fromName(r.frequency);
          final wp = WeekdayPattern.fromParts(r.weekdayNth, r.weekdayDay);
          var guard = 0;
          while (next.isBefore(todayOnly) && guard++ < 10000) {
            next = nextOccurrence(next, freq, anchorDay: r.anchorDay ?? next.day, weekdayPattern: wp);
          }
        }
        await (db.update(db.recurringRules)..where((x) => x.id.equals(id))).write(RecurringRulesCompanion(paused: Value(paused), nextDate: Value(next)));
      });

  @override
  Future<void> delete(int id) => (db.delete(db.recurringRules)..where((r) => r.id.equals(id))).go();

  @override
  Future<int> generateDue(DateTime today) => db.transaction(() async {
        final todayOnly = DateTime(today.year, today.month, today.day);
        final rules = await (db.select(db.recurringRules)..where((r) => r.paused.equals(false))).get();
        var created = 0;
        for (final r in rules) {
          final freq = Frequency.fromName(r.frequency);
          final wp = WeekdayPattern.fromParts(r.weekdayNth, r.weekdayDay);
          var next = r.nextDate;
          var occurrences = r.occurrences;
          var guard = 0; // a safety net against a runaway series
          while (!next.isAfter(todayOnly) && guard++ < 1000 && (r.installmentsTotal == null || occurrences < r.installmentsTotal!)) {
            await db.into(db.transactions).insert(TransactionsCompanion.insert(
                  type: r.type, date: next, amount: r.amount, accountId: r.accountId,
                  toAccountId: Value(r.toAccountId), categoryId: Value(r.categoryId),
                  feeMinor: Value(r.feeMinor), note: Value(r.note), recurringRuleId: Value(r.id),
                ));
            created++;
            occurrences++;
            next = nextOccurrence(next, freq, anchorDay: r.anchorDay ?? next.day, weekdayPattern: wp);
          }
          if (occurrences != r.occurrences) {
            await (db.update(db.recurringRules)..where((x) => x.id.equals(r.id)))
                .write(RecurringRulesCompanion(occurrences: Value(occurrences), nextDate: Value(next)));
          }
        }
        return created;
      });
}

class DriftTagRepository implements TagRepository {
  DriftTagRepository(this.db);
  final AppDatabase db;

  @override
  Stream<List<TagInfo>> watchAll() => (db.select(db.tags)..orderBy([(t) => OrderingTerm(expression: t.name.lower())]))
      .watch()
      .map((rows) => [for (final t in rows) TagInfo(id: t.id, name: t.name)]);

  @override
  Future<int> add(String name) async {
    final clean = name.trim();
    final existing = await (db.select(db.tags)..where((t) => t.name.lower().equals(clean.toLowerCase()))).getSingleOrNull();
    if (existing != null) return existing.id;
    return db.into(db.tags).insert(TagsCompanion.insert(name: clean));
  }

  @override
  Future<void> rename(int id, String name) async {
    final clean = name.trim();
    if (clean.isEmpty) return;
    await (db.update(db.tags)..where((t) => t.id.equals(id))).write(TagsCompanion(name: Value(clean)));
  }

  @override
  Future<void> delete(int id) => (db.delete(db.tags)..where((t) => t.id.equals(id))).go(); // links cascade

  @override
  Future<int> countUsage(int id) async {
    final c = db.transactionTags.transactionId.count();
    return (await (db.selectOnly(db.transactionTags)..addColumns([c])..where(db.transactionTags.tagId.equals(id))).map((r) => r.read(c)).getSingle()) ?? 0;
  }

  @override
  Future<Map<int, List<String>>> tagNamesByTransaction() async {
    final rows = await db.select(db.transactionTags).join([innerJoin(db.tags, db.tags.id.equalsExp(db.transactionTags.tagId))]).get();
    final out = <int, List<String>>{};
    for (final r in rows) {
      (out[r.readTable(db.transactionTags).transactionId] ??= []).add(r.readTable(db.tags).name);
    }
    for (final names in out.values) {
      names.sort((a, b) => a.toLowerCase().compareTo(b.toLowerCase()));
    }
    return out;
  }
}

class DriftBudgetRepository implements BudgetRepository {
  DriftBudgetRepository(this.db);
  final AppDatabase db;

  @override
  Stream<List<BudgetInfo>> watchAll() => db
      .select(db.budgets)
      .watch()
      .map((rows) => [for (final b in rows) BudgetInfo(id: b.id, amount: b.amount, categoryId: b.categoryId)]);

  @override
  Future<void> replaceAll({int? overall, required Map<int, int> perCategory}) => db.transaction(() async {
        await db.delete(db.budgets).go();
        if (overall != null && overall > 0) {
          await db.into(db.budgets).insert(BudgetsCompanion.insert(amount: overall));
        }
        for (final e in perCategory.entries) {
          if (e.value > 0) {
            await db.into(db.budgets).insert(BudgetsCompanion.insert(amount: e.value, categoryId: Value(e.key)));
          }
        }
      });
}

class DriftSettingsRepository implements SettingsRepository {
  DriftSettingsRepository(this.db);
  final AppDatabase db;

  @override
  Future<String?> get(String key) async =>
      (await (db.select(db.appSettings)..where((s) => s.key.equals(key))).getSingleOrNull())?.value;

  @override
  Future<void> set(String key, String value) =>
      db.into(db.appSettings).insertOnConflictUpdate(AppSettingsCompanion.insert(key: key, value: value));

  @override
  Stream<Map<String, String>> watchAll() =>
      db.select(db.appSettings).watch().map((rows) => {for (final r in rows) r.key: r.value});
}

class DriftEventRepository implements EventRepository {
  DriftEventRepository(this.db, this.files);
  final AppDatabase db;
  final AttachmentFiles files;

  @override
  Stream<List<EventInfo>> watchAll() =>
      (db.select(db.events)..orderBy([(e) => OrderingTerm(expression: e.startDate), (e) => OrderingTerm(expression: e.id)]))
          .watch()
          .map((rows) => [
                for (final e in rows)
                  EventInfo(
                    id: e.id, name: e.name, startDate: e.startDate, endDate: e.endDate,
                    iconIndex: e.iconIndex, colorValue: e.colorValue, excludeFromMonthly: e.excludeFromMonthly,
                    finished: e.finished,
                  )
              ]);

  @override
  Stream<List<EventItemInfo>> watchAllItems() =>
      (db.select(db.eventItems)..orderBy([(i) => OrderingTerm(expression: i.sortOrder), (i) => OrderingTerm(expression: i.id)]))
          .watch()
          .map((rows) => [for (final i in rows) EventItemInfo(id: i.id, eventId: i.eventId, name: i.name, amount: i.amount, sortOrder: i.sortOrder, categoryId: i.categoryId)]);

  /// An event ends on or after the day it starts.
  EventsCompanion _companion(EventDraft d) {
    final start = DateTime(d.startDate.year, d.startDate.month, d.startDate.day);
    var end = DateTime(d.endDate.year, d.endDate.month, d.endDate.day);
    if (end.isBefore(start)) end = start;
    return EventsCompanion(
      name: Value(d.name), startDate: Value(start), endDate: Value(end), iconIndex: Value(d.iconIndex),
      colorValue: Value(d.colorValue), excludeFromMonthly: Value(d.excludeFromMonthly),
    );
  }

  @override
  Future<int> add(EventDraft d) => db.into(db.events).insert(_companion(d));

  @override
  Future<void> update(int id, EventDraft d) => (db.update(db.events)..where((e) => e.id.equals(id))).write(_companion(d));

  @override
  Future<void> setFinished(int id, bool finished) =>
      (db.update(db.events)..where((e) => e.id.equals(id))).write(EventsCompanion(finished: Value(finished)));

  @override
  Future<int> saveItem(int eventId, {int? itemId, required String name, required int amount, int? categoryId}) async {
    if (itemId != null) {
      await (db.update(db.eventItems)..where((i) => i.id.equals(itemId))).write(EventItemsCompanion(name: Value(name), amount: Value(amount), categoryId: Value(categoryId)));
      return itemId;
    }
    final last = await (db.select(db.eventItems)
          ..where((i) => i.eventId.equals(eventId))
          ..orderBy([(i) => OrderingTerm.desc(i.sortOrder)])
          ..limit(1))
        .getSingleOrNull();
    return db.into(db.eventItems).insert(EventItemsCompanion.insert(eventId: eventId, name: name, amount: amount, categoryId: Value(categoryId), sortOrder: Value((last?.sortOrder ?? -1) + 1)));
  }

  @override
  Future<void> deleteItem(int itemId) => db.transaction(() async {
        await (db.update(db.transactions)..where((t) => t.eventItemId.equals(itemId))).write(const TransactionsCompanion(eventItemId: Value(null)));
        await (db.delete(db.eventItems)..where((i) => i.id.equals(itemId))).go();
      });

  @override
  Future<void> delete(int id, {required EventDeleteMode mode}) async {
    var photos = <String>[];
    await db.transaction(() async {
      if (mode == EventDeleteMode.withTransactions) {
        photos = await _removeTransactions(id);
      } else {
        await (db.update(db.transactions)..where((t) => t.eventId.equals(id)))
            .write(const TransactionsCompanion(eventId: Value(null), eventItemId: Value(null)));
      }
      await (db.delete(db.eventItems)..where((i) => i.eventId.equals(id))).go();
      await (db.delete(db.events)..where((e) => e.id.equals(id))).go();
    });
    for (final p in photos) {
      await files.delete(p); // only after the database change succeeded
    }
  }

  @override
  Future<int> deleteTransactions(int eventId) async {
    var photos = <String>[];
    var count = 0;
    await db.transaction(() async {
      count = await (db.selectOnly(db.transactions)
            ..addColumns([db.transactions.id])
            ..where(db.transactions.eventId.equals(eventId)))
          .get()
          .then((r) => r.length);
      photos = await _removeTransactions(eventId);
    });
    for (final p in photos) {
      await files.delete(p);
    }
    return count;
  }

  /// Deletes the event's transactions (tags and attachment rows cascade) and returns the photo
  /// paths so the files can be removed once the database change is safe.
  Future<List<String>> _removeTransactions(int eventId) async {
    final ids = [for (final t in await (db.select(db.transactions)..where((t) => t.eventId.equals(eventId))).get()) t.id];
    if (ids.isEmpty) return const [];
    final photos = await (db.select(db.attachments)..where((a) => a.transactionId.isIn(ids))).get();
    await (db.delete(db.transactions)..where((t) => t.id.isIn(ids))).go();
    await unlinkPlanEntries(db, ids);
    return [for (final a in photos) a.localPath];
  }
}

class DriftGoalRepository implements GoalRepository {
  DriftGoalRepository(this.db);
  final AppDatabase db;

  @override
  Stream<List<GoalInfo>> watchAll() =>
      (db.select(db.goals)..orderBy([(g) => OrderingTerm(expression: g.id)])).watch().map((rows) => [
            for (final g in rows)
              GoalInfo(
                id: g.id, name: g.name, target: g.target, targetDate: g.targetDate, iconIndex: g.iconIndex,
                colorValue: g.colorValue, createdAt: g.createdAt, accountId: g.accountId,
              )
          ]);

  @override
  Stream<List<GoalContributionInfo>> watchContributions() =>
      (db.select(db.goalContributions)..orderBy([(c) => OrderingTerm.desc(c.date), (c) => OrderingTerm.desc(c.id)]))
          .watch()
          .map((rows) => [for (final c in rows) GoalContributionInfo(id: c.id, goalId: c.goalId, amount: c.amount, date: c.date, note: c.note)]);

  GoalsCompanion _companion(GoalDraft d) => GoalsCompanion(
        name: Value(d.name),
        target: Value(d.target),
        targetDate: Value(d.targetDate == null ? null : DateTime(d.targetDate!.year, d.targetDate!.month, d.targetDate!.day)),
        iconIndex: Value(d.iconIndex),
        colorValue: Value(d.colorValue),
        accountId: Value(d.accountId),
      );

  @override
  Future<int> add(GoalDraft d) => db.into(db.goals).insert(_companion(d));

  @override
  Future<void> update(int id, GoalDraft d) => (db.update(db.goals)..where((g) => g.id.equals(id))).write(_companion(d));

  @override
  Future<void> delete(int id) => db.transaction(() async {
        await (db.delete(db.goalContributions)..where((c) => c.goalId.equals(id))).go();
        await (db.delete(db.goals)..where((g) => g.id.equals(id))).go();
      });

  @override
  Future<int> contribute(int goalId, {required int amount, required DateTime date, String? note}) {
    final trimmed = note?.trim();
    return db.into(db.goalContributions).insert(GoalContributionsCompanion.insert(
          goalId: goalId,
          amount: amount,
          date: DateTime(date.year, date.month, date.day),
          note: Value(trimmed == null || trimmed.isEmpty ? null : trimmed),
        ));
  }

  @override
  Future<void> deleteContribution(int id) => (db.delete(db.goalContributions)..where((c) => c.id.equals(id))).go();
}

const _loanInterestCategory = 'Loan interest';

/// Steps that exist only because money moved: taking the transaction back removes the step.
bool _isOneOff(PlanEntryKind k) =>
    k == PlanEntryKind.extra || k == PlanEntryKind.rebate || k == PlanEntryKind.deposit || k == PlanEntryKind.withdrawal || k == PlanEntryKind.dividend;

/// When transactions [txIds] are deleted, the plan steps they paid go back to due. The other half
/// of a step (its interest transaction) goes with the principal one; an extra payment's step is
/// removed (the schedule it shortened stays as it is).
Future<void> unlinkPlanEntries(AppDatabase db, Iterable<int> txIds) async {
  final ids = txIds.toList();
  if (ids.isEmpty) return;
  final hit = await (db.select(db.planEntries)..where((e) => e.transactionId.isIn(ids) | e.interestTransactionId.isIn(ids))).get();
  for (final e in hit) {
    final mainGone = e.transactionId != null && ids.contains(e.transactionId);
    final sibling = e.interestTransactionId;
    if (!mainGone) {
      if (e.covered && e.paid) {
        // The repayment of a member you covered went: they owe you again.
        await (db.update(db.planEntries)..where((x) => x.id.equals(e.id)))
            .write(const PlanEntriesCompanion(paid: Value(false), paidDate: Value(null), interestTransactionId: Value(null)));
      } else {
        await (db.update(db.planEntries)..where((x) => x.id.equals(e.id))).write(const PlanEntriesCompanion(interestTransactionId: Value(null)));
      }
      continue;
    }
    if (sibling != null && !ids.contains(sibling)) {
      await (db.delete(db.transactions)..where((t) => t.id.equals(sibling))).go();
    }
    if (_isOneOff(e.kind)) {
      await (db.delete(db.planEntries)..where((x) => x.id.equals(e.id))).go();
    } else {
      await (db.update(db.planEntries)..where((x) => x.id.equals(e.id))).write(const PlanEntriesCompanion(
        paid: Value(false), covered: Value(false), paidDate: Value(null), transactionId: Value(null), interestTransactionId: Value(null),
      ));
    }
  }
}

class DriftPlanRepository implements PlanRepository {
  DriftPlanRepository(this.db);
  final AppDatabase db;

  @override
  Stream<List<PlanInfo>> watchAll() =>
      (db.select(db.plans)..orderBy([(p) => OrderingTerm(expression: p.id)])).watch().map((rows) => [
            for (final p in rows)
              PlanInfo(
                id: p.id, kind: p.kind, name: p.name, counterparty: p.counterparty, note: p.note,
                accountId: p.accountId, principal: p.principal, interestType: p.interestType,
                annualRate: p.annualRate, termCount: p.termCount, frequency: p.frequency,
                startDate: p.startDate, upfrontFee: p.upfrontFee, iconIndex: p.iconIndex,
                colorValue: p.colorValue, createdAt: p.createdAt, contribution: p.contribution,
                myTurn: p.myTurn, isOrganiser: p.isOrganiser, receiverPays: p.receiverPays,
                contributionBucket: p.contributionBucket,
              )
          ]);

  @override
  Stream<List<PlanEntryInfo>> watchEntries() =>
      (db.select(db.planEntries)..orderBy([(e) => OrderingTerm(expression: e.planId), (e) => OrderingTerm(expression: e.seq)]))
          .watch()
          .map((rows) => [
                for (final e in rows)
                  PlanEntryInfo(
                    id: e.id, planId: e.planId, seq: e.seq, kind: e.kind, dueDate: e.dueDate, amount: e.amount,
                    principalPart: e.principalPart, interestPart: e.interestPart, paid: e.paid,
                    paidDate: e.paidDate, transactionId: e.transactionId, memberId: e.memberId, covered: e.covered, bucket: e.bucket,
                  )
              ]);

  @override
  Stream<List<PlanMemberInfo>> watchMembers() =>
      (db.select(db.planMembers)..orderBy([(m) => OrderingTerm(expression: m.planId), (m) => OrderingTerm(expression: m.turn)]))
          .watch()
          .map((rows) => [for (final m in rows) PlanMemberInfo(id: m.id, planId: m.planId, name: m.name, turn: m.turn)]);

  /// Every plan's account lives in one group, [kPlansGroupName].
  Future<int> _plansGroupId() => _groupId(kPlansGroupName, kPlansGroupName);

  /// The group called [name] if it still exists, else a new one called [fallback].
  Future<int> _groupId(String name, String fallback) async {
    final groups = await db.select(db.accountGroups).get();
    final found = groups.where((g) => g.name == name).firstOrNull;
    if (found != null) return found.id;
    final maxOrder = groups.fold<int>(-1, (m, g) => g.sortOrder > m ? g.sortOrder : m);
    return db.into(db.accountGroups).insert(
        AccountGroupsCompanion.insert(name: fallback, kind: AccountKind.asset, sortOrder: Value(maxOrder + 1)));
  }

  Future<int> _interestCategory(TxType type) => _namedCategory(_loanInterestCategory, type);

  /// The top-level category called [name] of this [type], created (with a colour of its own) if it is missing.
  Future<int> _namedCategory(String name, TxType type) async {
    final existing = await (db.select(db.categories)..where((c) => c.name.equals(name) & c.type.equalsValue(type))).getSingleOrNull();
    if (existing != null) return existing.id;
    final maxOrder = await (db.selectOnly(db.categories)
          ..addColumns([db.categories.sortOrder.max()])
          ..where(db.categories.type.equalsValue(type) & db.categories.parentId.isNull()))
        .map((r) => r.read(db.categories.sortOrder.max()))
        .getSingle();
    return db.into(db.categories).insert(CategoriesCompanion.insert(
        name: name, type: type, iconCode: const Value(3), colorValue: const Value(0xFFF0647E),
        sortOrder: Value((maxOrder ?? -1) + 1)));
  }

  Future<int> _tx(TxType type, DateTime date, int amount, int accountId, {int? to, int? category, int fee = 0, String? note}) =>
      db.into(db.transactions).insert(TransactionsCompanion.insert(
            type: type, date: DateTime(date.year, date.month, date.day), amount: amount, accountId: accountId,
            toAccountId: Value(to), categoryId: Value(category), feeMinor: Value(fee), note: Value(note),
          ));

  @override
  Future<int> createLoan(LoanDraft d) => db.transaction(() async {
        final borrowed = d.kind == PlanKind.loanBorrowed;
        final schedule = buildLoanSchedule(
          principal: d.principal, terms: d.terms, frequency: d.frequency, first: d.firstDueDate,
          interestType: d.interestType, annualRate: d.annualRate,
        );
        final adopt = d.adoptAccountId;
        final running = d.existing || adopt != null; // nothing is posted for a loan that is already under way
        final paidCount = running ? d.paidCount.clamp(0, schedule.steps.length) : 0;
        final remaining = schedule.steps.skip(paidCount).fold<int>(0, (s, e) => s + e.principal);
        final owed = running ? remaining : 0;

        final groupId = await _plansGroupId();
        final maxOrder = await (db.selectOnly(db.accounts)
              ..addColumns([db.accounts.sortOrder.max()])
              ..where(db.accounts.groupId.equals(groupId)))
            .map((r) => r.read(db.accounts.sortOrder.max()))
            .getSingle();
        final int accountId;
        if (adopt != null) {
          // An account from before plans existed: it keeps its balance and history and moves into the plans group.
          final account = await (db.select(db.accounts)..where((a) => a.id.equals(adopt))).getSingleOrNull();
          if (account == null) throw ArgumentError('That account no longer exists.');
          final taken = await (db.select(db.plans)..where((p) => p.accountId.equals(adopt))).get();
          if (taken.isNotEmpty) throw ArgumentError('That account already belongs to a plan.');
          await (db.update(db.accounts)..where((a) => a.id.equals(adopt))).write(AccountsCompanion(
            groupId: Value(groupId), sortOrder: Value((maxOrder ?? -1) + 1),
          ));
          accountId = adopt;
        } else {
          accountId = await db.into(db.accounts).insert(AccountsCompanion.insert(
                groupId: groupId, name: d.name, openingBalance: Value(borrowed ? -owed : owed),
                description: Value(borrowed ? 'Loan plan' : 'Loan plan (money owed to you)'),
                sortOrder: Value((maxOrder ?? -1) + 1),
              ));
        }

        final start = DateTime(d.firstDueDate.year, d.firstDueDate.month, d.firstDueDate.day);
        final planId = await db.into(db.plans).insert(PlansCompanion.insert(
              kind: d.kind, name: d.name, startDate: start,
              counterparty: Value(_clean(d.counterparty)), note: Value(_clean(d.note)),
              accountId: Value(accountId), principal: Value(d.principal), interestType: Value(d.interestType),
              annualRate: Value(d.annualRate), termCount: Value(d.terms), frequency: Value(d.frequency),
              upfrontFee: Value(d.upfrontFee), iconIndex: Value(d.iconIndex), colorValue: Value(d.colorValue),
            ));

        for (final s in schedule.steps) {
          final done = s.seq <= paidCount;
          await db.into(db.planEntries).insert(PlanEntriesCompanion.insert(
                planId: planId, seq: s.seq, dueDate: s.dueDate, amount: s.total,
                principalPart: Value(s.principal), interestPart: Value(s.interest),
                paid: Value(done), paidDate: Value(done ? s.dueDate : null),
              ));
        }

        if (!running && d.releaseAccountId != null) {
          final date = d.releaseDate ?? start;
          if (borrowed) {
            // The loan account is debited the full principal (amount + fee, and any capital build-up);
            // you receive it less those deductions.
            final coop = d.coopPlanId == null ? null : await (db.select(db.plans)..where((p) => p.id.equals(d.coopPlanId!))).getSingleOrNull();
            final buildUp = coop?.accountId == null ? 0 : d.capitalBuildUp.clamp(0, d.principal - d.upfrontFee - 1);
            await _tx(TxType.transfer, date, d.principal - d.upfrontFee - buildUp, accountId,
                to: d.releaseAccountId, fee: d.upfrontFee, note: 'Loan received: ${d.name}');
            if (buildUp > 0) {
              final id = await _tx(TxType.transfer, date, buildUp, accountId, to: coop!.accountId, note: 'Capital build-up: ${d.name}');
              await _putCoopEntry(coop.id, PlanEntryKind.deposit, buildUp, PlanBucket.shareCapital, date, transactionId: id);
            }
          } else {
            await _tx(TxType.transfer, date, d.principal, d.releaseAccountId!, to: accountId, note: 'Loan given: ${d.name}');
          }
        }
        return planId;
      });

  String? _clean(String? s) {
    final t = s?.trim();
    return t == null || t.isEmpty ? null : t;
  }

  @override
  Future<void> updateDetails(int id, {required String name, String? counterparty, String? note, required int iconIndex, required int colorValue}) =>
      db.transaction(() async {
        await (db.update(db.plans)..where((p) => p.id.equals(id))).write(PlansCompanion(
          name: Value(name), counterparty: Value(_clean(counterparty)), note: Value(_clean(note)),
          iconIndex: Value(iconIndex), colorValue: Value(colorValue),
        ));
        final accountId = (await (db.select(db.plans)..where((p) => p.id.equals(id))).getSingleOrNull())?.accountId;
        if (accountId != null) await (db.update(db.accounts)..where((a) => a.id.equals(accountId))).write(AccountsCompanion(name: Value(name)));
      });

  /// Posts the money side of [principal] and [interest] between [accountId] and the plan's account.
  /// Returns (main transaction id, interest transaction id).
  Future<(int?, int?)> _post(Plan plan, int principal, int interest, int accountId, DateTime date, String label) async {
    final borrowed = plan.kind == PlanKind.loanBorrowed;
    int? main, extra;
    if (principal > 0) {
      main = borrowed
          ? await _tx(TxType.transfer, date, principal, accountId, to: plan.accountId, note: label)
          : await _tx(TxType.transfer, date, principal, plan.accountId!, to: accountId, note: label);
    }
    if (interest > 0) {
      final t = borrowed ? TxType.expense : TxType.income;
      final id = await _tx(t, date, interest, accountId, category: await _interestCategory(t), note: '$label (interest)');
      if (main == null) {
        main = id;
      } else {
        extra = id;
      }
    }
    return (main, extra);
  }

  @override
  Future<void> payEntry(int entryId, {required int accountId, required DateTime date}) => db.transaction(() async {
        final e = await (db.select(db.planEntries)..where((x) => x.id.equals(entryId))).getSingleOrNull();
        if (e == null || e.paid) return;
        final plan = await (db.select(db.plans)..where((p) => p.id.equals(e.planId))).getSingle();
        if (plan.accountId == null) return;
        if (plan.kind == PlanKind.coop) {
          final id = await _tx(TxType.transfer, date, e.amount, accountId, to: plan.accountId, note: '${plan.name} contribution');
          await (db.update(db.planEntries)..where((x) => x.id.equals(entryId))).write(PlanEntriesCompanion(
            paid: const Value(true), paidDate: Value(DateTime(date.year, date.month, date.day)), transactionId: Value(id),
          ));
          await _topUpCoop(plan.id);
          return;
        }
        if (plan.kind == PlanKind.circle) {
          // Your contribution goes into the circle's account; the pot you receive comes out of it.
          final label = e.kind == PlanEntryKind.payout ? '${plan.name} (pot)' : '${plan.name} #${e.seq}';
          final id = e.kind == PlanEntryKind.payout
              ? await _tx(TxType.transfer, date, e.amount, plan.accountId!, to: accountId, note: label)
              : await _tx(TxType.transfer, date, e.amount, accountId, to: plan.accountId, note: label);
          await (db.update(db.planEntries)..where((x) => x.id.equals(entryId))).write(PlanEntriesCompanion(
            paid: const Value(true), paidDate: Value(DateTime(date.year, date.month, date.day)), transactionId: Value(id),
          ));
          return;
        }
        final (main, extra) = await _post(plan, e.principalPart, e.interestPart, accountId, date, '${plan.name} #${e.seq}');
        await (db.update(db.planEntries)..where((x) => x.id.equals(entryId))).write(PlanEntriesCompanion(
          paid: const Value(true), paidDate: Value(DateTime(date.year, date.month, date.day)),
          transactionId: Value(main), interestTransactionId: Value(extra),
        ));
      });

  @override
  Future<void> undoEntry(int entryId) => db.transaction(() async {
        final e = await (db.select(db.planEntries)..where((x) => x.id.equals(entryId))).getSingleOrNull();
        if (e == null || (!e.paid && !e.covered)) return;
        // A member you covered and who then paid you back goes back to "covered": only the repayment is taken back.
        final ids = e.covered && e.paid
            ? [if (e.interestTransactionId != null) e.interestTransactionId!]
            : [if (e.transactionId != null) e.transactionId!, if (e.interestTransactionId != null) e.interestTransactionId!];
        if (ids.isEmpty) {
          if (_isOneOff(e.kind)) return; // an opening balance has nothing to take back
          await (db.update(db.planEntries)..where((x) => x.id.equals(entryId)))
              .write(const PlanEntriesCompanion(paid: Value(false), covered: Value(false), paidDate: Value(null)));
          return;
        }
        // Deleting the transactions reverts the step through the same path as deleting them by hand.
        await (db.delete(db.transactions)..where((t) => t.id.isIn(ids))).go();
        await unlinkPlanEntries(db, ids);
      });

  @override
  Future<void> payExtra(int planId, {required int amount, required int accountId, required DateTime date}) => db.transaction(() async {
        final plan = await (db.select(db.plans)..where((p) => p.id.equals(planId))).getSingleOrNull();
        if (plan == null || plan.accountId == null) return;
        final entries = await (db.select(db.planEntries)..where((e) => e.planId.equals(planId))..orderBy([(e) => OrderingTerm(expression: e.seq)])).get();
        final unpaid = entries.where((e) => !e.paid && e.kind == PlanEntryKind.instalment).toList();
        final owed = unpaid.fold<int>(0, (s, e) => s + e.principalPart);
        final pay = amount.clamp(0, owed);
        if (pay <= 0) return;

        var left = pay;
        for (final e in unpaid.reversed) {
          if (left <= 0) break;
          if (e.principalPart <= left) {
            left -= e.principalPart;
            await (db.delete(db.planEntries)..where((x) => x.id.equals(e.id))).go();
          } else {
            await (db.update(db.planEntries)..where((x) => x.id.equals(e.id))).write(PlanEntriesCompanion(
              principalPart: Value(e.principalPart - left), amount: Value(e.amount - left),
            ));
            left = 0;
          }
        }
        final (main, _) = await _post(plan, pay, 0, accountId, date, '${plan.name} (extra)');
        final nextSeq = entries.fold<int>(0, (m, e) => e.seq > m ? e.seq : m) + 1;
        await db.into(db.planEntries).insert(PlanEntriesCompanion.insert(
              planId: planId, seq: nextSeq, kind: const Value(PlanEntryKind.extra),
              dueDate: DateTime(date.year, date.month, date.day), amount: pay, principalPart: Value(pay),
              paid: const Value(true), paidDate: Value(DateTime(date.year, date.month, date.day)),
              transactionId: Value(main),
            ));
      });

  @override
  Future<void> payAhead(int planId, {required int count, required int rebate, required int accountId, required DateTime date}) => db.transaction(() async {
        final plan = await (db.select(db.plans)..where((p) => p.id.equals(planId))).getSingleOrNull();
        if (plan == null || plan.accountId == null) return;
        if (plan.kind != PlanKind.loanBorrowed && plan.kind != PlanKind.loanLent) return;
        final entries = await (db.select(db.planEntries)..where((e) => e.planId.equals(planId))..orderBy([(e) => OrderingTerm(expression: e.seq)])).get();
        final chosen = entries.where((e) => !e.paid && e.kind == PlanEntryKind.instalment).take(count).toList();
        if (chosen.isEmpty) return;
        // A step with no principal would post only interest, leaving nothing for the rebate to hang on.
        final waived = allocateRebate([for (final e in chosen) e.principalPart > 0 ? e.interestPart : 0], rebate);
        final day = DateTime(date.year, date.month, date.day);
        var nextSeq = entries.fold<int>(0, (m, e) => e.seq > m ? e.seq : m) + 1;
        for (var i = 0; i < chosen.length; i++) {
          final e = chosen[i];
          final (main, extra) = await _post(plan, e.principalPart, e.interestPart - waived[i], accountId, date, '${plan.name} #${e.seq}');
          await (db.update(db.planEntries)..where((x) => x.id.equals(e.id))).write(PlanEntriesCompanion(
            paid: const Value(true), paidDate: Value(day), transactionId: Value(main), interestTransactionId: Value(extra),
          ));
          if (waived[i] > 0 && main != null) {
            await db.into(db.planEntries).insert(PlanEntriesCompanion.insert(
                  planId: planId, seq: nextSeq++, kind: const Value(PlanEntryKind.rebate), dueDate: day, amount: waived[i],
                  paid: const Value(true), paidDate: Value(day), transactionId: Value(main),
                ));
          }
        }
      });

  @override
  Future<int> createCircle(CircleDraft d) => db.transaction(() async {
        final rounds = buildCircleRounds(
          members: d.members, contribution: d.contribution, myTurn: d.myTurn,
          receiverPays: d.receiverPays, frequency: d.frequency, first: d.firstDate,
        );
        final done = d.existing ? d.doneRounds.clamp(0, rounds.length) : 0;
        final groupId = await _plansGroupId();
        final maxOrder = await (db.selectOnly(db.accounts)
              ..addColumns([db.accounts.sortOrder.max()])
              ..where(db.accounts.groupId.equals(groupId)))
            .map((r) => r.read(db.accounts.sortOrder.max()))
            .getSingle();
        final accountId = await db.into(db.accounts).insert(AccountsCompanion.insert(
              groupId: groupId, name: d.name, openingBalance: Value(circlePositionAfter(rounds, done)),
              description: const Value('Savings circle plan'), sortOrder: Value((maxOrder ?? -1) + 1),
            ));
        final start = DateTime(d.firstDate.year, d.firstDate.month, d.firstDate.day);
        final planId = await db.into(db.plans).insert(PlansCompanion.insert(
              kind: PlanKind.circle, name: d.name, startDate: start,
              counterparty: Value(_clean(d.organiser)), note: Value(_clean(d.note)), accountId: Value(accountId),
              termCount: Value(d.members), frequency: Value(d.frequency), contribution: Value(d.contribution),
              myTurn: Value(d.myTurn), isOrganiser: Value(d.isOrganiser), receiverPays: Value(d.receiverPays),
              iconIndex: Value(d.iconIndex), colorValue: Value(d.colorValue),
            ));

        final memberIds = <int, int>{}; // round -> member id
        if (d.isOrganiser) {
          for (var k = 1; k <= d.members; k++) {
            if (k == d.myTurn) continue;
            final name = d.memberNames[k]?.trim();
            memberIds[k] = await db.into(db.planMembers).insert(PlanMembersCompanion.insert(
                  planId: planId, name: name == null || name.isEmpty ? 'Member $k' : name, turn: k));
          }
        }

        Future<void> put(int round, DateTime date, PlanEntryKind kind, int amount, bool paid, {int? memberId}) =>
            db.into(db.planEntries).insert(PlanEntriesCompanion.insert(
                  planId: planId, seq: round, kind: Value(kind), dueDate: date, amount: amount,
                  paid: Value(paid), paidDate: Value(paid ? date : null), memberId: Value(memberId),
                ));
        for (final r in rounds) {
          final isDone = r.round <= done;
          if (r.myContribution > 0) await put(r.round, r.date, PlanEntryKind.contribution, r.myContribution, isDone);
          if (r.payout > 0) await put(r.round, r.date, PlanEntryKind.payout, r.payout, isDone);
          if (d.isOrganiser) {
            for (final e in memberIds.entries) {
              if (e.key == r.round && !d.receiverPays) continue; // the receiver does not pay their own round
              await put(r.round, r.date, PlanEntryKind.memberDue, d.contribution, isDone, memberId: e.value);
            }
          }
        }
        return planId;
      });

  @override
  Future<void> markMemberPaid(int entryId, {required DateTime date}) =>
      (db.update(db.planEntries)..where((e) => e.id.equals(entryId) & e.kind.equalsValue(PlanEntryKind.memberDue) & e.paid.equals(false) & e.covered.equals(false)))
          .write(PlanEntriesCompanion(paid: const Value(true), paidDate: Value(DateTime(date.year, date.month, date.day))));

  @override
  Future<void> coverMember(int entryId, {required int accountId, required DateTime date}) => db.transaction(() async {
        final e = await (db.select(db.planEntries)..where((x) => x.id.equals(entryId))).getSingleOrNull();
        if (e == null || e.paid || e.covered || e.kind != PlanEntryKind.memberDue) return;
        final plan = await (db.select(db.plans)..where((p) => p.id.equals(e.planId))).getSingle();
        if (plan.accountId == null) return;
        final name = await _memberName(e.memberId);
        // Your own pocket goes into the circle's account: the member's share is now owed to you.
        final id = await _tx(TxType.transfer, date, e.amount, accountId, to: plan.accountId, note: '${plan.name} #${e.seq}: covered for $name');
        await (db.update(db.planEntries)..where((x) => x.id.equals(entryId)))
            .write(PlanEntriesCompanion(covered: const Value(true), transactionId: Value(id)));
      });

  @override
  Future<void> repayMember(int entryId, {required int accountId, required DateTime date}) => db.transaction(() async {
        final e = await (db.select(db.planEntries)..where((x) => x.id.equals(entryId))).getSingleOrNull();
        if (e == null || e.paid || !e.covered) return;
        final plan = await (db.select(db.plans)..where((p) => p.id.equals(e.planId))).getSingle();
        if (plan.accountId == null) return;
        final name = await _memberName(e.memberId);
        final id = await _tx(TxType.transfer, date, e.amount, plan.accountId!, to: accountId, note: '${plan.name} #${e.seq}: $name paid back');
        await (db.update(db.planEntries)..where((x) => x.id.equals(entryId))).write(PlanEntriesCompanion(
          paid: const Value(true), paidDate: Value(DateTime(date.year, date.month, date.day)), interestTransactionId: Value(id),
        ));
      });

  Future<String> _memberName(int? id) async =>
      id == null ? '' : ((await (db.select(db.planMembers)..where((m) => m.id.equals(id))).getSingleOrNull())?.name ?? '');

  /// Adds a step to a coop plan, after its last one.
  Future<void> _putCoopEntry(int planId, PlanEntryKind kind, int amount, int bucket, DateTime date, {int? transactionId, bool paid = true}) async {
    final seq = (await (db.select(db.planEntries)..where((e) => e.planId.equals(planId))).get()).fold<int>(0, (m, e) => e.seq > m ? e.seq : m) + 1;
    final day = DateTime(date.year, date.month, date.day);
    await db.into(db.planEntries).insert(PlanEntriesCompanion.insert(
          planId: planId, seq: seq, kind: Value(kind), dueDate: day, amount: amount, bucket: Value(bucket),
          paid: Value(paid), paidDate: Value(paid ? day : null), transactionId: Value(transactionId),
        ));
  }

  /// Keeps three regular contributions waiting in a coop plan, dated on from the last one.
  Future<void> _topUpCoop(int planId) async {
    final plan = await (db.select(db.plans)..where((p) => p.id.equals(planId))).getSingleOrNull();
    if (plan == null || plan.kind != PlanKind.coop || plan.contribution <= 0) return;
    final regular = (await (db.select(db.planEntries)..where((e) => e.planId.equals(planId) & e.kind.equalsValue(PlanEntryKind.contribution))).get());
    var waiting = regular.where((e) => !e.paid).length;
    var last = regular.fold<DateTime?>(null, (m, e) => m == null || e.dueDate.isAfter(m) ? e.dueDate : m);
    var index = 0;
    while (waiting < 3 && index < 5000) {
      final due = loanDueDate(plan.startDate, plan.frequency, index++);
      if (last != null && !due.isAfter(last)) continue;
      await _putCoopEntry(planId, PlanEntryKind.contribution, plan.contribution, plan.contributionBucket, due, paid: false);
      last = due;
      waiting++;
    }
  }

  @override
  Future<int> createCoop(CoopDraft d) => db.transaction(() async {
        final groupId = await _plansGroupId();
        final maxOrder = await (db.selectOnly(db.accounts)
              ..addColumns([db.accounts.sortOrder.max()])
              ..where(db.accounts.groupId.equals(groupId)))
            .map((r) => r.read(db.accounts.sortOrder.max()))
            .getSingle();
        final accountId = await db.into(db.accounts).insert(AccountsCompanion.insert(
              groupId: groupId, name: d.name, openingBalance: Value(d.openingShare + d.openingSavings),
              description: const Value('Coop plan'), sortOrder: Value((maxOrder ?? -1) + 1),
            ));
        final first = d.firstDate ?? DateTime.now();
        final planId = await db.into(db.plans).insert(PlansCompanion.insert(
              kind: PlanKind.coop, name: d.name, startDate: DateTime(first.year, first.month, first.day),
              counterparty: Value(_clean(d.coopName)), note: Value(_clean(d.note)), accountId: Value(accountId),
              frequency: Value(d.frequency), contribution: Value(d.contribution), contributionBucket: Value(d.contributionBucket),
              iconIndex: Value(d.iconIndex), colorValue: Value(d.colorValue),
            ));
        final today = DateTime.now();
        if (d.openingShare > 0) await _putCoopEntry(planId, PlanEntryKind.deposit, d.openingShare, PlanBucket.shareCapital, today);
        if (d.openingSavings > 0) await _putCoopEntry(planId, PlanEntryKind.deposit, d.openingSavings, PlanBucket.savings, today);
        await _topUpCoop(planId);
        return planId;
      });

  Future<Plan?> _coop(int planId) async {
    final plan = await (db.select(db.plans)..where((p) => p.id.equals(planId))).getSingleOrNull();
    return plan == null || plan.kind != PlanKind.coop || plan.accountId == null ? null : plan;
  }

  @override
  Future<void> coopDeposit(int planId, {required int amount, required int bucket, required int accountId, required DateTime date}) =>
      db.transaction(() async {
        final plan = await _coop(planId);
        if (plan == null || amount <= 0) return;
        final id = await _tx(TxType.transfer, date, amount, accountId, to: plan.accountId, note: '${plan.name} deposit');
        await _putCoopEntry(planId, PlanEntryKind.deposit, amount, bucket, date, transactionId: id);
      });

  @override
  Future<void> coopWithdraw(int planId, {required int amount, required int bucket, required int accountId, required DateTime date}) =>
      db.transaction(() async {
        final plan = await _coop(planId);
        if (plan == null) return;
        final held = coopBalances(await _entryInfos(planId)).of(bucket);
        final pay = amount.clamp(0, held);
        if (pay <= 0) return;
        final id = await _tx(TxType.transfer, date, pay, plan.accountId!, to: accountId, note: '${plan.name} withdrawal');
        await _putCoopEntry(planId, PlanEntryKind.withdrawal, pay, bucket, date, transactionId: id);
      });

  @override
  Future<void> coopDividend(int planId, {required int amount, required int bucket, int? accountId, required DateTime date}) =>
      db.transaction(() async {
        final plan = await _coop(planId);
        if (plan == null || amount <= 0) return;
        final paidOut = bucket == PlanBucket.paidOut;
        if (paidOut && accountId == null) return;
        final id = await _tx(TxType.income, date, amount, paidOut ? accountId! : plan.accountId!,
            category: await _namedCategory('Dividend', TxType.income), note: '${plan.name} dividend');
        await _putCoopEntry(planId, PlanEntryKind.dividend, amount, bucket, date, transactionId: id);
      });

  @override
  Future<void> skipEntry(int entryId) => db.transaction(() async {
        final e = await (db.select(db.planEntries)..where((x) => x.id.equals(entryId))).getSingleOrNull();
        if (e == null || e.paid || e.kind != PlanEntryKind.contribution) return;
        final plan = await (db.select(db.plans)..where((p) => p.id.equals(e.planId))).getSingle();
        if (plan.kind != PlanKind.coop) return;
        await (db.delete(db.planEntries)..where((x) => x.id.equals(entryId))).go();
        await _topUpCoop(plan.id);
      });

  Future<List<PlanEntryInfo>> _entryInfos(int planId) async => [
        for (final e in await (db.select(db.planEntries)..where((x) => x.planId.equals(planId))).get())
          PlanEntryInfo(
            id: e.id, planId: e.planId, seq: e.seq, kind: e.kind, dueDate: e.dueDate, amount: e.amount,
            principalPart: e.principalPart, interestPart: e.interestPart, paid: e.paid, paidDate: e.paidDate,
            transactionId: e.transactionId, memberId: e.memberId, covered: e.covered, bucket: e.bucket,
          )
      ];

  @override
  Future<void> delete(int id) => (db.delete(db.plans)..where((p) => p.id.equals(id))).go(); // entries cascade
}
