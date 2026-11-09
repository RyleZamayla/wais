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
  /// **'CashCompass'**
  String get appName;

  /// No description provided for @tabStats.
  ///
  /// In en, this message translates to:
  /// **'Stats'**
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
  /// **'Trans.'**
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
  /// **'Daily'**
  String get tabDaily;

  /// No description provided for @tabCalendar.
  ///
  /// In en, this message translates to:
  /// **'Calendar'**
  String get tabCalendar;

  /// No description provided for @tabMonthly.
  ///
  /// In en, this message translates to:
  /// **'Monthly'**
  String get tabMonthly;

  /// No description provided for @tabSummary.
  ///
  /// In en, this message translates to:
  /// **'Summary'**
  String get tabSummary;

  /// No description provided for @tabDescription.
  ///
  /// In en, this message translates to:
  /// **'Description'**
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
  /// **'Balance payable'**
  String get balancePayable;

  /// No description provided for @outstandingBalance.
  ///
  /// In en, this message translates to:
  /// **'Outstanding'**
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
  /// **'Accounts Setting'**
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
  /// **'Income Category Setting'**
  String get incomeCategorySetting;

  /// No description provided for @expenseCategorySetting.
  ///
  /// In en, this message translates to:
  /// **'Expenses Category Setting'**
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
  /// **'No budget set yet. Tap Budget Setting to add one.'**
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
  /// **'Export data to Excel'**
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
  /// **'Budget Setting'**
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
