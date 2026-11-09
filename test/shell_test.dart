import 'package:cashcompass/main.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/intl.dart';

void main() {
  testWidgets('shell shows 4 tabs and today as month/day', (tester) async {
    await tester.pumpWidget(const ProviderScope(child: CashCompassApp()));
    await tester.pumpAndSettle();
    expect(find.text(DateFormat.Md('en').format(DateTime.now())), findsOneWidget);
    expect(find.text('Stats'), findsOneWidget);
    expect(find.text('Accounts'), findsOneWidget);
    expect(find.text('More'), findsOneWidget);
    await tester.tap(find.text('More'));
    await tester.pumpAndSettle();
    expect(find.text('Settings'), findsOneWidget);
  });
}
