// ignore: unused_import
import 'package:intl/intl.dart' as intl;
import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for English (`en`).
class AppLocalizationsEn extends AppLocalizations {
  AppLocalizationsEn([String locale = 'en']) : super(locale);

  @override
  String get appName => 'WAIS';

  @override
  String get tabStats => 'Insights';

  @override
  String get tabAccounts => 'Accounts';

  @override
  String get tabMore => 'More';

  @override
  String get transTitle => 'Journal';

  @override
  String get income => 'Income';

  @override
  String get expense => 'Exp.';

  @override
  String get total => 'Total';

  @override
  String get tabDaily => 'Days';

  @override
  String get tabCalendar => 'Calendar';

  @override
  String get tabMonthly => 'Months';

  @override
  String get tabSummary => 'Overview';

  @override
  String get settingsTitle => 'Settings';

  @override
  String get seedData => 'Load sample data (debug)';

  @override
  String get seedDone => 'Sample data loaded';

  @override
  String get assets => 'Assets';

  @override
  String get liabilities => 'Owed';

  @override
  String get balancePayable => 'Statement balance';

  @override
  String get outstandingBalance => 'Total owed';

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
  String get accountsSetting => 'Manage accounts';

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
  String get incomeCategorySetting => 'Income categories';

  @override
  String get expenseCategorySetting => 'Expense categories';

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
  String get repeatOnDate => 'Same date';

  @override
  String get repeatOnWeekday => 'Same weekday';

  @override
  String get repeatOnSameWeekday => 'Same weekday';

  @override
  String get repeatOnOtherWeekday => 'Pick a weekday';

  @override
  String get repeatOnDateHint => 'Follows the date of this transaction.';

  @override
  String get repeatOnWeekdayHint =>
      'Handy when a payee does not take payments on weekends.';

  @override
  String get ordinalFirst => 'First';

  @override
  String get ordinalSecond => 'Second';

  @override
  String get ordinalThird => 'Third';

  @override
  String get ordinalFourth => 'Fourth';

  @override
  String get ordinalLast => 'Last';

  @override
  String get weekdayWhich => 'Which one';

  @override
  String get weekdayDay => 'Day';

  @override
  String repeatWhenWeekly(String weekday) {
    return 'Repeats every $weekday';
  }

  @override
  String repeatWhenMonthly(String ordinal, String weekday) {
    return 'Repeats on the $ordinal $weekday of each month';
  }

  @override
  String repeatWhenYearly(String ordinal, String weekday) {
    return 'Repeats on the $ordinal $weekday of the month each year';
  }

  @override
  String repeatSummaryInstallmentWhen(int count, String when) {
    return '$count payments. $when';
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
  String get budgetNone => 'No budget set yet. Open Budgets to add one.';

  @override
  String get budgetToday => 'Today';

  @override
  String get budgetPace => 'Spending is ahead of the calendar';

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
  String get exportExcel => 'Export to a spreadsheet';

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
  String get periodCustom => 'Custom';

  @override
  String get customFrom => 'From';

  @override
  String get customTo => 'To';

  @override
  String get budgetSetting => 'Budgets';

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
      'Leave a field empty for no budget. A category budget also covers its subcategories, so budgets are set on main categories only. With no overall budget, the category budgets add up to the total.';

  @override
  String budgetCovers(String names) {
    return 'Includes $names';
  }

  @override
  String get budgetNoCategories =>
      'No expense categories yet. Add one to give it a budget.';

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

  @override
  String get sectionTrans => 'Journal';

  @override
  String get sectionCategoryAccounts => 'Categories and accounts';

  @override
  String get sectionSettings => 'App';

  @override
  String get transactionSettings => 'Periods and weeks';

  @override
  String get repeatSetting => 'Recurring';

  @override
  String get copyPasteSettings => 'Duplicating';

  @override
  String get tagSettings => 'Tags';

  @override
  String get backupTitle => 'Backup';

  @override
  String get passcodeTitle => 'Passcode';

  @override
  String get mainCurrency => 'Main currency';

  @override
  String get alarmSetting => 'Reminder';

  @override
  String get styleSetting => 'Style';

  @override
  String get languageSetting => 'Language';

  @override
  String get on => 'On';

  @override
  String get off => 'Off';

  @override
  String get none => 'None';

  @override
  String get mainCurrencyNote =>
      'Only the symbol changes. Amounts you have already recorded are not converted.';

  @override
  String get rateInvalid => 'Enter a rate above zero';

  @override
  String oneEquals(String from) {
    return '1 $from =';
  }

  @override
  String currencyOption(String name, String symbol) {
    return '$name ($symbol)';
  }

  @override
  String get monthStartsOn => 'Month starts on day';

  @override
  String get monthStartHelp =>
      'For example, set 25 if your pay cycle runs from the 25th. A month with fewer days ends on its last day.';

  @override
  String get weekStartsOn => 'Week starts on';

  @override
  String get sunday => 'Sunday';

  @override
  String get monday => 'Monday';

  @override
  String get periodPreview => 'This month runs';

  @override
  String dayNumber(int day) {
    return 'Day $day';
  }

  @override
  String get repeatEmpty =>
      'No repeating transactions yet. Choose Repeat / Installment when you record one.';

  @override
  String get repeatPaused => 'Paused';

  @override
  String get repeatFinished => 'Completed';

  @override
  String get deleteRepeatTitle => 'Delete this repeat?';

  @override
  String get deleteRepeatBody =>
      'No new transactions will be made. The ones it already made stay.';

  @override
  String get copyIntro =>
      'Choose what is filled in when you copy a transaction. The date is always today, and photos are never copied.';

  @override
  String get copyAmount => 'Amount';

  @override
  String get copyCategory => 'Category';

  @override
  String get copyNote => 'Note';

  @override
  String get copyTags => 'Tags';

  @override
  String get addTagTitle => 'Add tag';

  @override
  String get renameTag => 'Rename tag';

  @override
  String get tagsEmpty =>
      'No tags yet. Add tags when you record a transaction, or tap + here.';

  @override
  String get deleteTagTitle => 'Delete tag?';

  @override
  String repeatNext(String date) {
    return 'Next: $date';
  }

  @override
  String repeatProgress(int done, int total) {
    return '$done of $total payments';
  }

  @override
  String deleteTagBody(String name, int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count transactions',
      one: '1 transaction',
      zero: 'no transactions',
    );
    return '“$name” will be deleted and taken off $_temp0.';
  }

  @override
  String get backupExport => 'Export backup';

  @override
  String get backupExportHint =>
      'Saves your data and photos in one file to keep, or to move to another phone.';

  @override
  String get backupImport => 'Import backup';

  @override
  String get backupImportHint =>
      'Replaces everything in the app with the contents of a backup file.';

  @override
  String get backupReset => 'Reset everything';

  @override
  String get backupResetHint =>
      'Deletes all your data and settings and starts fresh.';

  @override
  String get importConfirmTitle => 'Replace all data?';

  @override
  String get resetConfirmTitle => 'Reset everything?';

  @override
  String get resetConfirmBody =>
      'All accounts, transactions, photos and settings will be permanently deleted. This cannot be undone. Type RESET to confirm.';

  @override
  String get resetWord => 'RESET';

  @override
  String get backupRestored => 'Backup restored';

  @override
  String get resetDone => 'Everything was reset';

  @override
  String get backupShareFailed =>
      'Couldn\'t create the backup. Please try again.';

  @override
  String get backupNotABackup => 'That file isn\'t a WAIS backup.';

  @override
  String get backupDamaged => 'That backup file is damaged and can\'t be used.';

  @override
  String get backupTooNew =>
      'That backup was made by a newer version of the app. Update the app and try again.';

  @override
  String get backupTooLarge => 'That file is too large to be a backup.';

  @override
  String get backupFailed => 'Something went wrong. Nothing was changed.';

  @override
  String get replaceAction => 'Replace';

  @override
  String importConfirmBody(String date, int photos) {
    String _temp0 = intl.Intl.pluralLogic(
      photos,
      locale: localeName,
      other: '$photos photos',
      one: '1 photo',
      zero: 'no photos',
    );
    return 'This backup was made on $date and has $_temp0. Everything currently in the app will be replaced.';
  }

  @override
  String get enterPasscode => 'Enter passcode';

  @override
  String get newPasscode => 'Enter a new passcode';

  @override
  String get confirmPasscode => 'Enter it again to confirm';

  @override
  String get currentPasscode => 'Enter your current passcode';

  @override
  String get passcodeWrong => 'Wrong passcode';

  @override
  String get passcodeMismatch => 'The passcodes didn\'t match. Try again.';

  @override
  String get passcodeOn => 'Turn on passcode';

