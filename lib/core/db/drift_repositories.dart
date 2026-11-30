import 'package:drift/drift.dart';

import '../services/attachment_files.dart';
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
    await (db.delete(db.transactions)..where((t) => t.id.equals(id))).go(); // tags and attachment rows cascade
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
