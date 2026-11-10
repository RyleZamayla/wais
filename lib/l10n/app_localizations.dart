import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:intl/intl.dart' as intl;

import 'app_localizations_en.dart';

// ignore_for_file: type=lint

/// Callers can lookup localized strings with an instance of AppLocalizations
/// returned by `AppLocalizations.of(context)`.
///
/// Applications need to include `AppLocalizations.delegate()` in their app's
/// `localizationDelegates` list, and the locales they support in the app's
/// `supportedLocales` list. For example:
///
/// ```dart
/// import 'l10n/app_localizations.dart';
///
/// return MaterialApp(
///   localizationsDelegates: AppLocalizations.localizationsDelegates,
///   supportedLocales: AppLocalizations.supportedLocales,
///   home: MyApplicationHome(),
/// );
/// ```
///
/// ## Update pubspec.yaml
///
/// Please make sure to update your pubspec.yaml to include the following
/// packages:
///
/// ```yaml
/// dependencies:
///   # Internationalization support.
///   flutter_localizations:
///     sdk: flutter
///   intl: any # Use the pinned version from flutter_localizations
///
///   # Rest of dependencies
/// ```
///
/// ## iOS Applications
///
/// iOS applications define key application metadata, including supported
/// locales, in an Info.plist file that is built into the application bundle.
/// To configure the locales supported by your app, you’ll need to edit this
/// file.
///
/// First, open your project’s ios/Runner.xcworkspace Xcode workspace file.
/// Then, in the Project Navigator, open the Info.plist file under the Runner
/// project’s Runner folder.
///
/// Next, select the Information Property List item, select Add Item from the
/// Editor menu, then select Localizations from the pop-up menu.
///
/// Select and expand the newly-created Localizations item then, for each
/// locale your application supports, add a new item and select the locale
/// you wish to add from the pop-up menu in the Value field. This list should
/// be consistent with the languages listed in the AppLocalizations.supportedLocales
/// property.
abstract class AppLocalizations {
  AppLocalizations(String locale)
    : localeName = intl.Intl.canonicalizedLocale(locale.toString());

  final String localeName;

  static AppLocalizations? of(BuildContext context) {
    return Localizations.of<AppLocalizations>(context, AppLocalizations);
  }

  static const LocalizationsDelegate<AppLocalizations> delegate =
      _AppLocalizationsDelegate();

  /// A list of this localizations delegate along with the default localizations
  /// delegates.
  ///
  /// Returns a list of localizations delegates containing this delegate along with
  /// GlobalMaterialLocalizations.delegate, GlobalCupertinoLocalizations.delegate,
  /// and GlobalWidgetsLocalizations.delegate.
  ///
  /// Additional delegates can be added by appending to this list in
  /// MaterialApp. This list does not have to be used at all if a custom list
  /// of delegates is preferred or required.
  static const List<LocalizationsDelegate<dynamic>> localizationsDelegates =
      <LocalizationsDelegate<dynamic>>[
        delegate,
        GlobalMaterialLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
      ];

  /// A list of this localizations delegate's supported locales.
  static const List<Locale> supportedLocales = <Locale>[Locale('en')];

  /// No description provided for @appName.
  ///
  /// In en, this message translates to:
  /// **'WAIS'**
  String get appName;

  /// No description provided for @tabStats.
  ///
  /// In en, this message translates to:
  /// **'Insights'**
  String get tabStats;

  /// No description provided for @tabAccounts.
  ///
  /// In en, this message translates to:
  /// **'Accounts'**
  String get tabAccounts;

  /// No description provided for @tabMore.
  ///
  /// In en, this message translates to:
  /// **'More'**
  String get tabMore;

  /// No description provided for @transTitle.
  ///
  /// In en, this message translates to:
  /// **'Journal'**
  String get transTitle;

  /// No description provided for @income.
  ///
  /// In en, this message translates to:
  /// **'Income'**
  String get income;

  /// No description provided for @expense.
  ///
  /// In en, this message translates to:
  /// **'Exp.'**
  String get expense;

  /// No description provided for @total.
  ///
  /// In en, this message translates to:
  /// **'Total'**
  String get total;

  /// No description provided for @tabDaily.
  ///
  /// In en, this message translates to:
  /// **'Days'**
  String get tabDaily;

  /// No description provided for @tabCalendar.
  ///
  /// In en, this message translates to:
  /// **'Calendar'**
  String get tabCalendar;

  /// No description provided for @tabMonthly.
  ///
  /// In en, this message translates to:
  /// **'Months'**
  String get tabMonthly;

  /// No description provided for @tabSummary.
  ///
  /// In en, this message translates to:
  /// **'Overview'**
  String get tabSummary;

  /// No description provided for @tabDescription.
  ///
  /// In en, this message translates to:
  /// **'Details'**
  String get tabDescription;

  /// No description provided for @comingInPhase.
  ///
  /// In en, this message translates to:
  /// **'Coming in a later phase'**
  String get comingInPhase;

  /// No description provided for @settingsTitle.
  ///
  /// In en, this message translates to:
  /// **'Settings'**
  String get settingsTitle;

  /// No description provided for @myFeatures.
  ///
  /// In en, this message translates to:
  /// **'My Features'**
  String get myFeatures;

  /// No description provided for @seedData.
  ///
  /// In en, this message translates to:
  /// **'Load sample data (debug)'**
  String get seedData;

  /// No description provided for @seedDone.
  ///
  /// In en, this message translates to:
  /// **'Sample data loaded'**
  String get seedDone;

  /// No description provided for @assets.
  ///
  /// In en, this message translates to:
  /// **'Assets'**
  String get assets;

  /// No description provided for @liabilities.
  ///
  /// In en, this message translates to:
  /// **'Liabilities'**
  String get liabilities;

  /// No description provided for @balancePayable.
  ///
  /// In en, this message translates to:
  /// **'Statement balance'**
  String get balancePayable;

  /// No description provided for @outstandingBalance.
  ///
  /// In en, this message translates to:
  /// **'Total owed'**
  String get outstandingBalance;

  /// No description provided for @owed.
  ///
  /// In en, this message translates to:
  /// **'Owed'**
  String get owed;

  /// No description provided for @done.
  ///
  /// In en, this message translates to:
  /// **'Done'**
  String get done;

  /// No description provided for @add.
  ///
  /// In en, this message translates to:
  /// **'Add'**
  String get add;

  /// No description provided for @save.
  ///
  /// In en, this message translates to:
  /// **'Save'**
  String get save;

  /// No description provided for @cancel.
  ///
  /// In en, this message translates to:
  /// **'Cancel'**
  String get cancel;

  /// No description provided for @delete.
  ///
  /// In en, this message translates to:
  /// **'Delete'**
  String get delete;

  /// No description provided for @edit.
  ///
  /// In en, this message translates to:
  /// **'Edit'**
  String get edit;

  /// No description provided for @group.
  ///
  /// In en, this message translates to:
  /// **'Group'**
  String get group;

  /// No description provided for @name.
  ///
  /// In en, this message translates to:
  /// **'Name'**
  String get name;

