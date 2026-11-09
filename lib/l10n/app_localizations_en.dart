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

  @override
  String get typeIncome => 'Income';

  @override
  String get typeExpense => 'Expense';

  @override
  String get typeTransfer => 'Transfer';

  @override
  String get newTransaction => 'New transaction';

  @override
  String get editTransaction => 'Edit transaction';

  @override
  String get amount => 'Amount';

  @override
  String get date => 'Date';

  @override
  String get category => 'Category';

  @override
  String get account => 'Account';

  @override
  String get fromAccount => 'From';

  @override
  String get toAccount => 'To';

  @override
  String get swapAccounts => 'Swap accounts';

  @override
  String get fee => 'Fee (optional)';

  @override
  String get feeHelper =>
      'Charged to the From account, as part of the transfer';

  @override
  String get note => 'Note';

  @override
  String get selectCategory => 'Select category';

  @override
  String get selectAccount => 'Select account';

  @override
  String get noCategory => 'No category';

  @override
  String get tags => 'Tags';

  @override
  String get addTag => 'Tag';

  @override
  String get newTagName => 'New tag';

  @override
  String get tagsTitle => 'Choose tags';

  @override
  String get descriptionHint => 'Description';

  @override
  String get moreDetails => 'More details';

  @override
  String get attachPhoto => 'Attach photo';

  @override
  String get takePhoto => 'Take photo';

  @override
  String get chooseFromLibrary => 'Choose from library';

  @override
  String get removePhoto => 'Remove photo';

  @override
  String get repeatInstall => 'Repeat / Installment';

  @override
  String get repeatNone => 'Does not repeat';

  @override
  String get repeatOption => 'Repeat';

  @override
  String get installmentOption => 'Installment';

  @override
  String get frequency => 'How often';

  @override
  String get frequencyDaily => 'Daily';

  @override
  String get frequencyWeekly => 'Weekly';

  @override
  String get frequencyMonthly => 'Monthly';

  @override
  String get frequencyYearly => 'Yearly';

  @override
  String get installmentsCount => 'Number of payments (including this one)';

  @override
  String get repeatLocked =>
      'This transaction already repeats. Manage repeats in Settings.';

  @override
  String get copy => 'Copy';

  @override
  String get bookmark => 'Bookmark';

  @override
  String get removeBookmark => 'Remove bookmark';

  @override
  String get deleteTxTitle => 'Delete transaction?';

  @override
  String get deleteTxBody => 'This can\'t be undone.';

  @override
  String get sameAccountError => 'Choose two different accounts';

  @override
  String get amountRequired => 'Enter an amount greater than zero';

  @override
  String get accountRequired => 'Choose an account';

  @override
  String get noAccountsYet =>
      'Add an account first, then come back to record a transaction.';

  @override
  String get noTransactionsHint => 'No transactions yet. Tap + to add one.';

  @override
  String get transferLabel => 'Transfer';

  @override
  String get transactionSaved => 'Saved';

  @override
  String get suggestionsFrom => 'Recent notes';

  @override
  String repeatSummaryRepeat(String frequency) {
    return 'Repeats $frequency';
  }

  @override
  String repeatSummaryInstallment(int count, String frequency) {
    return '$count payments, $frequency';
  }

  @override
  String photosCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count photos',
      one: '1 photo',
    );
    return '$_temp0';
  }

  @override
  String get searchTitle => 'Search';

  @override
  String get searchHint => 'Search notes, categories, accounts…';

  @override
  String get searchPrompt => 'Type to search all your transactions';

  @override
  String get noMatches => 'No matches';

  @override
  String get bookmarksTitle => 'Bookmarks';

  @override
  String get noBookmarks =>
      'No bookmarked transactions yet. Open one and tap the star.';

  @override
  String get filterTitle => 'Filter';

  @override
  String get filterApply => 'Apply';

  @override
  String get filterReset => 'Reset';

  @override
  String get filterAll => 'All';

  @override
  String get filterHint => 'Choose what to include in the Trans views';

  @override
  String get filterAccount => 'Account';

  @override
  String get transferInLabel => 'Transfer in';

  @override
  String get transferOutLabel => 'Transfer out';

  @override
  String get filterActive => 'Filter is on';

  @override
  String get noTransactionsPeriod => 'No transactions in this period.';

  @override
  String get noTransactionsDay => 'Nothing recorded on this day.';

  @override
  String get summaryByGroup => 'Expenses by account group';

  @override
  String get summaryNoExpenses => 'No expenses in this period.';

  @override
  String get budgetTitle => 'Budget';

  @override
  String get budgetTotal => 'Total budget';

  @override
  String get budgetSpent => 'Spent';

  @override
  String get budgetRemaining => 'Remaining';

  @override
  String get budgetOver => 'Over budget';

  @override
  String get budgetNone => 'No budget set yet. Tap Budget Setting to add one.';

  @override
  String get budgetToday => 'Today';

  @override
  String get budgetPace => 'Spending is ahead of the calendar';

  @override
  String get descriptionSearchHint => 'Search descriptions';

  @override
  String get noDescriptions =>
      'No transactions with a description in this period.';

  @override
  String get goToThisMonth => 'Go to this month';

  @override
  String get goToThisYear => 'Go to this year';

  @override
  String get previousPeriod => 'Previous';

  @override
  String get nextPeriod => 'Next';

  @override
  String get closeLabel => 'Close';

  @override
  String get netLabel => 'Net';

  @override
  String feeNote(String amount) {
    return 'Fee $amount';
  }

  @override
  String selectedOfTotal(int selected, int total) {
    return '$selected of $total';
  }

  @override
  String transactionsCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count transactions',
      one: '1 transaction',
    );
    return '$_temp0';
  }

  @override
  String savingsRate(int percent) {
    return 'Savings rate $percent%';
  }

  @override
  String highestSpendingMonth(String month) {
    return 'Highest spending: $month';
  }

  @override
  String topCategoryChip(String category, String amount) {
    return 'Top: $category $amount';
  }

  @override
  String get transferFees => 'Transfer fees';

  @override
  String get exportExcel => 'Export data to Excel';

  @override
  String get exportTitle => 'Export transactions';

  @override
  String get exportAllTime => 'All time';

  @override
  String get exportFilterNote =>
      'A filter is on, so only the matching transactions are exported.';

  @override
  String get exportNothing =>
      'There are no transactions to export for this choice.';

  @override
  String get exportFormatXlsx => 'Excel (.xlsx)';

  @override
  String get exportFormatCsv => 'CSV (.csv)';

  @override
  String get exportFailed => 'Couldn\'t create the file. Please try again.';

  @override
  String get colType => 'Type';

  @override
  String get colSubcategory => 'Subcategory';

  @override
  String get colToAccount => 'To account';

  @override
  String get colAmount => 'Amount';

  @override
  String get colFee => 'Fee';

  @override
  String get colBookmarked => 'Bookmarked';

  @override
  String get exportYes => 'Yes';

  @override
  String get exportSheetName => 'Transactions';

  @override
  String get periodWeek => 'Week';

  @override
  String get periodMonth => 'Month';

  @override
  String get periodQuarter => 'Quarter';

  @override
  String get periodYear => 'Year';

  @override
  String get budgetSetting => 'Budget Setting';

  @override
  String get budgetRemainingMonthly => 'Remaining (monthly)';

  @override
  String get budgetByCategory => 'By category';

  @override
  String get budgetNotBudgeted => 'Not budgeted';

  @override
  String get sortAmount => 'Amount';

  @override
  String get sortCount => 'Count';

  @override
  String get sortName => 'Name';

  @override
  String get sortReverse => 'Reverse order';

  @override
  String get noNote => '(no note)';

  @override
  String get budgetNotSetShort => 'No budget set';

  @override
  String get overallBudget => 'Overall monthly budget';

  @override
  String get categoryBudgets => 'Category budgets (monthly)';

  @override
  String get budgetHelp =>
      'Leave a field empty for no budget. A category budget also covers its subcategories. With no overall budget, the category budgets add up to the total.';

  @override
  String get budgetSaved => 'Budget saved';

  @override
  String get statsFiltersIgnored =>
      'Stats always include every transaction, whatever the Trans filter says.';

  @override
  String quarterLabel(int quarter, int year) {
    return 'Q$quarter $year';
  }

  @override
  String periodRange(String start, String end) {
    return '$start – $end';
  }

  @override
  String budgetOfBudget(String spent, String budget) {
    return '$spent of $budget';
  }
}