  @override
  String get passcodeOff => 'Turn off passcode';

  @override
  String get changePasscode => 'Change passcode';

  @override
  String get useBiometrics => 'Unlock with Face ID / Touch ID';

  @override
  String get biometricReason => 'Unlock WAIS';

  @override
  String get biometricsUnavailable => 'Not available on this device';

  @override
  String get passcodeIntro =>
      'Ask for a passcode when you open the app or come back to it. The passcode is 4 digits and is kept only on this device.';

  @override
  String get passcodeBackspace => 'Delete';

  @override
  String get useBiometricButton => 'Use Face ID / Touch ID';

  @override
  String get passcodeSetDone => 'Passcode turned on';

  @override
  String get passcodeOffDone => 'Passcode turned off';

  @override
  String get passcodeChangedDone => 'Passcode changed';

  @override
  String passcodeWait(int seconds) {
    return 'Too many attempts. Try again in ${seconds}s.';
  }

  @override
  String get alarmIntro =>
      'Get a notification every day to remind you to record your income and expenses. If you have already logged something that day, it stays quiet.';

  @override
  String get reminderEnable => 'Daily reminder';

  @override
  String get reminderTime => 'Reminder time';

  @override
  String get reminderDenied =>
      'Notifications are turned off for WAIS. Turn them on in your phone\'s Settings to get reminders.';

  @override
  String get reminderTitle => 'Time to log your spending';

  @override
  String get reminderBody =>
      'Add today\'s income and expenses to stay on track.';

  @override
  String get styleIntro =>
      'Choose the accent colour used for buttons, highlights and the selected tab.';

  @override
  String get themeLabel => 'Appearance';

  @override
  String get themeDark => 'Dark';

  @override
  String get themeLight => 'Light';

  @override
  String get themeSystem => 'Auto';

  @override
  String get systemDefault => 'Same as the phone';

  @override
  String get languageIntro =>
      'English is the only language for now. More will be added over time.';

  @override
  String get languageName_en => 'English';

  @override
  String get accentTeal => 'Teal';

  @override
  String get accentIndigo => 'Indigo';

  @override
  String get accentViolet => 'Violet';

  @override
  String get accentPink => 'Pink';

  @override
  String get accentAmber => 'Amber';

  @override
  String get accentSky => 'Sky';

  @override
  String get aboutTitle => 'About WAIS';

  @override
  String get aboutTagline => 'Write it down. Be wais.';

  @override
  String get aboutIntro =>
      'Wais is Filipino for savvy with money. This app helps by keeping your records straight.';

  @override
  String get partWallet => 'Wallet';

  @override
  String get partWalletBody =>
      'The cash in your pocket. Add a Cash account and its balance is always in hand.';

  @override
  String get partAccounts => 'Accounts';

  @override
  String get partAccountsBody =>
      'Banks, e-wallets, savings and cards, each with its own balance.';

  @override
  String get partIncome => 'Income';

  @override
  String get partIncomeBody => 'Money coming in: pay, gifts, dividends.';

  @override
  String get partSpending => 'Spending';

  @override
  String get partSpendingBody =>
      'Money going out, transfer fees included, measured against your budgets.';

  @override
  String get aboutPrivate => 'Everything you record stays on this phone.';

  @override
  String get aboutSetting => 'About WAIS';

  @override
  String get privacySetting => 'Privacy policy';

  @override
  String get privacySettingSubtitle => 'What WAIS keeps, and where it stays';

  @override
  String get privacyTitle => 'Privacy policy';

  @override
  String get privacyEffective => 'Effective 30 November 2026';

  @override
  String get privacySummary =>
      'WAIS keeps everything you enter on this phone. There are no accounts and no servers, and nothing is collected, sold or shared. Data leaves only when you export or back up, and for one optional exchange-rate lookup that sends two currency codes and a date.';

  @override
  String get privacyHandlesTitle => 'What WAIS keeps';

  @override
  String get privacyHandlesBody =>
      'Everything is stored on this phone and is never sent to us:\n• Your accounts, transactions, budgets, goals and event budgets\n• Your settings, such as currency, language and reminder times\n• Your passcode, kept in the phone\'s secure storage\n• Photos or files you choose to attach or restore\n\nWAIS never asks for your name, email, phone number, location or contacts.';

  @override
  String get privacyOnlineTitle => 'The one online lookup';

  @override
  String get privacyOnlineBody =>
      'When you record a transaction in a currency other than your main one, WAIS can fetch that day\'s exchange rate from Frankfurter (frankfurter.dev), which publishes European Central Bank rates. Only the two currency codes and the date are sent, never amounts, records or anything that identifies you. Like any internet request, the service can see your IP address. If it fails, you type the rate yourself.';

  @override
  String get privacyNeverTitle => 'What WAIS never does';

  @override
  String get privacyNeverBody =>
      '• No advertising, analytics, crash reporting or tracking\n• No selling, renting or sharing your data\n• No connection to your bank\n• No payment details: WAIS is a paid app, and Google Play handles your one-time purchase. There are no in-app purchases or subscriptions.';

  @override
  String get privacyPermissionsTitle => 'Permissions';

  @override
  String get privacyPermissionsBody =>
      '• Biometrics: optional unlock. Android does the check and WAIS only learns yes or no.\n• Notifications and restart: your reminders, scheduled on the phone.\n• Camera or photos: only the picture you choose to attach.\n• Files and sharing: only when you restore, export or share, to a place you pick.\n• Internet: only for the exchange-rate lookup.\n• Widgets: show figures from your phone. Anyone who can see your home screen can see them.';

  @override
  String get privacyBackupsTitle => 'Backups and exports';

  @override
  String get privacyBackupsBody =>
      'Backup and export files are not encrypted, so anyone with the file can read it. Once you send one to email, cloud storage or another app, that place\'s own policy applies and WAIS has no access. Android\'s own device backup may also copy app data to your Google account, depending on your phone\'s settings.';

  @override
  String get privacyDeleteTitle => 'Keeping and deleting your data';

  @override
  String get privacyDeleteBody =>
      'You decide how long data is kept. Delete records in the app, or clear WAIS\'s storage or uninstall it in Android settings to remove everything. Files you exported and any Google backup copies are separate and are yours to delete.';

  @override
  String get privacyChildrenTitle => 'Children';

  @override
  String get privacyChildrenBody =>
      'WAIS is a general finance tool, not aimed at children under 13, and it collects no data from anyone.';

  @override
  String get privacyChangesTitle => 'Changes';

  @override
  String get privacyChangesBody =>
      'If WAIS changes in a way that affects your privacy, this policy and its date will be updated first.';

  @override
  String get privacyContactTitle => 'Contact';

  @override
  String get privacyContactBody =>
      'Published by RLX Forge. Questions: rylezamayla@rlx-dev.com';

  @override
  String get backupNotEncrypted =>
      'Backup files are not encrypted. Anyone who has the file can read your records, so keep it somewhere safe.';

  @override
  String get statsBreakdown => 'Chart';

  @override
  String get statsNotes => 'Notes';

  @override
  String get netWorth => 'Net worth';

  @override
  String get sortBy => 'Sort by';

  @override
  String get sortHighFirst => 'Highest first';

  @override
  String get sortLowFirst => 'Lowest first';

  @override
  String get sortAToZ => 'A–Z';

  @override
  String get sortZToA => 'Z–A';

  @override
  String get eventsTitle => 'Event budgets';

  @override
  String get eventsHelp =>
      'Plan a one-off event, like a birthday, wedding or trip, and set aside a budget for it. This is separate from your monthly budget.';

  @override
  String get eventsEmpty => 'No events yet';

  @override
  String get eventsUpcoming => 'Upcoming and ongoing';

  @override
  String get eventsPast => 'Past';

  @override
  String get eventsFinished => 'Finished';

  @override
  String get eventMarkFinished => 'Mark as finished';

  @override
  String get eventReopen => 'Reopen event';

  @override
  String get eventFinishedBadge => 'Finished';

  @override
  String get eventMarkedFinished =>
      'Marked as finished. It no longer shows when you pick an event.';

  @override
  String get eventReopened => 'Event reopened';

  @override
  String get newEvent => 'New event';

  @override
  String get editEvent => 'Edit event';

  @override
  String get eventName => 'Event name';

  @override
  String get eventNameRequired => 'Give the event a name';

  @override
  String get eventNameTaken => 'You already have an event with this name';

  @override
  String get eventDates => 'Dates';

  @override
  String eventDateRange(String start, String end) {
    return '$start – $end';
  }