  /// No description provided for @openingBalance.
  ///
  /// In en, this message translates to:
  /// **'Opening balance'**
  String get openingBalance;

  /// No description provided for @amountOwed.
  ///
  /// In en, this message translates to:
  /// **'Amount owed'**
  String get amountOwed;

  /// No description provided for @description.
  ///
  /// In en, this message translates to:
  /// **'Description'**
  String get description;

  /// No description provided for @includeInTotals.
  ///
  /// In en, this message translates to:
  /// **'Include in totals'**
  String get includeInTotals;

  /// No description provided for @hiddenAccount.
  ///
  /// In en, this message translates to:
  /// **'Hidden'**
  String get hiddenAccount;

  /// No description provided for @showAccount.
  ///
  /// In en, this message translates to:
  /// **'Show'**
  String get showAccount;

  /// No description provided for @hideAccount.
  ///
  /// In en, this message translates to:
  /// **'Hide'**
  String get hideAccount;

  /// No description provided for @statementDay.
  ///
  /// In en, this message translates to:
  /// **'Statement day'**
  String get statementDay;

  /// No description provided for @paymentDueDay.
  ///
  /// In en, this message translates to:
  /// **'Payment due day'**
  String get paymentDueDay;

  /// No description provided for @creditLimit.
  ///
  /// In en, this message translates to:
  /// **'Credit limit'**
  String get creditLimit;

  /// No description provided for @notSet.
  ///
  /// In en, this message translates to:
  /// **'Not set'**
  String get notSet;

  /// No description provided for @dueToday.
  ///
  /// In en, this message translates to:
  /// **'Due today'**
  String get dueToday;

  /// No description provided for @noPaymentDue.
  ///
  /// In en, this message translates to:
  /// **'Nothing due'**
  String get noPaymentDue;

  /// No description provided for @addAccount.
  ///
  /// In en, this message translates to:
  /// **'Add account'**
  String get addAccount;

  /// No description provided for @editAccount.
  ///
  /// In en, this message translates to:
  /// **'Edit account'**
  String get editAccount;

  /// No description provided for @accountsSetting.
  ///
  /// In en, this message translates to:
  /// **'Manage accounts'**
  String get accountsSetting;

  /// No description provided for @accountGroups.
  ///
  /// In en, this message translates to:
  /// **'Account groups'**
  String get accountGroups;

  /// No description provided for @addGroup.
  ///
  /// In en, this message translates to:
  /// **'Add group'**
  String get addGroup;

  /// No description provided for @renameGroup.
  ///
  /// In en, this message translates to:
  /// **'Rename group'**
  String get renameGroup;

  /// No description provided for @groupType.
  ///
  /// In en, this message translates to:
  /// **'Type'**
  String get groupType;

  /// No description provided for @kindAsset.
  ///
  /// In en, this message translates to:
  /// **'Cash / bank / wallet'**
  String get kindAsset;

  /// No description provided for @kindCard.
  ///
  /// In en, this message translates to:
  /// **'Credit card'**
  String get kindCard;

  /// No description provided for @groupNotEmpty.
  ///
  /// In en, this message translates to:
  /// **'Move or delete the accounts in this group first.'**
  String get groupNotEmpty;

  /// No description provided for @incomeCategorySetting.
  ///
  /// In en, this message translates to:
  /// **'Income categories'**
  String get incomeCategorySetting;

  /// No description provided for @expenseCategorySetting.
  ///
  /// In en, this message translates to:
  /// **'Expense categories'**
  String get expenseCategorySetting;

  /// No description provided for @addCategory.
  ///
  /// In en, this message translates to:
  /// **'Add category'**
  String get addCategory;

  /// No description provided for @addSubcategory.
  ///
  /// In en, this message translates to:
  /// **'Add subcategory'**
  String get addSubcategory;

  /// No description provided for @editCategory.
  ///
  /// In en, this message translates to:
  /// **'Edit category'**
  String get editCategory;

  /// No description provided for @color.
  ///
  /// In en, this message translates to:
  /// **'Colour'**
  String get color;

  /// No description provided for @icon.
  ///
  /// In en, this message translates to:
  /// **'Icon'**
  String get icon;

  /// No description provided for @nameRequired.
  ///
  /// In en, this message translates to:
  /// **'Please enter a name'**
  String get nameRequired;

  /// No description provided for @invalidAmount.
  ///
  /// In en, this message translates to:
  /// **'Enter a valid amount'**
  String get invalidAmount;

  /// No description provided for @noTransactions.
  ///
  /// In en, this message translates to:
  /// **'No transactions yet'**
  String get noTransactions;

  /// No description provided for @noAccounts.
  ///
  /// In en, this message translates to:
  /// **'No accounts yet. Tap + to add one.'**
  String get noAccounts;

  /// No description provided for @openingBalanceRow.
  ///
  /// In en, this message translates to:
  /// **'Opening balance'**
  String get openingBalanceRow;

  /// No description provided for @uncategorised.
  ///
  /// In en, this message translates to:
  /// **'Uncategorised'**
  String get uncategorised;

  /// No description provided for @deleteAccountTitle.
  ///
  /// In en, this message translates to:
  /// **'Delete account?'**
  String get deleteAccountTitle;

  /// No description provided for @deleteCategoryTitle.
  ///
  /// In en, this message translates to:
  /// **'Delete category?'**
  String get deleteCategoryTitle;

  /// No description provided for @categoryHasSubs.
  ///
  /// In en, this message translates to:
  /// **'Its subcategories will be deleted too.'**
  String get categoryHasSubs;

  /// No description provided for @currentBalance.
  ///
  /// In en, this message translates to:
  /// **'Current balance'**
  String get currentBalance;

  /// No description provided for @statement.
  ///
  /// In en, this message translates to:
  /// **'Statement'**
  String get statement;

  /// No description provided for @creditUsed.
  ///
  /// In en, this message translates to:
  /// **'Limit used'**
  String get creditUsed;

  /// No description provided for @dueInDays.
  ///
  /// In en, this message translates to:
  /// **'{n, plural, =1{Due tomorrow} other{Due in {n} days}}'**
  String dueInDays(int n);

  /// No description provided for @overdueDays.
  ///
  /// In en, this message translates to:
  /// **'{n, plural, =1{Overdue by 1 day} other{Overdue by {n} days}}'**
  String overdueDays(int n);

  /// No description provided for @dayOfMonth.
  ///
  /// In en, this message translates to:
  /// **'Day {day}'**
  String dayOfMonth(int day);

  /// No description provided for @percentUsed.
  ///
  /// In en, this message translates to:
  /// **'{percent}% used'**
  String percentUsed(int percent);

  /// No description provided for @deleteAccountBody.
  ///
  /// In en, this message translates to:
  /// **'“{name}” will be deleted together with its {count, plural, =0{no transactions} =1{1 transaction} other{{count} transactions}}. This can\'t be undone.'**
  String deleteAccountBody(String name, int count);

