import 'package:cashcompass/core/db/database.dart';
import 'package:cashcompass/core/db/drift_repositories.dart';
import 'package:cashcompass/core/db/repositories.dart';
import 'package:cashcompass/core/db/tables.dart';
import 'package:cashcompass/core/utils/recurrence.dart';
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';

import 'helpers/fake_attachment_files.dart';

void main() {
  late AppDatabase db;
  late FakeAttachmentFiles files;
  late DriftAccountRepository accounts;
  late DriftTransactionRepository txs;
  late DriftTagRepository tags;
  late int wallet, bank;

  setUp(() async {
    db = AppDatabase(NativeDatabase.memory());
    files = FakeAttachmentFiles();
    accounts = DriftAccountRepository(db);
    txs = DriftTransactionRepository(db, files);
    tags = DriftTagRepository(db);
    final g = (await accounts.watchGroups().first).first;
    wallet = await accounts.addAccount(AccountDraft(groupId: g.id, name: 'Wallet', openingBalance: 100000));
    bank = await accounts.addAccount(AccountDraft(groupId: g.id, name: 'Bank'));
  });
  tearDown(() => db.close());

  TxDraft expense({List<int> tagIds = const [], List<String> photos = const [], RecurrenceDraft? rec, int amount = 5000}) => TxDraft(
        type: TxType.expense, date: DateTime(2026, 11, 9), amount: amount, accountId: wallet,
        note: 'Lunch', tagIds: tagIds, photoPaths: photos, recurrence: rec,
      );

  test('tags are deduplicated case-insensitively and trimmed', () async {
    final a = await tags.add('Work');
    final b = await tags.add('  work ');
    final c = await tags.add('Home');
    expect(a, b);
    expect(a, isNot(c));
    expect((await tags.watchAll().first).map((t) => t.name), ['Home', 'Work']);
  });

  test('add stores tags and photos, and getDetail returns them', () async {
    final t1 = await tags.add('Work'), t2 = await tags.add('Home');
    final id = await txs.add(expense(tagIds: [t1, t2], photos: ['attachments/a.jpg', 'attachments/b.jpg']));
    final d = (await txs.getDetail(id))!;
    expect(d.record.amount, 5000);
    expect(d.tagIds.toSet(), {t1, t2});
    expect(d.photoPaths, ['attachments/a.jpg', 'attachments/b.jpg']);
    expect(d.frequency, isNull);
    expect(await txs.getDetail(9999), isNull);
  });

  test('update replaces fields and tags, and deletes only the removed photos from storage', () async {
    final t1 = await tags.add('Work'), t2 = await tags.add('Home');
    final id = await txs.add(expense(tagIds: [t1], photos: ['attachments/a.jpg', 'attachments/b.jpg']));
    await txs.update(
      id,
      TxDraft(
        type: TxType.income, date: DateTime(2026, 11, 10), amount: 9900, accountId: bank,
        note: 'Refund', tagIds: [t2], photoPaths: ['attachments/b.jpg', 'attachments/c.jpg'],
      ),
    );
    final d = (await txs.getDetail(id))!;
    expect((d.record.type, d.record.amount, d.record.accountId, d.record.note), (TxType.income, 9900, bank, 'Refund'));
    expect(d.tagIds, [t2]);
    expect(d.photoPaths.toSet(), {'attachments/b.jpg', 'attachments/c.jpg'});
    expect(files.deleted, ['attachments/a.jpg']);
  });

  test('delete removes the transaction, its tags and attachment rows, and stored photos', () async {
    final t1 = await tags.add('Work');
    final id = await txs.add(expense(tagIds: [t1], photos: ['attachments/a.jpg']));
    await txs.delete(id);
    expect(await txs.getDetail(id), isNull);
    expect(await db.select(db.transactionTags).get(), isEmpty);
    expect(await db.select(db.attachments).get(), isEmpty);
    expect(files.deleted, ['attachments/a.jpg']);
    expect((await db.select(db.tags).get()).length, 1); // the tag itself stays
  });

  test('bookmark toggles', () async {
    final id = await txs.add(expense());
    await txs.setBookmarked(id, true);
    expect((await txs.getDetail(id))!.record.bookmarked, isTrue);
    await txs.setBookmarked(id, false);
    expect((await txs.getDetail(id))!.record.bookmarked, isFalse);
  });

  test('repeat creates a rule with the next date and links the first transaction', () async {
    final id = await txs.add(expense(rec: const RecurrenceDraft(frequency: Frequency.monthly)));
    final d = (await txs.getDetail(id))!;
    expect(d.frequency, Frequency.monthly);
    expect(d.installmentsTotal, isNull);
    expect(d.record.recurringRuleId, isNotNull);
    final rule = (await db.select(db.recurringRules).get()).single;
    expect((rule.nextDate, rule.amount, rule.accountId, rule.note), (DateTime(2026, 12, 9), 5000, wallet, 'Lunch'));
  });

  test('installment stores the total number of payments', () async {
    final id = await txs.add(expense(rec: const RecurrenceDraft(frequency: Frequency.weekly, installments: 6)));
    final d = (await txs.getDetail(id))!;
    expect((d.frequency, d.installmentsTotal), (Frequency.weekly, 6));
  });

  test('editing adds a rule only when there is none yet', () async {
    final id = await txs.add(expense());
    await txs.update(id, expense(rec: const RecurrenceDraft(frequency: Frequency.daily)));
    expect((await txs.getDetail(id))!.frequency, Frequency.daily);
    // A second update must not create another rule or change the first.
    await txs.update(id, expense(rec: const RecurrenceDraft(frequency: Frequency.yearly)));
    expect((await db.select(db.recurringRules).get()).length, 1);
    expect((await txs.getDetail(id))!.frequency, Frequency.daily);
  });

  test('transfer keeps both accounts and the fee, and balances reflect it', () async {
    await txs.add(TxDraft(
      type: TxType.transfer, date: DateTime(2026, 11, 9), amount: 20000,
      accountId: wallet, toAccountId: bank, feeMinor: 500,
    ));
    final list = await accounts.watchAccounts().first;
    expect(list.firstWhere((a) => a.id == wallet).balance, 100000 - 20000 - 500);
    expect(list.firstWhere((a) => a.id == bank).balance, 20000);
  });
}