  @override
  String eventOnDays(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count days',
      one: '1 day',
    );
    return '$_temp0';
  }

  @override
  String get eventColor => 'Colour';

  @override
  String get eventExcludeMonthly => 'Leave out of monthly budget';

  @override
  String get eventExcludeMonthlyHelp =>
      'Spending linked to this event will not count against your monthly budget in Insights. It still shows in the Journal and your accounts.';

  @override
  String get eventBudget => 'Budget';

  @override
  String get eventSpent => 'Spent';

  @override
  String eventSpentOfBudget(String spent, String budget) {
    return '$spent of $budget';
  }

  @override
  String get eventBudgetItems => 'What to budget for';

  @override
  String get eventAddItem => 'Add budget item';

  @override
  String get eventEditItem => 'Edit budget item';

  @override
  String get eventItemAmount => 'Budget';

  @override
  String get eventNoItems =>
      'No budget items yet. Add what you plan to spend on, like venue, food or gifts.';

  @override
  String get eventNoTransactions => 'Nothing spent on this event yet';

  @override
  String get eventAddExpense => 'Add expense';

  @override
  String get eventExcludedBadge => 'Not in monthly budget';

  @override
  String get eventDeleteItemTitle => 'Delete this budget item?';

  @override
  String get eventDeleteItemBody =>
      'Spending already linked to it stays on the event, without an item.';

  @override
  String get eventDeleteTitle => 'Delete event';

  @override
  String eventDeleteChoose(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count transactions',
      one: '1 transaction',
      zero: 'spending',
    );
    return 'What should happen to the $_temp0 linked to this event?';
  }

  @override
  String get eventDeleteKeep => 'Delete event only';

  @override
  String get eventDeleteKeepHelp =>
      'The transactions stay in your Journal, no longer linked to an event.';

  @override
  String get eventDeleteAll => 'Delete event and its transactions';

  @override
  String get eventDeleteAllHelp =>
      'Removes the event and every transaction linked to it. This cannot be undone.';

  @override
  String get eventDeleteTxsOnly => 'Delete its transactions only';

  @override
  String get eventDeleteTxsOnlyHelp =>
      'Keeps the event and its budget items, and removes the transactions.';

  @override
  String get eventConfirmDeleteAllTitle => 'Delete event and its transactions?';

  @override
  String get eventConfirmDeleteTxsTitle => 'Delete its transactions?';

  @override
  String eventConfirmBody(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count transactions will be deleted for good.',
      one: '1 transaction will be deleted for good.',
      zero: 'No transactions are linked, so only the event is affected.',
    );
    return '$_temp0';
  }

  @override
  String get eventDeleted => 'Event deleted';

  @override
  String eventTransactionsDeleted(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count transactions deleted',
      one: '1 transaction deleted',
    );
    return '$_temp0';
  }

  @override
  String get eventField => 'Event';

  @override
  String get eventFieldNone => 'Not part of an event';

  @override
  String get eventPickTitle => 'Choose an event';

  @override
  String get eventPickNone => 'No event';

  @override
  String get eventPickEmpty =>
      'No events yet. Create one from More or the Calendar.';

  @override
  String get eventsOnCalendar => 'Events this month';

  @override
  String get eventsOnCalendarNone => 'No events this month';

  @override
  String get eventsOnDay => 'Events';

  @override
  String get eventItemCategory => 'Category';

  @override
  String get eventItemCategoryHelp =>
      'Spending in this category on the event counts here automatically.';

  @override
  String get eventItemCategoryRequired => 'Choose a category';

  @override
  String get eventItemCategoryTaken =>
      'This category already has a budget item';

  @override
  String get eventItemCategoryPick => 'Choose a category';

  @override
  String get categoryPickHint =>
      'Pick a main category, or one of the subcategories under it.';

  @override
  String categorySubCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count subcategories',
      one: '1 subcategory',
    );
    return '$_temp0';
  }

  @override
  String get eventCountedBadge => 'Counts in monthly budget';

  @override
  String budgetEventsLeftOut(String amount) {
    return '$amount on events is left out of this month';
  }

  @override
  String get budgetTypeMonthly => 'Monthly';

  @override
  String get budgetTypeEvents => 'Events';

  @override
  String get budgetEventsSummary => 'Planned events this month';

  @override
  String get budgetEventsEmpty =>
      'No events this month. Plan a birthday, wedding or trip and give it its own budget.';

  @override
  String budgetEventsTotal(String spent, String budget) {
    return '$spent spent of $budget planned';
  }

  @override
  String get budgetEventsHint =>
      'Each event has its own budget. It either counts in your monthly budget or is left out. Change that from the event.';

  @override
  String get eventBudgetAndSpending => 'Budget and spending';

  @override
  String get eventUncategorized => 'Uncategorized';

  @override
  String get eventNoBudgetSet => 'No budget set';

  @override
  String get fxCurrencyTitle => 'Currency of this transaction';

  @override
  String fxMainSuffix(String code) {
    return '$code (main)';
  }

  @override
  String fxRateOnDate(String date) {
    return 'Rate for $date';
  }

  @override
  String fxRateNearest(String date) {
    return 'Rate from $date, the closest day with a published rate';
  }

  @override
  String get fxLookingUp => 'Looking up the rate…';

  @override
  String get fxLookupFailed => 'Couldn\'t look up the rate. Enter it yourself.';

  @override
  String fxRemembered(String currency, String date) {
    return 'Your last rate for $currency, from $date';
  }

  @override
  String get fxEnteredByYou => 'Rate entered by you';

  @override
  String get fxRefreshRate => 'Look up the rate for this date';

  @override
  String fxCountsAs(String amount) {
    return 'Counts as $amount';
  }

  @override
  String get fxRateRequired => 'Enter the exchange rate';

  @override
  String fxTileNote(String amount, String rate) {
    return '$amount at $rate';
  }

  @override
  String get fxSaveHint =>
      'Budgets and totals use the converted amount, fixed at this rate.';

  @override
  String get goalsTitle => 'Savings goals';

  @override
  String get goalsHelp =>
      'Set money aside for something you want. Goals don\'t change your account balances.';

  @override
  String get goalsEmpty => 'No goals yet. Tap + to start one.';

  @override
  String goalsCount(int n) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: '$n goals',
      one: '1 goal',
      zero: 'None yet',
    );
    return '$_temp0';
  }

  @override
  String get newGoal => 'New goal';

  @override
  String get editGoal => 'Edit goal';

  @override
  String get goalName => 'Goal name';

  @override
  String get goalNameRequired => 'Please name your goal';

  @override
  String get goalTarget => 'Target amount';

  @override
  String get goalTargetRequired => 'Enter an amount above zero';

  @override
  String get goalTargetDate => 'Target date (optional)';

  @override
  String get goalNoDate => 'No date';

  @override
  String get goalRemoveDate => 'Remove date';

  @override
  String goalSavedOf(String saved, String target) {
    return '$saved of $target';
  }

  @override
  String get goalReached => 'Goal reached';

  @override
  String goalRemaining(String amount) {
    return '$amount to go';
  }

  @override
  String goalEstimate(String date) {
    return 'At this pace: $date';
  }

  @override
  String goalNeededPerMonth(String amount) {
    return '$amount a month gets you there on time';
  }

  @override
  String goalDaysLeft(int n) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: '$n days left',
      one: '1 day left',
      zero: 'Due today',
    );
    return '$_temp0';
  }

  @override
  String get goalPastDue => 'Past its date';

  @override
  String get goalAddMoney => 'Add money';

  @override
  String get goalTakeOut => 'Take out';

  @override
  String get goalTakeOutTooMuch => 'You can\'t take out more than is saved';

  @override
  String get goalLinkedAccount => 'Linked account (optional)';

  @override
  String get goalNoAccount => 'None, I add money myself';

  @override
  String get goalLinkHelp =>
      'Progress follows this account\'s balance, so there is nothing to add by hand.';

  @override
  String get goalRemoveAccount => 'Unlink account';

  @override
  String goalLinkedTo(Object account) {
    return 'Follows the balance of $account';
  }

  @override
  String get goalHistory => 'History';

  @override
  String get goalHistoryEmpty => 'Nothing added yet';

  @override
  String get goalNote => 'Note (optional)';

  @override
  String get deleteGoal => 'Delete goal';

  @override
  String deleteGoalBody(String name) {
    return '“$name” and its history will be deleted. This can\'t be undone.';
  }

  @override
  String streakDays(int n) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: '$n-day streak',
      one: '1-day streak',
    );
    return '$_temp0';
  }

  @override
  String get streakStart => 'Start a streak';

  @override
  String get streakStartHelp => 'Log today\'s spending, or mark a quiet day.';

  @override
  String get streakKeepHelp => 'Log something today to keep it going.';

  @override
  String streakDoneHelp(int best) {
    return 'Today is logged. Best: $best';
  }

  @override
  String get streakNothingToLog => 'Nothing to log today';

  @override
  String get streakRestMarked => 'Marked as a day with nothing to log';

  @override
  String get undo => 'Undo';

  @override
  String get recapTitle => 'Last week';

  @override
  String recapDates(String start, String end) {
    return '$start – $end';
  }

  @override
  String recapSpent(String amount) {
    return 'You spent $amount';
  }

  @override
  String recapMore(int percent) {
    return '$percent% more than the week before';
  }

  @override
  String recapLess(int percent) {
    return '$percent% less than the week before';
  }

  @override
  String get recapSame => 'About the same as the week before';

  @override
  String recapTop(String category, String amount) {
    return 'Most on $category: $amount';
  }

  @override
  String recapBudgetLeft(String amount) {
    return '$amount left in this month\'s budget';
  }

  @override
  String recapBudgetOver(String amount) {
    return '$amount over this month\'s budget';
  }

  @override
  String get recapDismiss => 'Dismiss';

  @override
  String get milestonesTitle => 'Milestones';

  @override
  String get milestonesHelp =>
      'Small wins that come from using the app. They are worked out from your records, so there is nothing to switch on.';

  @override
  String milestonesCount(int earned, int total) {
    return '$earned of $total earned';
  }

  @override
  String milestonesNew(int n) {
    return '$n new';
  }

  @override
  String get milestoneNewTag => 'New';

  @override
  String milestoneProgress(int current, int target) {
    return '$current / $target';
  }

  @override
  String get milestone_firstEntry_title => 'First entry';

  @override
  String get milestone_firstEntry_body => 'Log your first transaction.';

  @override
  String get milestone_entries100_title => '100 entries';

  @override
  String get milestone_entries100_body => 'Log 100 transactions.';

  @override
  String get milestone_entries500_title => '500 entries';

  @override
  String get milestone_entries500_body => 'Log 500 transactions.';

  @override
  String get milestone_entries1000_title => '1,000 entries';

  @override
  String get milestone_entries1000_body => 'Log 1,000 transactions.';

  @override
  String get milestone_firstIncome_title => 'Money in';

  @override
  String get milestone_firstIncome_body => 'Log your first income.';

  @override
  String get milestone_firstTransfer_title => 'Moved money';

  @override
  String get milestone_firstTransfer_body =>
      'Log your first transfer between accounts.';

  @override
  String get milestone_streak7_title => 'A week in a row';

  @override
  String get milestone_streak7_body => 'Keep a 7-day streak.';

  @override
  String get milestone_streak30_title => 'A month in a row';

  @override
  String get milestone_streak30_body => 'Keep a 30-day streak.';

  @override
  String get milestone_streak100_title => '100 days in a row';

  @override
  String get milestone_streak100_body => 'Keep a 100-day streak.';

  @override
  String get milestone_streak365_title => 'A year in a row';

  @override
  String get milestone_streak365_body => 'Keep a 365-day streak.';

  @override
  String get milestone_fullMonth_title => 'Every day of a month';

  @override
  String get milestone_fullMonth_body =>
      'Log something, or mark a quiet day, on every day of a whole month.';

  @override
  String get milestone_budgetSet_title => 'Budget set';

  @override
  String get milestone_budgetSet_body => 'Set a monthly budget.';

  @override
  String get milestone_withinBudget_title => 'Within budget';

  @override
  String get milestone_withinBudget_body =>
      'Finish a whole month at or under your budget.';

  @override
  String get milestone_goalSet_title => 'Aiming high';

  @override
  String get milestone_goalSet_body => 'Create your first savings goal.';

  @override
  String get milestone_goalReached_title => 'Goal reached';

  @override
  String get milestone_goalReached_body => 'Reach one of your savings goals.';

  @override
  String reminderStreakBody(int n) {
    return 'Log today to keep your $n-day streak going.';
  }

  @override
  String get tour_welcome_title => 'Welcome to WAIS';

  @override
  String get tour_welcome_body =>
      'A quick tour of the main screens. Stop any time.';

  @override
  String get tour_today_title => 'Your streak';

  @override
  String get tour_today_body => 'Log something every day to grow your streak.';

  @override
  String get tour_quietDay_title => 'Nothing to log?';

  @override
  String get tour_quietDay_body =>
      'Tap this icon and the day still counts toward your streak.';

  @override
  String get tour_period_title => 'Pick a month';

  @override
  String get tour_period_body =>
      'Arrows change the month. Tap the name to jump to today.';

  @override
  String get tour_tabs_title => 'Four views';

  @override
  String get tour_tabs_body =>
      'Days, Calendar, Months and Overview: pick how you want to see your entries.';

  @override
  String get tour_calendar_title => 'Try the Calendar';

  @override
  String get tour_calendar_body => 'Tap Calendar to see each day\'s totals.';

  @override
  String get tour_fab_title => 'The + button';

  @override
  String get tour_fab_body =>
      'Add an expense, income or transfer. Tap it to look inside.';

  @override
  String get tour_formulas_title => 'Calculator built in';

  @override
  String get tour_formulas_body =>
      'Type sums like 120 + 45.50 right in the amount, then press = . No need to open another app.';

  @override
  String get tour_currency_title => 'Other currencies';

  @override
  String get tour_currency_body =>
      'Paid in another currency? Tap the sign to pick it. The rate is looked up for you.';

  @override
  String get tour_events_title => 'Plan an event';

  @override
  String get tour_events_body =>
      'On Calendar, + plans a trip, birthday or wedding with its own budget. Tap it to look inside.';

  @override
  String get tour_eventName_title => 'Name and dates';

  @override
  String get tour_eventName_body =>
      'Name the event and pick its dates. Budget items come next.';

  @override
  String get tour_eventSeparate_title => 'Keep it separate';

  @override
  String get tour_eventSeparate_body =>
      'Switch this on to keep its spending out of your monthly budget.';

  @override
  String get tour_search_title => 'Search';

  @override
  String get tour_search_body => 'Find an entry by note, category or account.';

  @override
  String get tour_bookmarks_title => 'Starred entries';

  @override
  String get tour_bookmarks_body => 'Your starred entries live here.';

  @override
  String get tour_filter_title => 'Filter';

  @override
  String get tour_filter_body => 'Show only some categories or accounts.';

  @override
  String get tour_export_title => 'Export to a spreadsheet';

  @override
  String get tour_export_body =>
      'On Overview, send any month, year or all time to Excel or CSV. Every entry comes with its category, account and note. A month gets its own day-by-day and category sheets, a year or all time adds the comparisons, and your plans are included.';

  @override
  String get tour_openStats_title => 'Open Insights';

  @override
  String get tour_openStats_body =>
      'Tap Insights to see where your money goes.';

  @override
  String get tour_statsViews_title => 'Three views';

  @override
  String get tour_statsViews_body => 'Chart, Budget and Notes.';

  @override
  String get tour_statsPeriod_title => 'Choose a period';

  @override
  String get tour_statsPeriod_body => 'View a week, month, quarter or year.';

  @override
  String get tour_openAccounts_title => 'Open Accounts';

  @override
  String get tour_openAccounts_body =>
      'Tap Accounts to see where your money is.';

  @override
  String get tour_accountsAdd_title => 'Add an account';

  @override
  String get tour_accountsAdd_body =>
      'Add cash, bank, e-wallet or card accounts. Loans, coops and paluwagan are set up as plans instead: use New plan on this form, or Plans under More.';

  @override
  String get tour_accountsEdit_title => 'Rearrange';

  @override
  String get tour_accountsEdit_body => 'Tap the pencil to reorder.';

  @override
  String get tour_openMore_title => 'Open More';

  @override
  String get tour_openMore_body => 'Tap More for settings and extras.';

  @override
  String get tour_repeats_title => 'Repeats';

  @override
  String get tour_repeats_body =>
      'Rent, salary or a subscription? Set it once and it logs itself.';

  @override
  String get tour_moreEvents_title => 'Event budgets';

  @override
  String get tour_moreEvents_body =>
      'All your planned events and what you have spent on each.';

  @override
  String get tour_passcode_title => 'Passcode';

  @override
  String get tour_passcode_body => 'Lock the app with a passcode or Face ID.';

  @override
  String get tour_style_title => 'Make it yours';

  @override
  String get tour_style_body =>
      'Pick a dark or light look and an accent colour.';

  @override
  String get tour_goals_title => 'Savings goals';

  @override
  String get tour_goals_body => 'Set money aside for something you want.';

  @override
  String get tour_plans_title => 'Loans, coops and circles';

  @override
  String get tour_plans_body =>
      'Set up a loan, a coop or a paluwagan as a plan. It gets a schedule, due-date reminders, pay-ahead with rebates and its own account, so you do not have to enter it by hand.';

  @override
  String get tour_milestones_title => 'Milestones';

  @override
  String get tour_milestones_body => 'Small wins you earn as you use the app.';

  @override
  String get tour_backup_title => 'Back up your data';

  @override
  String get tour_backup_body =>
      'Save or restore all your data. Do it before changing phones.';

  @override
  String get tour_reminder_title => 'Daily reminder';

  @override
  String get tour_reminder_body =>
      'A nightly nudge to log, skipped if you already have.';

  @override
  String get tour_done_title => 'You are all set';

  @override
  String get tour_done_body => 'Replay this any time from App tour under More.';

  @override
  String get tourNext => 'Next';

  @override
  String get tourBack => 'Back';

  @override
  String get tourSkip => 'Skip tour';

  @override
  String get tourFinish => 'Finish';

  @override
  String tourStepOf(int n, int total) {
    return '$n of $total';
  }

  @override
  String get tourTapHint => 'Tap the highlighted spot to continue';

  @override
  String get gettingStartedTitle => 'Getting started';

  @override
  String get gettingStartedHelp =>
      'A few steps to get the most out of WAIS. Each one ticks itself when it is done.';

  @override
  String setupProgress(int done, int total) {
    return '$done of $total done';
  }

  @override
  String setupNext(String step) {
    return 'Next: $step';
  }

  @override
  String get setupHide => 'Hide';

  @override
  String get setupShowCard => 'Show this checklist on the Journal tab';

  @override
  String get setupAllDone => 'Everything is set up.';

  @override
  String get setup_tour => 'Take the app tour';

  @override
  String get setup_account => 'Add an account';

  @override
  String get setup_transaction => 'Log your first transaction';

  @override
  String get setup_budget => 'Set a budget';

  @override
  String get setup_backup => 'Make a backup';

  @override
  String get setup_reminder => 'Turn on the daily reminder';

  @override
  String get setup_passcode => 'Set a passcode';

  @override
  String get setup_goal => 'Create a savings goal';

  @override
  String get appTourTitle => 'App tour';

  @override
  String get appTourSubtitle => 'A guided walkthrough you can take any time';

  @override
  String get widgetsTitle => 'Home screen widgets';

  @override
  String get widgetsSubtitle => 'Streak, budget and goals at a glance';

  @override
  String get widgetsHelp =>
      'Add a WAIS widget from your home screen\'s widget picker. Widgets show what the app last knew, so open WAIS now and then to refresh them.';

  @override
  String get widgetsHelpIos =>
      'Touch and hold your home screen (or lock screen), tap + (or Customise), then choose WAIS. Widgets show what the app last knew, so open WAIS now and then to refresh them.';

  @override
  String get widgetsHideAmounts => 'Hide amounts on widgets';

  @override
  String get widgetsHideAmountsHelp =>
      'Show dots instead of money. Always on while the app passcode is on.';

  @override
  String get widgetsLockedNote =>
      'Amounts stay hidden because the passcode is on.';

  @override
  String get widgetsAddToHome => 'Add to home screen';

  @override
  String get widgetsAddCouldNot =>
      'Your launcher did not let WAIS add it. Add it from the widget picker instead.';

  @override
  String get widgetKindToday => 'Today and streak';

  @override
  String get widgetKindBudget => 'Month budget';

  @override
  String get widgetKindGoal => 'Savings goal';

  @override
  String get widgetKindQuickAdd => 'Quick add';

  @override
  String get widgetToday => 'Today';

  @override
  String get widgetLogged => 'Logged today';

  @override
  String get widgetNothingLogged => 'Nothing logged yet';

  @override
  String get widgetBudget => 'Budget';

  @override
  String widgetLeftOf(String total) {
    return 'left of $total';
  }

  @override
  String get widgetOverBudget => 'over budget';

  @override
  String widgetOverBy(String total) {
    return 'over $total';
  }

  @override
  String widgetDaysLeft(int n) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: '$n days left',
      one: '1 day left',
    );
    return '$_temp0';
  }

  @override
  String get widgetSetBudget => 'Set a monthly budget';

  @override
  String get widgetNoGoal => 'Add a savings goal';

  @override
  String get widgetGoalReached => 'Goal reached';

  @override
  String widgetGoalOf(String saved, String target) {
    return '$saved of $target';
  }

  @override
  String get widgetAdd => 'Add';

  @override
  String get widgetOpenToUpdate => 'Open WAIS to update';

  @override
  String get widgetSpent => 'spent';

  @override
  String get inactivitySetting => 'Inactive accounts';

  @override
  String get inactivityIntro =>
      'Get reminded to use an account before inactivity gets it frozen or closed.';

  @override
  String get inactivityEnable => 'Inactive account alerts';

  @override
  String get inactivityTime => 'Notification time';

  @override
  String get inactivityAccounts => 'Accounts to watch';

  @override
  String get inactivityNoAccounts =>
      'Add an account first, then choose which ones to watch here.';

  @override
  String get inactivityAfterTitle => 'Alert after';

  @override
  String inactivityAfter(int n) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: 'After $n days',
      one: 'After 1 day',
    );
    return '$_temp0';
  }

  @override
  String inactivityDaysOption(int n) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: '$n days',
      one: '1 day',
    );
    return '$_temp0';
  }

  @override
  String inactivityLast(String date) {
    return 'Last activity $date';
  }

  @override
  String get inactivityNoActivity => 'No transactions yet';

  @override
  String inactivityNotifTitle(String name) {
    return '$name may go inactive';
  }

  @override
  String inactivityNotifBody(int n) {
    return 'Nothing logged for $n days or more. Make a small transaction so it isn\'t frozen or closed.';
  }

  @override
  String get xl_sheetOverview => 'Overview';

  @override
  String get xl_sheetBudget => 'Budget vs Actual';

  @override
  String get xl_sheetByMonth => 'Spending by Month';

  @override
  String get xl_sheetCashFlow => 'Cash Flow';

  @override
  String get xl_sheetAccounts => 'Accounts';

  @override
  String get xl_sheetEvents => 'Events';

  @override
  String get xl_sheetGoals => 'Goals';

  @override
  String get xl_sheetTransactions => 'Transactions';

  @override
  String get xl_sheetAbout => 'About';

  @override
  String get xl_income => 'Income';

  @override
  String get xl_expense => 'Expense';

  @override
  String get xl_transfer => 'Transfer';

  @override
  String get xl_spent => 'Spent';

  @override
  String get xl_uncategorised => 'Uncategorised';

  @override
  String get xl_total => 'Total';

  @override
  String get xl_month => 'Month';

  @override
  String get xl_year => 'Year';

  @override
  String get xl_category => 'Category';

  @override
  String get xl_subcategory => 'Subcategory';

  @override
  String get xl_account => 'Account';

  @override
  String get xl_toAccount => 'To account';

  @override
  String get xl_group => 'Group';

  @override
  String get xl_amount => 'Amount';

  @override
  String get xl_fee => 'Fee';

  @override
  String get xl_date => 'Date';

  @override
  String get xl_type => 'Type';

  @override
  String get xl_note => 'Note';

  @override
  String get xl_description => 'Description';

  @override
  String get xl_tags => 'Tags';

  @override
  String get xl_starred => 'Starred';

  @override
  String get xl_transferFees => 'Transfer fees';

  @override
  String get xl_net => 'Net';

  @override
  String get xl_savingsRate => 'Savings rate';

  @override
  String get xl_status => 'Status';

  @override
  String get xl_ovTitle => 'Financial overview';

  @override
  String get xl_kpiIncome => 'Total income';

  @override
  String get xl_kpiSpent => 'Total spent';

  @override
  String get xl_kpiNet => 'Net saved';

  @override
  String get xl_kpiRate => 'Savings rate';

  @override
  String get xl_kpiEntries => 'Entries';

  @override
  String get xl_kpiAvgMonth => 'Average month';

  @override
  String get xl_kpiBiggest => 'Biggest spending month';

  @override
  String get xl_kpiTopCategory => 'Top category';

  @override
  String get xl_kpiNetWorth => 'Net worth today';

  @override
  String get xl_subIncome => 'money in';

  @override
  String get xl_subSpent => 'money out, transfer fees included';

  @override
  String get xl_subNet => 'income minus spending';

  @override
  String get xl_subRate => 'of income kept';

  @override
  String get xl_subAvgMonth => 'spent per month';

  @override
  String get xl_subNetWorth => 'accounts counted in totals';

  @override
  String get xl_subOfSpending => 'of spending';

  @override
  String get xl_chartFlow => 'Income and spending by month';

  @override
  String get xl_chartTop => 'Where the money went';

  @override
  String get xl_topTable => 'Top categories';

  @override
  String get xl_share => 'Share';

  @override
  String get xl_jumpTo => 'Jump to';

  @override
  String get xl_dOverview => 'The headline numbers and charts.';

  @override
  String get xl_dBudget =>
      'Pick a month and compare spending with your budgets.';

  @override
  String get xl_dByMonth =>
      'Pick a year and see every category month by month.';

  @override
  String get xl_dCashFlow => 'Income, spending and savings for every month.';

  @override
  String get xl_dAccounts =>
      'Money in and out of each account, and balances today.';

  @override
  String get xl_dEvents => 'Planned events: budget, spent and what is left.';

  @override
  String get xl_dGoals => 'Savings goals and how far along each one is.';

  @override
  String get xl_dTransactions => 'Every entry, ready to filter and sort.';

  @override
  String get xl_bvaTitle => 'Budget vs actual';

  @override
  String get xl_bvaPick => 'Pick a month';

  @override
  String get xl_overallBudget => 'Overall monthly budget';

  @override
  String get xl_overallHint => 'Leave empty to add up the category budgets.';

  @override
  String get xl_budgeted => 'Budgeted';

  @override
  String get xl_left => 'Left';

  @override
  String get xl_used => 'Used';

  @override
  String get xl_onTrack => 'On track';

  @override
  String get xl_nearLimit => 'Near limit';

  @override
  String get xl_overBudget => 'Over budget';

  @override
  String get xl_noBudget => 'No budget';

  @override
  String get xl_bvaHelp =>
      'Amber cells are yours to change. Budgets come from the app; try other numbers here to see what happens.';

  @override
  String get xl_bmTitle => 'Spending by month';

  @override
  String get xl_bmPick => 'Pick a year';

  @override
  String get xl_avgActive => 'Average per active month';

  @override
  String get xl_bmHelp => 'Darker cells mean more spending.';

  @override
  String get xl_cfTitle => 'Cash flow';

  @override
  String get xl_runningNet => 'Running net';

  @override
  String get xl_cfHelp =>
      'One row for every month from the first entry to the last, including quiet ones.';

  @override
  String get xl_acTitle => 'Accounts';

  @override
  String get xl_opening => 'Opening balance';

  @override
  String get xl_transfersIn => 'Transfers in';

  @override
  String get xl_transfersOut => 'Transfers out';

  @override
  String get xl_balanceToday => 'Balance today';

  @override
  String get xl_hiddenTag => 'hidden';

  @override
  String get xl_acTotal => 'Total (accounts counted in totals)';

  @override
  String get xl_acHelp =>
      'Income, spending and transfers cover the exported period. Balance today is the real balance now.';

  @override
  String get xl_evTitle => 'Events';

  @override
  String get xl_eventName => 'Event';

  @override
  String get xl_dates => 'Dates';

  @override
  String get xl_budgetCol => 'Budget';

  @override
  String get xl_finished => 'Finished';

  @override
  String get xl_evHelp =>
      'Budget and spending for each planned event, all time.';

  @override
  String get xl_glTitle => 'Savings goals';

  @override
  String get xl_goalName => 'Goal';

  @override
  String get xl_target => 'Target';

  @override
  String get xl_saved => 'Saved';

  @override
  String get xl_remaining => 'Remaining';

  @override
  String get xl_progress => 'Progress';

  @override
  String get xl_targetDate => 'Target date';

  @override
  String get xl_needPerMonth => 'Needed per month';

  @override
  String get xl_reached => 'Reached';

  @override
  String get xl_txTitle => 'All entries';

  @override
  String get xl_abTitle => 'About this workbook';

  @override
  String get xl_abMade => 'Made with';

  @override
  String get xl_abSheets => 'What is where';

  @override
  String get xl_abColours => 'Colour guide';

  @override
  String get xl_abAmber => 'Amber cells are numbers you can change.';

  @override
  String get xl_abLive =>
      'Totals, charts and statuses are formulas, so they update when you change a budget or a number.';

  @override
  String get xl_abTx =>
      'The other sheets read the Transactions sheet. Add rows there and keep the Month column in the form 2026-11.';

  @override
  String get xl_abPickers =>
      'Budget vs Actual and Spending by Month have pickers: choose a month or year from the drop-down.';

  @override
  String get xl_abMonthStart =>
      'Months follow the month start day set in the app.';

  @override
  String get xl_sheetInsights => 'Insights';

  @override
  String get xl_sheetByCategory => 'Spending by Category';

  @override
  String get xl_sheetDayByDay => 'Day by Day';

  @override
  String get xl_dByCategory =>
      'Where the month\'s money went, with last month beside it.';

  @override
  String get xl_dDayByDay =>
      'Each day of the month: what came in, what went out and the running total.';

  @override
  String get xl_dBudgetMonth => 'Budgets against what you spent this month.';

  @override
  String get xl_catTitle => 'Spending by Category';

  @override
  String get xl_catHelp =>
      'Spending and income by category for this month. Last month comes from your full history.';

  @override
  String get xl_catSpendTitle => 'Spending by category';

  @override
  String get xl_catIncomeTitle => 'Income by category';

  @override
  String get xl_prevMonth => 'Last month';

  @override
  String get xl_dayTitle => 'Day by Day';

  @override
  String get xl_dayHelp =>
      'One row for each day of the month. The chart shows how much was spent each day.';

  @override
  String get xl_kpiAvgDay => 'Average a day';

  @override
  String get xl_subAvgDay => 'spent per day so far';

  @override
  String get xl_kpiBiggestDay => 'Biggest day';

  @override
  String get xl_vs => 'vs';

  @override
  String get xl_chartDaily => 'Spending by day';

  @override
  String get xl_ovPlans => 'Plans';

  @override
  String get xl_ovPlanOwe => 'You owe';

  @override
  String get xl_ovPlanOwed => 'Owed to you';

  @override
  String get xl_ovPlanCoop => 'Held in coops';

  @override
  String get xl_ovPlanDue => 'Due within 30 days';

  @override
  String get xl_abMonthOnly =>
      'This workbook covers one month. For trends across months and years, export a year or all time.';

  @override
  String get xl_sheetDaily => 'Daily Map';

  @override
  String get xl_dInsights =>
      'Highlights, weekday habits, biggest expenses and bills that repeat.';

  @override
  String get xl_dDaily =>
      'A calendar heat map of a whole year, darker when you spent more.';

  @override
  String get xl_day => 'Day';

  @override
  String get xl_showing => 'Showing';

  @override
  String get xl_entriesWord => 'entries';

  @override
  String get xl_avg3 => '3-month average';

  @override
  String get xl_change => 'Change';

  @override
  String get xl_inTitle => 'Insights';

  @override
  String get xl_inHighlights => 'Highlights';

  @override
  String get xl_inInsight => 'Insight';

  @override
  String get xl_inValue => 'Value';

  @override
  String get xl_inDetail => 'Detail';

  @override
  String get xl_inAvgDaily => 'Average daily spending';

  @override
  String get xl_inOver => 'over';

  @override
  String get xl_inDays => 'days';

  @override
  String get xl_inBiggest => 'Biggest single expense';

  @override
  String get xl_inBusiest => 'Busiest weekday';

  @override
  String get xl_inQuietest => 'Quietest weekday';

  @override
  String get xl_inNoSpend => 'Days with no spending';

  @override
  String get xl_inBestMonth => 'Best month for saving';

  @override
  String get xl_inWorstMonth => 'Toughest month';

  @override
  String get xl_inRecent => 'Latest month vs recent average';

  @override
  String get xl_inVs => 'vs';

  @override
  String get xl_inPrev3 => 'the 3 months before';

  @override
  String get xl_inRise => 'Biggest rise by category';

  @override
  String get xl_inRepeating => 'Repeating bills and subscriptions';

  @override
  String get xl_inPerMonth => 'a month';

  @override
  String get xl_inWeekday => 'Spending by weekday';

  @override
  String get xl_entriesCol => 'Entries';

  @override
  String get xl_avgEntry => 'Per entry';

  @override
  String get xl_inLargest => 'Largest expenses';

  @override
  String get xl_inRepeatTitle => 'Likely repeating bills and subscriptions';

  @override
  String get xl_inRepeatHelp =>
      'The same note with a similar amount, in at least three different months.';

  @override
  String get xl_inMonths => 'Months';

  @override
  String get xl_inTypical => 'Typical amount';

  @override
  String get xl_inLast => 'Last seen';

  @override
  String get xl_noRepeating => 'Nothing repeating found yet.';

  @override
  String get xl_inTopNotes => 'Where it keeps going';

  @override
  String get xl_inTopNotesHelp => 'The notes you use most, by total spent.';

  @override
  String get xl_inTimes => 'Times';

  @override
  String get xl_inAverage => 'Average';

  @override
  String get xl_dmTitle => 'Daily map';

  @override
  String get xl_dmHelp => 'Each square is a day. Darker means more spent.';

  @override
  String get xl_dmSpentYear => 'Spent this year';

  @override
  String get xl_dmAvgDay => 'Average per day';

  @override
  String get xl_dmBusiest => 'Busiest day';

  @override
  String get xl_bmAgainst => 'Against budget';

  @override
  String get xl_bmAgainstHelp =>
      'How much of each category\'s monthly budget was used. Over 100% is red, over 80% amber.';

  @override
  String get xl_inFoundPerMonth => 'found, added up per month';

  @override
  String get plansTitle => 'Plans';

  @override
  String get plansHelp =>
      'Loans you pay or gave, and savings circles. Each plan keeps its own account and posts real transactions as you go, so your balances stay right.';

  @override
  String get plansEmpty => 'No plans yet. Tap + to set one up.';

  @override
  String plansCount(int n) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: '$n plans',
      one: '1 plan',
      zero: 'None yet',
    );
    return '$_temp0';
  }

  @override
  String get newPlan => 'New plan';

  @override
  String get planKindBorrowed => 'A loan I\'m paying back';

  @override
  String get planKindBorrowedHint =>
      'I borrowed money and repay it in instalments: a bank, lending app, family, or a loan from my coop.';

  @override
  String get planKindLent => 'A loan I gave';

  @override
  String get planKindLentHint =>
      'Someone borrowed money from me and pays me back.';

  @override
  String get loanNewBorrowed => 'New loan';

  @override
  String get loanNewLent => 'Loan you gave';

  @override
  String get planName => 'Plan name';

  @override
  String get planNameRequired => 'Please name this plan';

  @override
  String get planLenderOptional => 'Lender (optional)';

  @override
  String get planBorrowerOptional => 'Borrower (optional)';

  @override
  String get planNote => 'Note (optional)';

  @override
  String get loanPrincipal => 'Loan amount';

  @override
  String get loanAmountRequired => 'Enter an amount above zero';

  @override
  String get loanInterest => 'Interest';

  @override
  String get interestNone => 'None';

  @override
  String get interestFlat => 'Flat';

  @override
  String get interestReducing => 'Reducing';

  @override
  String get interestFlatHelp =>
      'Flat: the rate is charged on the original amount for every year of the loan.';

  @override
  String get interestReducingHelp =>
      'Reducing: the rate is charged on what is still owed.';

  @override
  String get loanRate => 'Interest rate (% a year)';

  @override
  String get loanRateRequired => 'Enter a rate above zero';

  @override
  String get loanTerms => 'Number of payments';

  @override
  String get loanTermsRequired => 'Enter 1 to 600';

  @override
  String get loanFrequency => 'A payment every';

  @override
  String get freqWeekly => 'Week';

  @override
  String get freqBiweekly => '2 weeks';

  @override
  String get freqMonthly => 'Month';

  @override
  String get loanFirstDue => 'First payment date';

  @override
  String get loanUpfrontFee => 'Fees taken from the loan (optional)';

  @override
  String get loanFeeTooBig => 'Fees must be less than the loan';

  @override
  String get loanAlreadyRunning => 'This loan is already running';

  @override
  String get loanAlreadyRunningHelp =>
      'Nothing is posted. Say how many payments you have already made and we carry on from there.';

  @override
  String get loanPaidSoFar => 'Payments already made';

  @override
  String get loanPaidSoFarInvalid => 'Must be less than the number of payments';

  @override
  String get loanReceivedInto => 'Money was received into';

  @override
  String get loanPaidOutOf => 'Money was paid out of';

  @override
  String get loanChooseAccount => 'Choose an account';

  @override
  String get loanAccountRequired => 'Choose an account';

  @override
  String get loanReleaseDate => 'Date';

  @override
  String loanPreview(String payment, String interest) {
    return '$payment a payment · $interest interest in total';
  }

  @override
  String loanPreviewNoInterest(String payment) {
    return '$payment a payment · no interest';
  }

  @override
  String get loanAccountNote =>
      'A new account with this name keeps the balance.';

  @override
  String get planOwed => 'Still owed';

  @override
  String get planOwedToYou => 'Still owed to you';

  @override
  String planPaidOf(int paid, int total) {
    return '$paid of $total payments';
  }

  @override
  String planNextDue(String date, String amount) {
    return 'Next: $date · $amount';
  }

  @override
  String get planAllPaid => 'Fully paid';

  @override
  String planTotalInterest(String amount) {
    return 'Total interest $amount';
  }

  @override
  String get planSchedule => 'Schedule';

  @override
  String get planPay => 'Pay';

  @override
  String get planReceive => 'Receive';

  @override
  String planPaidOn(String date) {
    return 'Paid $date';
  }

  @override
  String get planOverdue => 'Overdue';

  @override
  String planPayTitle(int n) {
    return 'Payment $n';
  }

  @override
  String get planPayFrom => 'Pay from';

  @override
  String get planReceiveInto => 'Receive into';

  @override
  String planSplit(String principal, String interest) {
    return '$principal principal + $interest interest';
  }

  @override
  String get planUndo => 'Undo payment';

  @override
  String get planUndoBody =>
      'The transactions it posted will be deleted and the payment will be due again.';

  @override
  String get plansGroup => 'Plans';

  @override
  String get accountPlanSetup => 'Plan in need to setup';

  @override
  String get accountPlanSetupHelp =>
      'This account was set up the old way, as a loan or insurance account. It still works. Set the loan up under More > Plans so it gets a schedule and reminders.';

  @override
  String get accountPlanManaged =>
      'This account belongs to a plan. Open the plan to change or delete it.';

  @override
  String get planViewTransactions => 'View transactions';

  @override
  String get xl_acPlanStatus => 'Plan';

  @override
  String get xl_acPlanNeedsSetup => 'Plan in need to setup';

  @override
  String get accountPlanSetupAction => 'Set up as plan';

  @override
  String get loanAdoptTitle => 'Set up as plan';

  @override
  String loanAdoptNote(String account) {
    return 'Linking $account. Its balance and transactions stay as they are and nothing new is posted. Enter the loan\'s original terms and how many payments are already made.';
  }

  @override
  String loanAdoptBalance(String amount) {
    return 'On the account now: $amount';
  }

  @override
  String loanAdoptMismatch(String schedule, String account) {
    return 'These terms leave $schedule still to pay, but the account shows $account. Check the amount, the number of payments and how many are made, or carry on if the difference is expected.';
  }

  @override
  String get accountPlanHint =>
      'A loan, coop or paluwagan? Set it up as a plan: it gets a schedule, reminders and its own account.';

  @override
  String get planAhead => 'Pay ahead or settle';

  @override
  String get planAheadTitle => 'Pay ahead';

  @override
  String get planAheadHow => 'How many instalments?';

  @override
  String planAheadCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count instalments',
      one: '1 instalment',
    );
    return '$_temp0';
  }

  @override
  String get planAheadAll => 'Pay it all off';

  @override
  String get planAheadScheduled => 'As scheduled';

  @override
  String get planAheadRebate => 'Rebate (interest waived)';

  @override
  String get planAheadRebateHelp =>
      'Some lenders take interest off when you pay early. Enter what yours agreed to, or leave it empty if there is none. It is their figure, so check it with them.';

  @override
  String planAheadSuggest(String amount) {
    return 'Unearned interest: $amount';
  }

  @override
  String get planAheadRebateTooMuch =>
      'That is more than the interest on these instalments';

  @override
  String get planAheadPay => 'You pay';

  @override
  String get planAheadReceive => 'You receive';

  @override
  String get planAheadSettles => 'This settles the loan.';

  @override
  String planPaidOnRebate(String date, String amount) {
    return 'Paid $date · rebate $amount';
  }

  @override
  String get planExtra => 'Pay extra';

  @override
  String get planExtraHelp =>
      'An extra payment shortens the loan from the end of the schedule.';

  @override
  String get planExtraTooMuch => 'That is more than the principal still owed';

  @override
  String get planExtraEntry => 'Extra payment';

  @override
  String get planDelete => 'Delete plan';

  @override
  String planDeleteBody(String name) {
    return '“$name” and its schedule will be deleted. Its account and all transactions stay.';
  }

  @override
  String get planEdit => 'Edit plan';

  @override
  String planAccountIs(String name) {
    return 'Account: $name';
  }

  @override
  String get planKindCircle => 'A savings circle (paluwagan)';

  @override
  String get planKindCircleHint =>
      'A group where everyone pays in each round and one member takes the whole pot in turn.';

  @override
  String get circleNew => 'New savings circle';

  @override
  String get circleOrganiserOptional => 'Organiser (optional)';

  @override
  String get circleRunIt => 'I run this circle';

  @override
  String get circleRunItHelp =>
      'Keep track of what each member has paid you, and cover a short member when needed.';

  @override
  String get circleMembers => 'Number of members';

  @override
  String get circleMembersInvalid => 'Enter 2 to 60';

  @override
  String get circleContribution => 'Each member pays per round';

  @override
  String get circleMyTurn => 'Your turn (round number)';

  @override
  String get circleMyTurnInvalid =>
      'Must be between 1 and the number of members';

  @override
  String get circleFirstRound => 'First round date';

  @override
  String get circleReceiverPays => 'The member receiving also pays that round';

  @override
  String circlePreview(String pot, String pay) {
    return 'The pot is $pot. You pay $pay in all.';
  }

  @override
  String get circleMemberNames => 'Other members (optional)';

  @override
  String circleMemberRound(int n) {
    return 'Round $n: member name';
  }

  @override
  String get circleAlreadyRunning => 'This circle has already started';

  @override
  String get circleAlreadyRunningHelp =>
      'Nothing is posted. Say how many rounds are done and we carry on from there.';

  @override
  String get circleRoundsDone => 'Rounds already done';

  @override
  String get circleRoundsDoneInvalid =>
      'Must be less than the number of members';

  @override
  String get circleStillToPay => 'Still to pay in';

  @override
  String circleRoundsPaid(int paid, int total) {
    return '$paid of $total contributions paid';
  }

  @override
  String circlePotOn(String amount, String date) {
    return 'Your pot: $amount on $date';
  }

  @override
  String circlePotReceived(String amount) {
    return 'You received the pot of $amount';
  }

  @override
  String circlePutIn(String amount) {
    return 'You\'ve put in $amount so far';
  }

  @override
  String circleAhead(String amount) {
    return 'You are $amount ahead: you\'ve had the pot and still owe the later rounds';
  }

  @override
  String circleMembersOwe(String amount) {
    return 'Members owe you $amount';
  }

  @override
  String circleRound(int n) {
    return 'Round $n';
  }

  @override
  String get circleYourTurn => 'Your turn';

  @override
  String circleReceiverIs(String name) {
    return 'Receiver: $name';
  }

  @override
  String get circleYou => 'You';

  @override
  String get circleYourContribution => 'Your contribution';

  @override
  String get circleReceivePot => 'Your pot';

  @override
  String get circleMemberPaidCash => 'Paid';

  @override
  String get circleMemberCovered => 'Covered by you';

  @override
  String get circleMemberWaiting => 'Waiting';

  @override
  String get circleMarkPaid => 'Paid me';

  @override
  String get circleCover => 'I covered it';

  @override
  String get circlePaidBack => 'Paid me back';

  @override
  String get circleUndoCover => 'Undo';

  @override
  String get circleCoverFrom => 'Cover from';

  @override
  String get circleRepayInto => 'Paid back into';

  @override
  String get circleMemberUndo => 'Undo';

  @override
  String get planOrganiserOptional => 'Organiser (optional)';

  @override
  String get planKindCoop => 'My coop membership';

  @override
  String get planKindCoopHint =>
      'I keep share capital or savings in a cooperative: deposits, withdrawals and dividends. (A loan from the coop goes under “A loan I\'m paying back”.)';

  @override
  String get coopNew => 'New coop membership';

  @override
  String get coopName => 'Coop name (optional)';

  @override
  String get coopRegular => 'Regular contribution (optional)';

  @override
  String get coopRegularHelp => 'Leave empty if you only deposit now and then.';

  @override
  String get coopGoesTo => 'Goes to';

  @override
  String get bucketShare => 'Share capital';

  @override
  String get bucketSavings => 'Savings';

  @override
  String get bucketPaidOut => 'Paid to my account';

  @override
  String get coopFirstDue => 'First contribution date';

  @override
  String get coopOpeningShare => 'Share capital you already hold';

  @override
  String get coopOpeningSavings => 'Savings you already hold';

  @override
  String get coopOpeningHelp =>
      'These become your starting balance. Nothing is posted.';

  @override
  String get coopTotal => 'In the coop';

  @override
  String coopSplit(String share, String savings) {
    return 'Share capital $share · Savings $savings';
  }

  @override
  String coopDividendsTotal(String amount) {
    return 'Dividends received: $amount';
  }

  @override
  String get coopDeposit => 'Deposit';

  @override
  String get coopWithdraw => 'Withdraw';

  @override
  String get coopDividend => 'Dividend';

  @override
  String get coopUpcoming => 'Regular contributions';

  @override
  String get coopHistory => 'History';

  @override
  String get coopHistoryEmpty => 'Nothing yet';

  @override
  String get coopSkip => 'Skip this one';

  @override
  String get coopContribution => 'Contribution';

  @override
  String get coopDepositEntry => 'Deposit';

  @override
  String get coopWithdrawalEntry => 'Withdrawal';

  @override
  String get coopDividendEntry => 'Dividend';

  @override
  String get coopDividendPaidOutEntry => 'Dividend, paid to you';

  @override
  String get coopOpeningEntry => 'Starting balance';

  @override
  String coopTooMuch(String name, String amount) {
    return 'That is more than $name holds ($amount)';
  }

  @override
  String get coopDepositFrom => 'Deposit from';

  @override
  String get coopWithdrawInto => 'Withdraw into';

  @override
  String get coopDividendInto => 'Paid into';

  @override
  String get coopWhich => 'Which one';

  @override
  String get loanCoop => 'Loan from a coop (optional)';

  @override
  String get loanCoopNone => 'Not from a coop';

  @override
  String get loanBuildUp => 'Capital build-up taken from the loan';

  @override
  String get loanBuildUpHelp =>
      'This part goes to your share capital in the coop instead of to you.';

  @override
  String get loanBuildUpTooBig =>
      'Fees and build-up must be less than the loan';

  @override
  String get planSectionLoans => 'Borrowing and lending';

  @override
  String get planSectionSaving => 'Saving with others';

  @override
  String get planTagBorrowed => 'Loan I owe';

  @override
  String get planTagLent => 'Loan I gave';

  @override
  String get planTagCoop => 'Coop';

  @override
  String get planTagCircle => 'Circle';

  @override
  String get planRemindersTitle => 'Plan reminders';

  @override
  String get planRemindersIntro =>
      'Get a notification before a loan payment, a circle round, your pot or a coop contribution is due.';

  @override
  String get planRemindersEnable => 'Remind me about plans';

  @override
  String get planRemindersWhen => 'Remind me';

  @override
  String get planRemindersTime => 'Time of day';

  @override
  String get planRemindersOnDay => 'On the day';

  @override
  String planRemindersDaysBefore(int n) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: '$n days before',
      one: '1 day before',
    );
    return '$_temp0';
  }

  @override
  String get planRemindersWhenPick => 'When should we remind you?';

  @override
  String get planRemindersEmpty =>
      'Nothing to remind you about yet. Set up a plan first.';

  @override
  String get planRemindersTooltip => 'Reminders';

  @override
  String planNotifPay(String name) {
    return '$name: payment due';
  }

  @override
  String planNotifExpect(String name) {
    return '$name: payment expected';
  }

  @override
  String planNotifPot(String name) {
    return '$name: your pot is due';
  }

  @override
  String planNotifBody(String amount, String date) {
    return '$amount · due $date';
  }

  @override
  String planNotifBodyOverdue(String amount, String date) {
    return '$amount · was due $date';
  }

  @override
  String get xl_sheetPlans => 'Plans';

  @override
  String get xl_dPlans =>
      'Loans, savings circles and coops, with what is paid and what is still to come.';

  @override
  String get xl_plTitle => 'Plans';

  @override
  String get xl_planName => 'Plan';

  @override
  String get xl_planType => 'Type';

  @override
  String get xl_planWith => 'With';

  @override
  String get xl_planAmount => 'Amount';

  @override
  String get xl_planPaid => 'Paid so far';

  @override
  String get xl_planToPay => 'Still to pay';

  @override
  String get xl_planNextDue => 'Next due';

  @override
  String get xl_planNextAmount => 'Next amount';

  @override
  String get xl_planTypeBorrowed => 'Loan I owe (amount = loan)';

  @override
  String get xl_planTypeLent => 'Loan I gave (amount = loan)';

  @override
  String get xl_planTypeCoop => 'Coop (amount = in the coop now)';

  @override
  String get xl_planTypeCircle => 'Circle (amount = the pot)';
}