  /// No description provided for @deleteCategoryBody.
  ///
  /// In en, this message translates to:
  /// **'“{name}” will be removed. {count, plural, =0{No transactions use it.} =1{1 transaction will become uncategorised.} other{{count} transactions will become uncategorised.}}'**
  String deleteCategoryBody(String name, int count);

  /// No description provided for @transferTo.
  ///
  /// In en, this message translates to:
  /// **'Transfer to {name}'**
  String transferTo(String name);

  /// No description provided for @transferFrom.
  ///
  /// In en, this message translates to:
  /// **'Transfer from {name}'**
  String transferFrom(String name);

  /// No description provided for @newGroup.
  ///
  /// In en, this message translates to:
  /// **'New group…'**
  String get newGroup;

  /// No description provided for @typeIncome.
  ///
  /// In en, this message translates to:
  /// **'Income'**
  String get typeIncome;

  /// No description provided for @typeExpense.
  ///
  /// In en, this message translates to:
  /// **'Expense'**
  String get typeExpense;

  /// No description provided for @typeTransfer.
  ///
  /// In en, this message translates to:
  /// **'Transfer'**
  String get typeTransfer;

  /// No description provided for @newTransaction.
  ///
  /// In en, this message translates to:
  /// **'New transaction'**
  String get newTransaction;

  /// No description provided for @editTransaction.
  ///
  /// In en, this message translates to:
  /// **'Edit transaction'**
  String get editTransaction;

  /// No description provided for @amount.
  ///
  /// In en, this message translates to:
  /// **'Amount'**
  String get amount;

  /// No description provided for @date.
  ///
  /// In en, this message translates to:
  /// **'Date'**
  String get date;

  /// No description provided for @category.
  ///
  /// In en, this message translates to:
  /// **'Category'**
  String get category;

  /// No description provided for @account.
  ///
  /// In en, this message translates to:
  /// **'Account'**
  String get account;

  /// No description provided for @fromAccount.
  ///
  /// In en, this message translates to:
  /// **'From'**
  String get fromAccount;

  /// No description provided for @toAccount.
  ///
  /// In en, this message translates to:
  /// **'To'**
  String get toAccount;

  /// No description provided for @swapAccounts.
  ///
  /// In en, this message translates to:
  /// **'Swap accounts'**
  String get swapAccounts;

  /// No description provided for @fee.
  ///
  /// In en, this message translates to:
  /// **'Fee (optional)'**
  String get fee;

  /// No description provided for @feeHelper.
  ///
  /// In en, this message translates to:
  /// **'Charged to the From account, as part of the transfer'**
  String get feeHelper;

  /// No description provided for @note.
  ///
  /// In en, this message translates to:
  /// **'Note'**
  String get note;

  /// No description provided for @selectCategory.
  ///
  /// In en, this message translates to:
  /// **'Select category'**
  String get selectCategory;

  /// No description provided for @selectAccount.
  ///
  /// In en, this message translates to:
  /// **'Select account'**
  String get selectAccount;

  /// No description provided for @noCategory.
  ///
  /// In en, this message translates to:
  /// **'No category'**
  String get noCategory;

  /// No description provided for @tags.
  ///
  /// In en, this message translates to:
  /// **'Tags'**
  String get tags;

  /// No description provided for @addTag.
  ///
  /// In en, this message translates to:
  /// **'Tag'**
  String get addTag;

  /// No description provided for @newTagName.
  ///
  /// In en, this message translates to:
  /// **'New tag'**
  String get newTagName;

  /// No description provided for @tagsTitle.
  ///
  /// In en, this message translates to:
  /// **'Choose tags'**
  String get tagsTitle;

  /// No description provided for @descriptionHint.
  ///
  /// In en, this message translates to:
  /// **'Description'**
  String get descriptionHint;

  /// No description provided for @moreDetails.
  ///
  /// In en, this message translates to:
  /// **'More details'**
  String get moreDetails;

  /// No description provided for @attachPhoto.
  ///
  /// In en, this message translates to:
  /// **'Attach photo'**
  String get attachPhoto;

  /// No description provided for @takePhoto.
  ///
  /// In en, this message translates to:
  /// **'Take photo'**
  String get takePhoto;

  /// No description provided for @chooseFromLibrary.
  ///
  /// In en, this message translates to:
  /// **'Choose from library'**
  String get chooseFromLibrary;

  /// No description provided for @removePhoto.
  ///
  /// In en, this message translates to:
  /// **'Remove photo'**
  String get removePhoto;

  /// No description provided for @repeatInstall.
  ///
  /// In en, this message translates to:
  /// **'Repeat / Installment'**
  String get repeatInstall;

  /// No description provided for @repeatNone.
  ///
  /// In en, this message translates to:
  /// **'Does not repeat'**
  String get repeatNone;

  /// No description provided for @repeatOption.
  ///
  /// In en, this message translates to:
  /// **'Repeat'**
  String get repeatOption;

  /// No description provided for @installmentOption.
  ///
  /// In en, this message translates to:
  /// **'Installment'**
  String get installmentOption;

  /// No description provided for @frequency.
  ///
  /// In en, this message translates to:
  /// **'How often'**
  String get frequency;

  /// No description provided for @frequencyDaily.
  ///
  /// In en, this message translates to:
  /// **'Daily'**
  String get frequencyDaily;

  /// No description provided for @frequencyWeekly.
  ///
  /// In en, this message translates to:
  /// **'Weekly'**
  String get frequencyWeekly;

  /// No description provided for @frequencyMonthly.
  ///
  /// In en, this message translates to:
  /// **'Monthly'**
  String get frequencyMonthly;

  /// No description provided for @frequencyYearly.
  ///
  /// In en, this message translates to:
  /// **'Yearly'**
  String get frequencyYearly;

  /// No description provided for @installmentsCount.
  ///
  /// In en, this message translates to:
  /// **'Number of payments (including this one)'**
  String get installmentsCount;

  /// No description provided for @repeatLocked.
  ///
  /// In en, this message translates to:
  /// **'This transaction already repeats. Manage repeats in Settings.'**
  String get repeatLocked;

  /// No description provided for @copy.
  ///
  /// In en, this message translates to:
  /// **'Copy'**
  String get copy;

  /// No description provided for @bookmark.
  ///
  /// In en, this message translates to:
  /// **'Bookmark'**
  String get bookmark;

  /// No description provided for @removeBookmark.
  ///
  /// In en, this message translates to:
  /// **'Remove bookmark'**
  String get removeBookmark;

  /// No description provided for @deleteTxTitle.
  ///
  /// In en, this message translates to:
  /// **'Delete transaction?'**
  String get deleteTxTitle;

  /// No description provided for @deleteTxBody.
  ///
  /// In en, this message translates to:
  /// **'This can\'t be undone.'**
  String get deleteTxBody;

  /// No description provided for @sameAccountError.
  ///
  /// In en, this message translates to:
  /// **'Choose two different accounts'**
  String get sameAccountError;

  /// No description provided for @amountRequired.
  ///
  /// In en, this message translates to:
  /// **'Enter an amount greater than zero'**
  String get amountRequired;

