import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:wais/core/db/database.dart';
import 'package:wais/core/db/perf_data.dart';

void main() {
  test('the test-data builder makes years of history once, and leaves a filled database alone', () async {
    final db = AppDatabase(NativeDatabase.memory());
    addTearDown(db.close);
    final today = DateTime(2026, 11, 29);
    await seedPerfData(db, today: today, olderYears: 2, perDay: 5);
    final first = (await db.select(db.transactions).get());
    expect(first.length, greaterThan(3000));
    final dates = first.map((t) => t.date);
    expect(dates.reduce((a, b) => a.isBefore(b) ? a : b).year, 2024); // two older years plus the sample year
    expect(dates.every((d) => !d.isAfter(DateTime(2026, 11, 30))), isTrue); // nothing in the future
    expect(first.any((t) => t.bookmarked), isTrue);
    await seedPerfData(db, today: today, olderYears: 2, perDay: 5);
    expect((await db.select(db.transactions).get()).length, first.length); // second call changed nothing
  });
}
