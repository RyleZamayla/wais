// ignore: unused_import
import 'package:intl/intl.dart' as intl;
import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for English (`en`).
class AppLocalizationsEn extends AppLocalizations {
  AppLocalizationsEn([String locale = 'en']) : super(locale);

  @override
  String get appName => 'CashCompass';

  @override
  String get tabStats => 'Stats';

  @override
  String get tabAccounts => 'Accounts';

  @override
  String get tabMore => 'More';

  @override
  String get transTitle => 'Trans.';

  @override
  String get income => 'Income';

  @override
  String get expense => 'Exp.';

  @override
  String get total => 'Total';

  @override
  String get tabDaily => 'Daily';

  @override
  String get tabCalendar => 'Calendar';

  @override
  String get tabMonthly => 'Monthly';

  @override
  String get tabSummary => 'Summary';

  @override
  String get tabDescription => 'Description';

  @override
  String get comingInPhase => 'Coming in a later phase';

  @override
  String get settingsTitle => 'Settings';

  @override
  String get myFeatures => 'My Features';

  @override
  String get seedData => 'Load sample data (debug)';

  @override
  String get seedDone => 'Sample data loaded';

  @override
  String get assets => 'Assets';

  @override
  String get liabilities => 'Liabilities';

  @override
  String get balancePayable => 'Balance payable';

  @override
  String get outstandingBalance => 'Outstanding';

  @override
  String get owed => 'Owed';

  @override
  String get done => 'Done';

  @override
  String get add => 'Add';

  @override
  String get save => 'Save';

  @override
  String get cancel => 'Cancel';

  @override
  String get delete => 'Delete';

  @override
  String get edit => 'Edit';

  @override
  String get group => 'Group';

  @override
  String get name => 'Name';

  @override
  String get openingBalance => 'Opening balance';

  @override
  String get amountOwed => 'Amount owed';

  @override
  String get description => 'Description';

  @override
  String get includeInTotals => 'Include in totals';

  @override
  String get hiddenAccount => 'Hidden';

  @override
  String get showAccount => 'Show';

  @override
  String get hideAccount => 'Hide';

  @override
  String get statementDay => 'Statement day';

  @override
  String get paymentDueDay => 'Payment due day';

  @override
  String get creditLimit => 'Credit limit';

  @override
  String get notSet => 'Not set';

  @override
  String get dueToday => 'Due today';

  @override
  String get noPaymentDue => 'Nothing due';

  @override
  String get addAccount => 'Add account';

  @override
  String get editAccount => 'Edit account';

  @override
  String get accountsSetting => 'Accounts Setting';

  @override
  String get accountGroups => 'Account groups';

  @override
  String get addGroup => 'Add group';

  @override
  String get renameGroup => 'Rename group';

  @override
  String get groupType => 'Type';

  @override
  String get kindAsset => 'Cash / bank / wallet';

  @override
  String get kindCard => 'Credit card';

  @override
  String get groupNotEmpty =>
      'Move or delete the accounts in this group first.';

  @override
  String get incomeCategorySetting => 'Income Category Setting';

  @override
  String get expenseCategorySetting => 'Expenses Category Setting';

  @override
  String get addCategory => 'Add category';

  @override
  String get addSubcategory => 'Add subcategory';

  @override
  String get editCategory => 'Edit category';

  @override
  String get color => 'Colour';

  @override
  String get icon => 'Icon';

  @override
  String get nameRequired => 'Please enter a name';

  @override
  String get invalidAmount => 'Enter a valid amount';

  @override
  String get noTransactions => 'No transactions yet';

  @override
  String get noAccounts => 'No accounts yet. Tap + to add one.';

  @override
  String get openingBalanceRow => 'Opening balance';

  @override
  String get uncategorised => 'Uncategorised';

  @override
  String get deleteAccountTitle => 'Delete account?';

  @override
  String get deleteCategoryTitle => 'Delete category?';

  @override
  String get categoryHasSubs => 'Its subcategories will be deleted too.';

  @override
  String get currentBalance => 'Current balance';

  @override
  String get statement => 'Statement';

  @override
  String get creditUsed => 'Limit used';

  @override
  String dueInDays(int n) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: 'Due in $n days',
      one: 'Due tomorrow',
    );
    return '$_temp0';
  }

  @override
  String overdueDays(int n) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: 'Overdue by $n days',
      one: 'Overdue by 1 day',
    );
    return '$_temp0';
  }

  @override
  String dayOfMonth(int day) {
    return 'Day $day';
  }

  @override
  String percentUsed(int percent) {
    return '$percent% used';
  }

  @override
  String deleteAccountBody(String name, int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count transactions',
      one: '1 transaction',
      zero: 'no transactions',
    );
    return '“$name” will be deleted together with its $_temp0. This can\'t be undone.';
  }

  @override
  String deleteCategoryBody(String name, int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count transactions will become uncategorised.',
      one: '1 transaction will become uncategorised.',
      zero: 'No transactions use it.',
    );
    return '“$name” will be removed. $_temp0';
  }

  @override
  String transferTo(String name) {
    return 'Transfer to $name';
  }

  @override
  String transferFrom(String name) {
    return 'Transfer from $name';
  }

  @override
  String get newGroup => 'New group…';
}