  /// No description provided for @accountRequired.
  ///
  /// In en, this message translates to:
  /// **'Choose an account'**
  String get accountRequired;

  /// No description provided for @noAccountsYet.
  ///
  /// In en, this message translates to:
  /// **'Add an account first, then come back to record a transaction.'**
  String get noAccountsYet;

  /// No description provided for @noTransactionsHint.
  ///
  /// In en, this message translates to:
  /// **'No transactions yet. Tap + to add one.'**
  String get noTransactionsHint;

  /// No description provided for @transferLabel.
  ///
  /// In en, this message translates to:
  /// **'Transfer'**
  String get transferLabel;

  /// No description provided for @transactionSaved.
  ///
  /// In en, this message translates to:
  /// **'Saved'**
  String get transactionSaved;

  /// No description provided for @suggestionsFrom.
  ///
  /// In en, this message translates to:
  /// **'Recent notes'**
  String get suggestionsFrom;

  /// No description provided for @repeatSummaryRepeat.
  ///
  /// In en, this message translates to:
  /// **'Repeats {frequency}'**
  String repeatSummaryRepeat(String frequency);

  /// No description provided for @repeatSummaryInstallment.
  ///
  /// In en, this message translates to:
  /// **'{count} payments, {frequency}'**
  String repeatSummaryInstallment(int count, String frequency);

  /// No description provided for @photosCount.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 photo} other{{count} photos}}'**
  String photosCount(int count);

  /// No description provided for @searchTitle.
  ///
  /// In en, this message translates to:
  /// **'Search'**
  String get searchTitle;

  /// No description provided for @searchHint.
  ///
  /// In en, this message translates to:
  /// **'Search notes, categories, accounts…'**
  String get searchHint;

  /// No description provided for @searchPrompt.
  ///
  /// In en, this message translates to:
  /// **'Type to search all your transactions'**
  String get searchPrompt;

  /// No description provided for @noMatches.
  ///
  /// In en, this message translates to:
  /// **'No matches'**
  String get noMatches;

  /// No description provided for @bookmarksTitle.
  ///
  /// In en, this message translates to:
  /// **'Bookmarks'**
  String get bookmarksTitle;

  /// No description provided for @noBookmarks.
  ///
  /// In en, this message translates to:
  /// **'No bookmarked transactions yet. Open one and tap the star.'**
  String get noBookmarks;

  /// No description provided for @filterTitle.
  ///
  /// In en, this message translates to:
  /// **'Filter'**
  String get filterTitle;

  /// No description provided for @filterApply.
  ///
  /// In en, this message translates to:
  /// **'Apply'**
  String get filterApply;

  /// No description provided for @filterReset.
  ///
  /// In en, this message translates to:
  /// **'Reset'**
  String get filterReset;

  /// No description provided for @filterAll.
  ///
  /// In en, this message translates to:
  /// **'All'**
  String get filterAll;

  /// No description provided for @filterHint.
  ///
  /// In en, this message translates to:
  /// **'Choose what to include in the Trans views'**
  String get filterHint;

  /// No description provided for @filterAccount.
  ///
  /// In en, this message translates to:
  /// **'Account'**
  String get filterAccount;

  /// No description provided for @transferInLabel.
  ///
  /// In en, this message translates to:
  /// **'Transfer in'**
  String get transferInLabel;

  /// No description provided for @transferOutLabel.
  ///
  /// In en, this message translates to:
  /// **'Transfer out'**
  String get transferOutLabel;

  /// No description provided for @filterActive.
  ///
  /// In en, this message translates to:
  /// **'Filter is on'**
  String get filterActive;

  /// No description provided for @noTransactionsPeriod.
  ///
  /// In en, this message translates to:
  /// **'No transactions in this period.'**
  String get noTransactionsPeriod;

  /// No description provided for @noTransactionsDay.
  ///
  /// In en, this message translates to:
  /// **'Nothing recorded on this day.'**
  String get noTransactionsDay;

  /// No description provided for @summaryByGroup.
  ///
  /// In en, this message translates to:
  /// **'Expenses by account group'**
  String get summaryByGroup;

  /// No description provided for @summaryNoExpenses.
  ///
  /// In en, this message translates to:
  /// **'No expenses in this period.'**
  String get summaryNoExpenses;

  /// No description provided for @budgetTitle.
  ///
  /// In en, this message translates to:
  /// **'Budget'**
  String get budgetTitle;

  /// No description provided for @budgetTotal.
  ///
  /// In en, this message translates to:
  /// **'Total budget'**
  String get budgetTotal;

  /// No description provided for @budgetSpent.
  ///
  /// In en, this message translates to:
  /// **'Spent'**
  String get budgetSpent;

  /// No description provided for @budgetRemaining.
  ///
  /// In en, this message translates to:
  /// **'Remaining'**
  String get budgetRemaining;

  /// No description provided for @budgetOver.
  ///
  /// In en, this message translates to:
  /// **'Over budget'**
  String get budgetOver;

  /// No description provided for @budgetNone.
  ///
  /// In en, this message translates to:
  /// **'No budget set yet. Open Budgets to add one.'**
  String get budgetNone;

  /// No description provided for @budgetToday.
  ///
  /// In en, this message translates to:
  /// **'Today'**
  String get budgetToday;

  /// No description provided for @budgetPace.
  ///
  /// In en, this message translates to:
  /// **'Spending is ahead of the calendar'**
  String get budgetPace;

  /// No description provided for @descriptionSearchHint.
  ///
  /// In en, this message translates to:
  /// **'Search descriptions'**
  String get descriptionSearchHint;

  /// No description provided for @noDescriptions.
  ///
  /// In en, this message translates to:
  /// **'No transactions with a description in this period.'**
  String get noDescriptions;

  /// No description provided for @goToThisMonth.
  ///
  /// In en, this message translates to:
  /// **'Go to this month'**
  String get goToThisMonth;

  /// No description provided for @goToThisYear.
  ///
  /// In en, this message translates to:
  /// **'Go to this year'**
  String get goToThisYear;

  /// No description provided for @previousPeriod.
  ///
  /// In en, this message translates to:
  /// **'Previous'**
  String get previousPeriod;

  /// No description provided for @nextPeriod.
  ///
  /// In en, this message translates to:
  /// **'Next'**
  String get nextPeriod;

  /// No description provided for @closeLabel.
  ///
  /// In en, this message translates to:
  /// **'Close'**
  String get closeLabel;

  /// No description provided for @netLabel.
  ///
  /// In en, this message translates to:
  /// **'Net'**
  String get netLabel;

  /// No description provided for @feeNote.
  ///
  /// In en, this message translates to:
  /// **'Fee {amount}'**
  String feeNote(String amount);

  /// No description provided for @selectedOfTotal.
  ///
  /// In en, this message translates to:
  /// **'{selected} of {total}'**
  String selectedOfTotal(int selected, int total);

  /// No description provided for @transactionsCount.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 transaction} other{{count} transactions}}'**
  String transactionsCount(int count);

  /// No description provided for @savingsRate.
  ///
  /// In en, this message translates to:
  /// **'Savings rate {percent}%'**
  String savingsRate(int percent);

  /// No description provided for @highestSpendingMonth.
  ///
  /// In en, this message translates to:
  /// **'Highest spending: {month}'**
  String highestSpendingMonth(String month);

  /// No description provided for @topCategoryChip.
  ///
  /// In en, this message translates to:
  /// **'Top: {category} {amount}'**
  String topCategoryChip(String category, String amount);

  /// No description provided for @transferFees.
  ///
  /// In en, this message translates to:
  /// **'Transfer fees'**
  String get transferFees;

  /// No description provided for @exportExcel.
  ///
  /// In en, this message translates to:
  /// **'Export to a spreadsheet'**
  String get exportExcel;

  /// No description provided for @exportTitle.
  ///
  /// In en, this message translates to:
  /// **'Export transactions'**
  String get exportTitle;

  /// No description provided for @exportAllTime.
  ///
  /// In en, this message translates to:
  /// **'All time'**
  String get exportAllTime;

  /// No description provided for @exportFilterNote.
  ///
  /// In en, this message translates to:
  /// **'A filter is on, so only the matching transactions are exported.'**
  String get exportFilterNote;

  /// No description provided for @exportNothing.
  ///
  /// In en, this message translates to:
  /// **'There are no transactions to export for this choice.'**
  String get exportNothing;

  /// No description provided for @exportFormatXlsx.
  ///
  /// In en, this message translates to:
  /// **'Excel (.xlsx)'**
  String get exportFormatXlsx;

  /// No description provided for @exportFormatCsv.
  ///
  /// In en, this message translates to:
  /// **'CSV (.csv)'**
  String get exportFormatCsv;

  /// No description provided for @exportFailed.
  ///
  /// In en, this message translates to:
  /// **'Couldn\'t create the file. Please try again.'**
  String get exportFailed;

  /// No description provided for @colType.
  ///
  /// In en, this message translates to:
  /// **'Type'**
  String get colType;

  /// No description provided for @colSubcategory.
  ///
  /// In en, this message translates to:
  /// **'Subcategory'**
  String get colSubcategory;

  /// No description provided for @colToAccount.
  ///
  /// In en, this message translates to:
  /// **'To account'**
  String get colToAccount;

  /// No description provided for @colAmount.
  ///
  /// In en, this message translates to:
  /// **'Amount'**
  String get colAmount;

  /// No description provided for @colFee.
  ///
  /// In en, this message translates to:
  /// **'Fee'**
  String get colFee;

  /// No description provided for @colBookmarked.
  ///
  /// In en, this message translates to:
  /// **'Bookmarked'**
  String get colBookmarked;

  /// No description provided for @exportYes.
  ///
  /// In en, this message translates to:
  /// **'Yes'**
  String get exportYes;

  /// No description provided for @exportSheetName.
  ///
  /// In en, this message translates to:
  /// **'Transactions'**
  String get exportSheetName;

  /// No description provided for @periodWeek.
  ///
  /// In en, this message translates to:
  /// **'Week'**
  String get periodWeek;

  /// No description provided for @periodMonth.
  ///
  /// In en, this message translates to:
  /// **'Month'**
  String get periodMonth;

  /// No description provided for @periodQuarter.
  ///
  /// In en, this message translates to:
  /// **'Quarter'**
  String get periodQuarter;

  /// No description provided for @periodYear.
  ///
  /// In en, this message translates to:
  /// **'Year'**
  String get periodYear;

  /// No description provided for @budgetSetting.
  ///
  /// In en, this message translates to:
  /// **'Budgets'**
  String get budgetSetting;

  /// No description provided for @budgetRemainingMonthly.
  ///
  /// In en, this message translates to:
  /// **'Remaining (monthly)'**
  String get budgetRemainingMonthly;

  /// No description provided for @budgetByCategory.
  ///
  /// In en, this message translates to:
  /// **'By category'**
  String get budgetByCategory;

  /// No description provided for @budgetNotBudgeted.
  ///
  /// In en, this message translates to:
  /// **'Not budgeted'**
  String get budgetNotBudgeted;

  /// No description provided for @sortAmount.
  ///
  /// In en, this message translates to:
  /// **'Amount'**
  String get sortAmount;

  /// No description provided for @sortCount.
  ///
  /// In en, this message translates to:
  /// **'Count'**
  String get sortCount;

  /// No description provided for @sortName.
  ///
  /// In en, this message translates to:
  /// **'Name'**
  String get sortName;

  /// No description provided for @sortReverse.
  ///
  /// In en, this message translates to:
  /// **'Reverse order'**
  String get sortReverse;

  /// No description provided for @noNote.
  ///
  /// In en, this message translates to:
  /// **'(no note)'**
  String get noNote;

  /// No description provided for @budgetNotSetShort.
  ///
  /// In en, this message translates to:
  /// **'No budget set'**
  String get budgetNotSetShort;

  /// No description provided for @overallBudget.
  ///
  /// In en, this message translates to:
  /// **'Overall monthly budget'**
  String get overallBudget;

  /// No description provided for @categoryBudgets.
  ///
  /// In en, this message translates to:
  /// **'Category budgets (monthly)'**
  String get categoryBudgets;

  /// No description provided for @budgetHelp.
  ///
  /// In en, this message translates to:
  /// **'Leave a field empty for no budget. A category budget also covers its subcategories. With no overall budget, the category budgets add up to the total.'**
  String get budgetHelp;

  /// No description provided for @budgetSaved.
  ///
  /// In en, this message translates to:
  /// **'Budget saved'**
  String get budgetSaved;

  /// No description provided for @statsFiltersIgnored.
  ///
  /// In en, this message translates to:
  /// **'Stats always include every transaction, whatever the Trans filter says.'**
  String get statsFiltersIgnored;

  /// No description provided for @quarterLabel.
  ///
  /// In en, this message translates to:
  /// **'Q{quarter} {year}'**
  String quarterLabel(int quarter, int year);

  /// No description provided for @periodRange.
  ///
  /// In en, this message translates to:
  /// **'{start} – {end}'**
  String periodRange(String start, String end);

  /// No description provided for @budgetOfBudget.
  ///
  /// In en, this message translates to:
  /// **'{spent} of {budget}'**
  String budgetOfBudget(String spent, String budget);

  /// No description provided for @sectionTrans.
  ///
  /// In en, this message translates to:
  /// **'Journal'**
  String get sectionTrans;

  /// No description provided for @sectionCategoryAccounts.
  ///
  /// In en, this message translates to:
  /// **'Categories and accounts'**
  String get sectionCategoryAccounts;

  /// No description provided for @sectionSettings.
  ///
  /// In en, this message translates to:
  /// **'App'**
  String get sectionSettings;

  /// No description provided for @transactionSettings.
  ///
  /// In en, this message translates to:
  /// **'Periods and weeks'**
  String get transactionSettings;

  /// No description provided for @repeatSetting.
  ///
  /// In en, this message translates to:
  /// **'Recurring'**
  String get repeatSetting;

  /// No description provided for @copyPasteSettings.
  ///
  /// In en, this message translates to:
  /// **'Duplicating'**
  String get copyPasteSettings;

  /// No description provided for @tagSettings.
  ///
  /// In en, this message translates to:
  /// **'Tags'**
  String get tagSettings;

  /// No description provided for @backupTitle.
  ///
  /// In en, this message translates to:
  /// **'Backup'**
  String get backupTitle;

  /// No description provided for @passcodeTitle.
  ///
  /// In en, this message translates to:
  /// **'Passcode'**
  String get passcodeTitle;

  /// No description provided for @mainCurrency.
  ///
  /// In en, this message translates to:
  /// **'Main currency'**
  String get mainCurrency;

  /// No description provided for @subCurrency.
  ///
  /// In en, this message translates to:
  /// **'Second currency'**
  String get subCurrency;

  /// No description provided for @alarmSetting.
  ///
  /// In en, this message translates to:
  /// **'Reminder'**
  String get alarmSetting;

  /// No description provided for @styleSetting.
  ///
  /// In en, this message translates to:
  /// **'Style'**
  String get styleSetting;

  /// No description provided for @languageSetting.
  ///
  /// In en, this message translates to:
  /// **'Language'**
  String get languageSetting;

  /// No description provided for @on.
  ///
  /// In en, this message translates to:
  /// **'On'**
  String get on;

  /// No description provided for @off.
  ///
  /// In en, this message translates to:
  /// **'Off'**
  String get off;

  /// No description provided for @none.
  ///
  /// In en, this message translates to:
  /// **'None'**
  String get none;

  /// No description provided for @exchangeRates.
  ///
  /// In en, this message translates to:
  /// **'Exchange rates'**
  String get exchangeRates;

  /// No description provided for @mainCurrencyNote.
  ///
  /// In en, this message translates to:
  /// **'Only the symbol changes. Amounts you have already recorded are not converted.'**
  String get mainCurrencyNote;

  /// No description provided for @subCurrencyNote.
  ///
  /// In en, this message translates to:
  /// **'Also show amounts in this currency, using your exchange rates. It is shown beside totals and while you type an amount.'**
  String get subCurrencyNote;

  /// No description provided for @subCurrencyNoRate.
  ///
  /// In en, this message translates to:
  /// **'No exchange rate is set for this pair yet.'**
  String get subCurrencyNoRate;

  /// No description provided for @setRates.
  ///
  /// In en, this message translates to:
  /// **'Set exchange rates'**
  String get setRates;

  /// No description provided for @ratesHelp.
  ///
  /// In en, this message translates to:
  /// **'How much of one currency one unit of another is worth. You only need to fill in what you use; the reverse is worked out for you.'**
  String get ratesHelp;

  /// No description provided for @rateInvalid.
  ///
  /// In en, this message translates to:
  /// **'Enter a rate above zero'**
  String get rateInvalid;

  /// No description provided for @ratesSaved.
  ///
  /// In en, this message translates to:
  /// **'Exchange rates saved'**
  String get ratesSaved;

  /// No description provided for @oneEquals.
  ///
  /// In en, this message translates to:
  /// **'1 {from} ='**
  String oneEquals(String from);

  /// No description provided for @approx.
  ///
  /// In en, this message translates to:
  /// **'≈ {amount}'**
  String approx(String amount);

  /// No description provided for @reverseRate.
  ///
  /// In en, this message translates to:
  /// **'1 {from} = {rate} {to}'**
  String reverseRate(String from, String rate, String to);

  /// No description provided for @currencyOption.
  ///
  /// In en, this message translates to:
  /// **'{name} ({symbol})'**
  String currencyOption(String name, String symbol);

  /// No description provided for @monthStartsOn.
  ///
  /// In en, this message translates to:
  /// **'Month starts on day'**
  String get monthStartsOn;

  /// No description provided for @monthStartHelp.
  ///
  /// In en, this message translates to:
  /// **'For example, set 25 if your pay cycle runs from the 25th. A month with fewer days ends on its last day.'**
  String get monthStartHelp;

  /// No description provided for @weekStartsOn.
  ///
  /// In en, this message translates to:
  /// **'Week starts on'**
  String get weekStartsOn;

  /// No description provided for @sunday.
  ///
  /// In en, this message translates to:
  /// **'Sunday'**
  String get sunday;

  /// No description provided for @monday.
  ///
  /// In en, this message translates to:
  /// **'Monday'**
  String get monday;

  /// No description provided for @periodPreview.
  ///
  /// In en, this message translates to:
  /// **'This month runs'**
  String get periodPreview;

  /// No description provided for @dayNumber.
  ///
  /// In en, this message translates to:
  /// **'Day {day}'**
  String dayNumber(int day);

  /// No description provided for @repeatEmpty.
  ///
  /// In en, this message translates to:
  /// **'No repeating transactions yet. Choose Repeat / Installment when you record one.'**
  String get repeatEmpty;

  /// No description provided for @repeatPaused.
  ///
  /// In en, this message translates to:
  /// **'Paused'**
  String get repeatPaused;

  /// No description provided for @repeatFinished.
  ///
  /// In en, this message translates to:
  /// **'Completed'**
  String get repeatFinished;

  /// No description provided for @deleteRepeatTitle.
  ///
  /// In en, this message translates to:
  /// **'Delete this repeat?'**
  String get deleteRepeatTitle;

  /// No description provided for @deleteRepeatBody.
  ///
  /// In en, this message translates to:
  /// **'No new transactions will be made. The ones it already made stay.'**
  String get deleteRepeatBody;

  /// No description provided for @copyIntro.
  ///
  /// In en, this message translates to:
  /// **'Choose what is filled in when you copy a transaction. The date is always today, and photos are never copied.'**
  String get copyIntro;

  /// No description provided for @copyAmount.
  ///
  /// In en, this message translates to:
  /// **'Amount'**
  String get copyAmount;

  /// No description provided for @copyCategory.
  ///
  /// In en, this message translates to:
  /// **'Category'**
  String get copyCategory;

  /// No description provided for @copyNote.
  ///
  /// In en, this message translates to:
  /// **'Note'**
  String get copyNote;

  /// No description provided for @copyDescription.
  ///
  /// In en, this message translates to:
  /// **'Description'**
  String get copyDescription;

  /// No description provided for @copyTags.
  ///
  /// In en, this message translates to:
  /// **'Tags'**
  String get copyTags;

  /// No description provided for @addTagTitle.
  ///
  /// In en, this message translates to:
  /// **'Add tag'**
  String get addTagTitle;

  /// No description provided for @renameTag.
  ///
  /// In en, this message translates to:
  /// **'Rename tag'**
  String get renameTag;

  /// No description provided for @tagsEmpty.
  ///
  /// In en, this message translates to:
  /// **'No tags yet. Add tags when you record a transaction, or tap + here.'**
  String get tagsEmpty;

  /// No description provided for @deleteTagTitle.
  ///
  /// In en, this message translates to:
  /// **'Delete tag?'**
  String get deleteTagTitle;

  /// No description provided for @repeatNext.
  ///
  /// In en, this message translates to:
  /// **'Next: {date}'**
  String repeatNext(String date);

  /// No description provided for @repeatProgress.
  ///
  /// In en, this message translates to:
  /// **'{done} of {total} payments'**
  String repeatProgress(int done, int total);

  /// No description provided for @deleteTagBody.
  ///
  /// In en, this message translates to:
  /// **'“{name}” will be deleted and taken off {count, plural, =0{no transactions} =1{1 transaction} other{{count} transactions}}.'**
  String deleteTagBody(String name, int count);

  /// No description provided for @backupExport.
  ///
  /// In en, this message translates to:
  /// **'Export backup'**
  String get backupExport;

  /// No description provided for @backupExportHint.
  ///
  /// In en, this message translates to:
  /// **'Saves your data and photos in one file to keep, or to move to another phone.'**
  String get backupExportHint;

  /// No description provided for @backupImport.
  ///
  /// In en, this message translates to:
  /// **'Import backup'**
  String get backupImport;

  /// No description provided for @backupImportHint.
  ///
  /// In en, this message translates to:
  /// **'Replaces everything in the app with the contents of a backup file.'**
  String get backupImportHint;

  /// No description provided for @backupReset.
  ///
  /// In en, this message translates to:
  /// **'Reset everything'**
  String get backupReset;

  /// No description provided for @backupResetHint.
  ///
  /// In en, this message translates to:
  /// **'Deletes all your data and settings and starts fresh.'**
  String get backupResetHint;

  /// No description provided for @importConfirmTitle.
  ///
  /// In en, this message translates to:
  /// **'Replace all data?'**
  String get importConfirmTitle;

  /// No description provided for @resetConfirmTitle.
  ///
  /// In en, this message translates to:
  /// **'Reset everything?'**
  String get resetConfirmTitle;

  /// No description provided for @resetConfirmBody.
  ///
  /// In en, this message translates to:
  /// **'All accounts, transactions, photos and settings will be permanently deleted. This cannot be undone. Type RESET to confirm.'**
  String get resetConfirmBody;

  /// No description provided for @resetWord.
  ///
  /// In en, this message translates to:
  /// **'RESET'**
  String get resetWord;

  /// No description provided for @backupRestored.
  ///
  /// In en, this message translates to:
  /// **'Backup restored'**
  String get backupRestored;

  /// No description provided for @resetDone.
  ///
  /// In en, this message translates to:
  /// **'Everything was reset'**
  String get resetDone;

  /// No description provided for @backupShareFailed.
  ///
  /// In en, this message translates to:
  /// **'Couldn\'t create the backup. Please try again.'**
  String get backupShareFailed;

  /// No description provided for @backupNotABackup.
  ///
  /// In en, this message translates to:
  /// **'That file isn\'t a WAIS backup.'**
  String get backupNotABackup;

  /// No description provided for @backupDamaged.
  ///
  /// In en, this message translates to:
  /// **'That backup file is damaged and can\'t be used.'**
  String get backupDamaged;

  /// No description provided for @backupTooNew.
  ///
  /// In en, this message translates to:
  /// **'That backup was made by a newer version of the app. Update the app and try again.'**
  String get backupTooNew;

  /// No description provided for @backupTooLarge.
  ///
  /// In en, this message translates to:
  /// **'That file is too large to be a backup.'**
  String get backupTooLarge;

  /// No description provided for @backupFailed.
  ///
  /// In en, this message translates to:
  /// **'Something went wrong. Nothing was changed.'**
  String get backupFailed;

  /// No description provided for @replaceAction.
  ///
  /// In en, this message translates to:
  /// **'Replace'**
  String get replaceAction;

  /// No description provided for @importConfirmBody.
  ///
  /// In en, this message translates to:
  /// **'This backup was made on {date} and has {photos, plural, =0{no photos} =1{1 photo} other{{photos} photos}}. Everything currently in the app will be replaced.'**
  String importConfirmBody(String date, int photos);

  /// No description provided for @enterPasscode.
  ///
  /// In en, this message translates to:
  /// **'Enter passcode'**
  String get enterPasscode;

  /// No description provided for @newPasscode.
  ///
  /// In en, this message translates to:
  /// **'Enter a new passcode'**
  String get newPasscode;

  /// No description provided for @confirmPasscode.
  ///
  /// In en, this message translates to:
  /// **'Enter it again to confirm'**
  String get confirmPasscode;

  /// No description provided for @currentPasscode.
  ///
  /// In en, this message translates to:
  /// **'Enter your current passcode'**
  String get currentPasscode;

  /// No description provided for @passcodeWrong.
  ///
  /// In en, this message translates to:
  /// **'Wrong passcode'**
  String get passcodeWrong;

  /// No description provided for @passcodeMismatch.
  ///
  /// In en, this message translates to:
  /// **'The passcodes didn\'t match. Try again.'**
  String get passcodeMismatch;

  /// No description provided for @passcodeOn.
  ///
  /// In en, this message translates to:
  /// **'Turn on passcode'**
  String get passcodeOn;

  /// No description provided for @passcodeOff.
  ///
  /// In en, this message translates to:
  /// **'Turn off passcode'**
  String get passcodeOff;

  /// No description provided for @changePasscode.
  ///
  /// In en, this message translates to:
  /// **'Change passcode'**
  String get changePasscode;

  /// No description provided for @useBiometrics.
  ///
  /// In en, this message translates to:
  /// **'Unlock with Face ID / Touch ID'**
  String get useBiometrics;

  /// No description provided for @biometricReason.
  ///
  /// In en, this message translates to:
  /// **'Unlock WAIS'**
  String get biometricReason;

  /// No description provided for @biometricsUnavailable.
  ///
  /// In en, this message translates to:
  /// **'Not available on this device'**
  String get biometricsUnavailable;

  /// No description provided for @passcodeIntro.
  ///
  /// In en, this message translates to:
  /// **'Ask for a passcode when you open the app or come back to it. The passcode is 4 digits and is kept only on this device.'**
  String get passcodeIntro;

  /// No description provided for @passcodeBackspace.
  ///
  /// In en, this message translates to:
  /// **'Delete'**
  String get passcodeBackspace;

  /// No description provided for @useBiometricButton.
  ///
  /// In en, this message translates to:
  /// **'Use Face ID / Touch ID'**
  String get useBiometricButton;

  /// No description provided for @passcodeSetDone.
  ///
  /// In en, this message translates to:
  /// **'Passcode turned on'**
  String get passcodeSetDone;

  /// No description provided for @passcodeOffDone.
  ///
  /// In en, this message translates to:
  /// **'Passcode turned off'**
  String get passcodeOffDone;

  /// No description provided for @passcodeChangedDone.
  ///
  /// In en, this message translates to:
  /// **'Passcode changed'**
  String get passcodeChangedDone;

  /// No description provided for @passcodeWait.
  ///
  /// In en, this message translates to:
  /// **'Too many attempts. Try again in {seconds}s.'**
  String passcodeWait(int seconds);

  /// No description provided for @alarmIntro.
  ///
  /// In en, this message translates to:
  /// **'Get a notification every day to remind you to record your income and expenses.'**
  String get alarmIntro;

  /// No description provided for @reminderEnable.
  ///
  /// In en, this message translates to:
  /// **'Daily reminder'**
  String get reminderEnable;

  /// No description provided for @reminderTime.
  ///
  /// In en, this message translates to:
  /// **'Reminder time'**
  String get reminderTime;

  /// No description provided for @reminderDenied.
  ///
  /// In en, this message translates to:
  /// **'Notifications are turned off for WAIS. Turn them on in your phone\'s Settings to get reminders.'**
  String get reminderDenied;

  /// No description provided for @reminderTitle.
  ///
  /// In en, this message translates to:
  /// **'Time to log your spending'**
  String get reminderTitle;

  /// No description provided for @reminderBody.
  ///
  /// In en, this message translates to:
  /// **'Add today\'s income and expenses to stay on track.'**
  String get reminderBody;

  /// No description provided for @styleIntro.
  ///
  /// In en, this message translates to:
  /// **'Choose the accent colour used for buttons, highlights and the selected tab.'**
  String get styleIntro;

  /// No description provided for @systemDefault.
  ///
  /// In en, this message translates to:
  /// **'Same as the phone'**
  String get systemDefault;

  /// No description provided for @languageIntro.
  ///
  /// In en, this message translates to:
  /// **'English is the only language for now. More will be added over time.'**
  String get languageIntro;

  /// No description provided for @languageName_en.
  ///
  /// In en, this message translates to:
  /// **'English'**
  String get languageName_en;

  /// No description provided for @accentTeal.
  ///
  /// In en, this message translates to:
  /// **'Teal'**
  String get accentTeal;

  /// No description provided for @accentIndigo.
  ///
  /// In en, this message translates to:
  /// **'Indigo'**
  String get accentIndigo;

  /// No description provided for @accentViolet.
  ///
  /// In en, this message translates to:
  /// **'Violet'**
  String get accentViolet;

  /// No description provided for @accentPink.
  ///
  /// In en, this message translates to:
  /// **'Pink'**
  String get accentPink;

  /// No description provided for @accentAmber.
  ///
  /// In en, this message translates to:
  /// **'Amber'**
  String get accentAmber;

  /// No description provided for @accentSky.
  ///
  /// In en, this message translates to:
  /// **'Sky'**
  String get accentSky;

  /// No description provided for @aboutTitle.
  ///
  /// In en, this message translates to:
  /// **'About WAIS'**
  String get aboutTitle;

  /// No description provided for @aboutTagline.
  ///
  /// In en, this message translates to:
  /// **'Write it down. Be wais.'**
  String get aboutTagline;

  /// No description provided for @aboutIntro.
  ///
  /// In en, this message translates to:
  /// **'Wais is Filipino for savvy with money. This app helps by keeping your records straight.'**
  String get aboutIntro;

  /// No description provided for @partWallet.
  ///
  /// In en, this message translates to:
  /// **'Wallet'**
  String get partWallet;

  /// No description provided for @partWalletBody.
  ///
  /// In en, this message translates to:
  /// **'The cash in your pocket. Add a Cash account and its balance is always in hand.'**
  String get partWalletBody;

  /// No description provided for @partAccounts.
  ///
  /// In en, this message translates to:
  /// **'Accounts'**
  String get partAccounts;

  /// No description provided for @partAccountsBody.
  ///
  /// In en, this message translates to:
  /// **'Banks, e-wallets, savings and cards, each with its own balance.'**
  String get partAccountsBody;

  /// No description provided for @partIncome.
  ///
  /// In en, this message translates to:
  /// **'Income'**
  String get partIncome;

  /// No description provided for @partIncomeBody.
  ///
  /// In en, this message translates to:
  /// **'Money coming in: pay, gifts, dividends.'**
  String get partIncomeBody;

  /// No description provided for @partSpending.
  ///
  /// In en, this message translates to:
  /// **'Spending'**
  String get partSpending;

  /// No description provided for @partSpendingBody.
  ///
  /// In en, this message translates to:
  /// **'Money going out, transfer fees included, measured against your budgets.'**
  String get partSpendingBody;

  /// No description provided for @aboutPrivate.
  ///
  /// In en, this message translates to:
  /// **'Everything stays on this phone. Nothing is sent anywhere.'**
  String get aboutPrivate;

  /// No description provided for @aboutSetting.
  ///
  /// In en, this message translates to:
  /// **'About WAIS'**
  String get aboutSetting;

  /// No description provided for @backupNotEncrypted.
  ///
  /// In en, this message translates to:
  /// **'Backup files are not encrypted. Anyone who has the file can read your records, so keep it somewhere safe.'**
  String get backupNotEncrypted;

  /// No description provided for @statsBreakdown.
  ///
  /// In en, this message translates to:
  /// **'Chart'**
  String get statsBreakdown;

  /// No description provided for @statsNotes.
  ///
  /// In en, this message translates to:
  /// **'Notes'**
  String get statsNotes;

  /// No description provided for @netWorth.
  ///
  /// In en, this message translates to:
  /// **'Net worth'**
  String get netWorth;

  /// No description provided for @sortBy.
  ///
  /// In en, this message translates to:
  /// **'Sort by'**
  String get sortBy;

  /// No description provided for @sortHighFirst.
  ///
  /// In en, this message translates to:
  /// **'Highest first'**
  String get sortHighFirst;

  /// No description provided for @sortLowFirst.
  ///
  /// In en, this message translates to:
  /// **'Lowest first'**
  String get sortLowFirst;

  /// No description provided for @sortAToZ.
  ///
  /// In en, this message translates to:
  /// **'A–Z'**
  String get sortAToZ;

  /// No description provided for @sortZToA.
  ///
  /// In en, this message translates to:
  /// **'Z–A'**
  String get sortZToA;
}

class _AppLocalizationsDelegate
    extends LocalizationsDelegate<AppLocalizations> {
  const _AppLocalizationsDelegate();

  @override
  Future<AppLocalizations> load(Locale locale) {
    return SynchronousFuture<AppLocalizations>(lookupAppLocalizations(locale));
  }

  @override
  bool isSupported(Locale locale) =>
      <String>['en'].contains(locale.languageCode);

  @override
  bool shouldReload(_AppLocalizationsDelegate old) => false;
}

AppLocalizations lookupAppLocalizations(Locale locale) {
  // Lookup logic when only language code is specified.
  switch (locale.languageCode) {
    case 'en':
      return AppLocalizationsEn();
  }

  throw FlutterError(
    'AppLocalizations.delegate failed to load unsupported locale "$locale". This is likely '
    'an issue with the localizations generation tool. Please file an issue '
    'on GitHub with a reproducible sample app and the gen-l10n configuration '
    'that was used.',
  );
}
