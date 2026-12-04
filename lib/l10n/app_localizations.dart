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

  /// No description provided for @settingsTitle.
  ///
  /// In en, this message translates to:
  /// **'Settings'**
  String get settingsTitle;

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
  /// **'Owed'**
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

  /// No description provided for @repeatOnDate.
  ///
  /// In en, this message translates to:
  /// **'Same date'**
  String get repeatOnDate;

  /// No description provided for @repeatOnWeekday.
  ///
  /// In en, this message translates to:
  /// **'Same weekday'**
  String get repeatOnWeekday;

  /// No description provided for @repeatOnSameWeekday.
  ///
  /// In en, this message translates to:
  /// **'Same weekday'**
  String get repeatOnSameWeekday;

  /// No description provided for @repeatOnOtherWeekday.
  ///
  /// In en, this message translates to:
  /// **'Pick a weekday'**
  String get repeatOnOtherWeekday;

  /// No description provided for @repeatOnDateHint.
  ///
  /// In en, this message translates to:
  /// **'Follows the date of this transaction.'**
  String get repeatOnDateHint;

  /// No description provided for @repeatOnWeekdayHint.
  ///
  /// In en, this message translates to:
  /// **'Handy when a payee does not take payments on weekends.'**
  String get repeatOnWeekdayHint;

  /// No description provided for @ordinalFirst.
  ///
  /// In en, this message translates to:
  /// **'First'**
  String get ordinalFirst;

  /// No description provided for @ordinalSecond.
  ///
  /// In en, this message translates to:
  /// **'Second'**
  String get ordinalSecond;

  /// No description provided for @ordinalThird.
  ///
  /// In en, this message translates to:
  /// **'Third'**
  String get ordinalThird;

  /// No description provided for @ordinalFourth.
  ///
  /// In en, this message translates to:
  /// **'Fourth'**
  String get ordinalFourth;

  /// No description provided for @ordinalLast.
  ///
  /// In en, this message translates to:
  /// **'Last'**
  String get ordinalLast;

  /// No description provided for @weekdayWhich.
  ///
  /// In en, this message translates to:
  /// **'Which one'**
  String get weekdayWhich;

  /// No description provided for @weekdayDay.
  ///
  /// In en, this message translates to:
  /// **'Day'**
  String get weekdayDay;

  /// No description provided for @repeatWhenWeekly.
  ///
  /// In en, this message translates to:
  /// **'Repeats every {weekday}'**
  String repeatWhenWeekly(String weekday);

  /// No description provided for @repeatWhenMonthly.
  ///
  /// In en, this message translates to:
  /// **'Repeats on the {ordinal} {weekday} of each month'**
  String repeatWhenMonthly(String ordinal, String weekday);

  /// No description provided for @repeatWhenYearly.
  ///
  /// In en, this message translates to:
  /// **'Repeats on the {ordinal} {weekday} of the month each year'**
  String repeatWhenYearly(String ordinal, String weekday);

  /// No description provided for @repeatSummaryInstallmentWhen.
  ///
  /// In en, this message translates to:
  /// **'{count} payments. {when}'**
  String repeatSummaryInstallmentWhen(int count, String when);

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

  /// No description provided for @periodCustom.
  ///
  /// In en, this message translates to:
  /// **'Custom'**
  String get periodCustom;

  /// No description provided for @customFrom.
  ///
  /// In en, this message translates to:
  /// **'From'**
  String get customFrom;

  /// No description provided for @customTo.
  ///
  /// In en, this message translates to:
  /// **'To'**
  String get customTo;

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
  /// **'Leave a field empty for no budget. A category budget also covers its subcategories, so budgets are set on main categories only. With no overall budget, the category budgets add up to the total.'**
  String get budgetHelp;

  /// No description provided for @budgetCovers.
  ///
  /// In en, this message translates to:
  /// **'Includes {names}'**
  String budgetCovers(String names);

  /// No description provided for @budgetNoCategories.
  ///
  /// In en, this message translates to:
  /// **'No expense categories yet. Add one to give it a budget.'**
  String get budgetNoCategories;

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

  /// No description provided for @mainCurrencyNote.
  ///
  /// In en, this message translates to:
  /// **'Only the symbol changes. Amounts you have already recorded are not converted.'**
  String get mainCurrencyNote;

  /// No description provided for @rateInvalid.
  ///
  /// In en, this message translates to:
  /// **'Enter a rate above zero'**
  String get rateInvalid;

  /// No description provided for @oneEquals.
  ///
  /// In en, this message translates to:
  /// **'1 {from} ='**
  String oneEquals(String from);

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
  /// **'Get a notification every day to remind you to record your income and expenses. If you have already logged something that day, it stays quiet.'**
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

  /// No description provided for @themeLabel.
  ///
  /// In en, this message translates to:
  /// **'Appearance'**
  String get themeLabel;

  /// No description provided for @themeDark.
  ///
  /// In en, this message translates to:
  /// **'Dark'**
  String get themeDark;

  /// No description provided for @themeLight.
  ///
  /// In en, this message translates to:
  /// **'Light'**
  String get themeLight;

  /// No description provided for @themeSystem.
  ///
  /// In en, this message translates to:
  /// **'Auto'**
  String get themeSystem;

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
  /// **'Everything you record stays on this phone.'**
  String get aboutPrivate;

  /// No description provided for @aboutSetting.
  ///
  /// In en, this message translates to:
  /// **'About WAIS'**
  String get aboutSetting;

  /// No description provided for @privacySetting.
  ///
  /// In en, this message translates to:
  /// **'Privacy policy'**
  String get privacySetting;

  /// No description provided for @privacySettingSubtitle.
  ///
  /// In en, this message translates to:
  /// **'What WAIS keeps, and where it stays'**
  String get privacySettingSubtitle;

  /// No description provided for @privacyTitle.
  ///
  /// In en, this message translates to:
  /// **'Privacy policy'**
  String get privacyTitle;

  /// No description provided for @privacyEffective.
  ///
  /// In en, this message translates to:
  /// **'Effective 30 November 2026'**
  String get privacyEffective;

  /// No description provided for @privacySummary.
  ///
  /// In en, this message translates to:
  /// **'WAIS keeps everything you enter on this phone. There are no accounts and no servers, and nothing is collected, sold or shared. Data leaves only when you export or back up, and for one optional exchange-rate lookup that sends two currency codes and a date.'**
  String get privacySummary;

  /// No description provided for @privacyHandlesTitle.
  ///
  /// In en, this message translates to:
  /// **'What WAIS keeps'**
  String get privacyHandlesTitle;

  /// No description provided for @privacyHandlesBody.
  ///
  /// In en, this message translates to:
  /// **'Everything is stored on this phone and is never sent to us:\n• Your accounts, transactions, budgets, goals and event budgets\n• Your settings, such as currency, language and reminder times\n• Your passcode, kept in the phone\'s secure storage\n• Photos or files you choose to attach or restore\n\nWAIS never asks for your name, email, phone number, location or contacts.'**
  String get privacyHandlesBody;

  /// No description provided for @privacyOnlineTitle.
  ///
  /// In en, this message translates to:
  /// **'The one online lookup'**
  String get privacyOnlineTitle;

  /// No description provided for @privacyOnlineBody.
  ///
  /// In en, this message translates to:
  /// **'When you record a transaction in a currency other than your main one, WAIS can fetch that day\'s exchange rate from Frankfurter (frankfurter.dev), which publishes European Central Bank rates. Only the two currency codes and the date are sent, never amounts, records or anything that identifies you. Like any internet request, the service can see your IP address. If it fails, you type the rate yourself.'**
  String get privacyOnlineBody;

  /// No description provided for @privacyNeverTitle.
  ///
  /// In en, this message translates to:
  /// **'What WAIS never does'**
  String get privacyNeverTitle;

  /// No description provided for @privacyNeverBody.
  ///
  /// In en, this message translates to:
  /// **'• No advertising, analytics, crash reporting or tracking\n• No selling, renting or sharing your data\n• No connection to your bank\n• No payment details: WAIS is a paid app, and Google Play handles your one-time purchase. There are no in-app purchases or subscriptions.'**
  String get privacyNeverBody;

  /// No description provided for @privacyPermissionsTitle.
  ///
  /// In en, this message translates to:
  /// **'Permissions'**
  String get privacyPermissionsTitle;

  /// No description provided for @privacyPermissionsBody.
  ///
  /// In en, this message translates to:
  /// **'• Biometrics: optional unlock. Android does the check and WAIS only learns yes or no.\n• Notifications and restart: your reminders, scheduled on the phone.\n• Camera or photos: only the picture you choose to attach.\n• Files and sharing: only when you restore, export or share, to a place you pick.\n• Internet: only for the exchange-rate lookup.\n• Widgets: show figures from your phone. Anyone who can see your home screen can see them.'**
  String get privacyPermissionsBody;

  /// No description provided for @privacyBackupsTitle.
  ///
  /// In en, this message translates to:
  /// **'Backups and exports'**
  String get privacyBackupsTitle;

  /// No description provided for @privacyBackupsBody.
  ///
  /// In en, this message translates to:
  /// **'Backup and export files are not encrypted, so anyone with the file can read it. Once you send one to email, cloud storage or another app, that place\'s own policy applies and WAIS has no access. Android\'s own device backup may also copy app data to your Google account, depending on your phone\'s settings.'**
  String get privacyBackupsBody;

  /// No description provided for @privacyDeleteTitle.
  ///
  /// In en, this message translates to:
  /// **'Keeping and deleting your data'**
  String get privacyDeleteTitle;

  /// No description provided for @privacyDeleteBody.
  ///
  /// In en, this message translates to:
  /// **'You decide how long data is kept. Delete records in the app, or clear WAIS\'s storage or uninstall it in Android settings to remove everything. Files you exported and any Google backup copies are separate and are yours to delete.'**
  String get privacyDeleteBody;

  /// No description provided for @privacyChildrenTitle.
  ///
  /// In en, this message translates to:
  /// **'Children'**
  String get privacyChildrenTitle;

  /// No description provided for @privacyChildrenBody.
  ///
  /// In en, this message translates to:
  /// **'WAIS is a general finance tool, not aimed at children under 13, and it collects no data from anyone.'**
  String get privacyChildrenBody;

  /// No description provided for @privacyChangesTitle.
  ///
  /// In en, this message translates to:
  /// **'Changes'**
  String get privacyChangesTitle;

  /// No description provided for @privacyChangesBody.
  ///
  /// In en, this message translates to:
  /// **'If WAIS changes in a way that affects your privacy, this policy and its date will be updated first.'**
  String get privacyChangesBody;

  /// No description provided for @privacyContactTitle.
  ///
  /// In en, this message translates to:
  /// **'Contact'**
  String get privacyContactTitle;

  /// No description provided for @privacyContactBody.
  ///
  /// In en, this message translates to:
  /// **'Published by RLX Forge. Questions: rylezamayla@rlx-dev.com'**
  String get privacyContactBody;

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

  /// No description provided for @eventsTitle.
  ///
  /// In en, this message translates to:
  /// **'Event budgets'**
  String get eventsTitle;

  /// No description provided for @eventsHelp.
  ///
  /// In en, this message translates to:
  /// **'Plan a one-off event, like a birthday, wedding or trip, and set aside a budget for it. This is separate from your monthly budget.'**
  String get eventsHelp;

  /// No description provided for @eventsEmpty.
  ///
  /// In en, this message translates to:
  /// **'No events yet'**
  String get eventsEmpty;

  /// No description provided for @eventsUpcoming.
  ///
  /// In en, this message translates to:
  /// **'Upcoming and ongoing'**
  String get eventsUpcoming;

  /// No description provided for @eventsPast.
  ///
  /// In en, this message translates to:
  /// **'Past'**
  String get eventsPast;

  /// No description provided for @eventsFinished.
  ///
  /// In en, this message translates to:
  /// **'Finished'**
  String get eventsFinished;

  /// No description provided for @eventMarkFinished.
  ///
  /// In en, this message translates to:
  /// **'Mark as finished'**
  String get eventMarkFinished;

  /// No description provided for @eventReopen.
  ///
  /// In en, this message translates to:
  /// **'Reopen event'**
  String get eventReopen;

  /// No description provided for @eventFinishedBadge.
  ///
  /// In en, this message translates to:
  /// **'Finished'**
  String get eventFinishedBadge;

  /// No description provided for @eventMarkedFinished.
  ///
  /// In en, this message translates to:
  /// **'Marked as finished. It no longer shows when you pick an event.'**
  String get eventMarkedFinished;

  /// No description provided for @eventReopened.
  ///
  /// In en, this message translates to:
  /// **'Event reopened'**
  String get eventReopened;

  /// No description provided for @newEvent.
  ///
  /// In en, this message translates to:
  /// **'New event'**
  String get newEvent;

  /// No description provided for @editEvent.
  ///
  /// In en, this message translates to:
  /// **'Edit event'**
  String get editEvent;

  /// No description provided for @eventName.
  ///
  /// In en, this message translates to:
  /// **'Event name'**
  String get eventName;

  /// No description provided for @eventNameRequired.
  ///
  /// In en, this message translates to:
  /// **'Give the event a name'**
  String get eventNameRequired;

  /// No description provided for @eventNameTaken.
  ///
  /// In en, this message translates to:
  /// **'You already have an event with this name'**
  String get eventNameTaken;

  /// No description provided for @eventDates.
  ///
  /// In en, this message translates to:
  /// **'Dates'**
  String get eventDates;

  /// No description provided for @eventDateRange.
  ///
  /// In en, this message translates to:
  /// **'{start} – {end}'**
  String eventDateRange(String start, String end);

  /// No description provided for @eventOnDays.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 day} other{{count} days}}'**
  String eventOnDays(int count);

  /// No description provided for @eventColor.
  ///
  /// In en, this message translates to:
  /// **'Colour'**
  String get eventColor;

  /// No description provided for @eventExcludeMonthly.
  ///
  /// In en, this message translates to:
  /// **'Leave out of monthly budget'**
  String get eventExcludeMonthly;

  /// No description provided for @eventExcludeMonthlyHelp.
  ///
  /// In en, this message translates to:
  /// **'Spending linked to this event will not count against your monthly budget in Insights. It still shows in the Journal and your accounts.'**
  String get eventExcludeMonthlyHelp;

  /// No description provided for @eventBudget.
  ///
  /// In en, this message translates to:
  /// **'Budget'**
  String get eventBudget;

  /// No description provided for @eventSpent.
  ///
  /// In en, this message translates to:
  /// **'Spent'**
  String get eventSpent;

  /// No description provided for @eventSpentOfBudget.
  ///
  /// In en, this message translates to:
  /// **'{spent} of {budget}'**
  String eventSpentOfBudget(String spent, String budget);

  /// No description provided for @eventBudgetItems.
  ///
  /// In en, this message translates to:
  /// **'What to budget for'**
  String get eventBudgetItems;

  /// No description provided for @eventAddItem.
  ///
  /// In en, this message translates to:
  /// **'Add budget item'**
  String get eventAddItem;

  /// No description provided for @eventEditItem.
  ///
  /// In en, this message translates to:
  /// **'Edit budget item'**
  String get eventEditItem;

  /// No description provided for @eventItemAmount.
  ///
  /// In en, this message translates to:
  /// **'Budget'**
  String get eventItemAmount;

  /// No description provided for @eventNoItems.
  ///
  /// In en, this message translates to:
  /// **'No budget items yet. Add what you plan to spend on, like venue, food or gifts.'**
  String get eventNoItems;

  /// No description provided for @eventNoTransactions.
  ///
  /// In en, this message translates to:
  /// **'Nothing spent on this event yet'**
  String get eventNoTransactions;

  /// No description provided for @eventAddExpense.
  ///
  /// In en, this message translates to:
  /// **'Add expense'**
  String get eventAddExpense;

  /// No description provided for @eventExcludedBadge.
  ///
  /// In en, this message translates to:
  /// **'Not in monthly budget'**
  String get eventExcludedBadge;

  /// No description provided for @eventDeleteItemTitle.
  ///
  /// In en, this message translates to:
  /// **'Delete this budget item?'**
  String get eventDeleteItemTitle;

  /// No description provided for @eventDeleteItemBody.
  ///
  /// In en, this message translates to:
  /// **'Spending already linked to it stays on the event, without an item.'**
  String get eventDeleteItemBody;

  /// No description provided for @eventDeleteTitle.
  ///
  /// In en, this message translates to:
  /// **'Delete event'**
  String get eventDeleteTitle;

  /// No description provided for @eventDeleteChoose.
  ///
  /// In en, this message translates to:
  /// **'What should happen to the {count, plural, =0{spending} =1{1 transaction} other{{count} transactions}} linked to this event?'**
  String eventDeleteChoose(int count);

  /// No description provided for @eventDeleteKeep.
  ///
  /// In en, this message translates to:
  /// **'Delete event only'**
  String get eventDeleteKeep;

  /// No description provided for @eventDeleteKeepHelp.
  ///
  /// In en, this message translates to:
  /// **'The transactions stay in your Journal, no longer linked to an event.'**
  String get eventDeleteKeepHelp;

  /// No description provided for @eventDeleteAll.
  ///
  /// In en, this message translates to:
  /// **'Delete event and its transactions'**
  String get eventDeleteAll;

  /// No description provided for @eventDeleteAllHelp.
  ///
  /// In en, this message translates to:
  /// **'Removes the event and every transaction linked to it. This cannot be undone.'**
  String get eventDeleteAllHelp;

  /// No description provided for @eventDeleteTxsOnly.
  ///
  /// In en, this message translates to:
  /// **'Delete its transactions only'**
  String get eventDeleteTxsOnly;

  /// No description provided for @eventDeleteTxsOnlyHelp.
  ///
  /// In en, this message translates to:
  /// **'Keeps the event and its budget items, and removes the transactions.'**
  String get eventDeleteTxsOnlyHelp;

  /// No description provided for @eventConfirmDeleteAllTitle.
  ///
  /// In en, this message translates to:
  /// **'Delete event and its transactions?'**
  String get eventConfirmDeleteAllTitle;

  /// No description provided for @eventConfirmDeleteTxsTitle.
  ///
  /// In en, this message translates to:
  /// **'Delete its transactions?'**
  String get eventConfirmDeleteTxsTitle;

  /// No description provided for @eventConfirmBody.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =0{No transactions are linked, so only the event is affected.} =1{1 transaction will be deleted for good.} other{{count} transactions will be deleted for good.}}'**
  String eventConfirmBody(int count);

  /// No description provided for @eventDeleted.
  ///
  /// In en, this message translates to:
  /// **'Event deleted'**
  String get eventDeleted;

  /// No description provided for @eventTransactionsDeleted.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 transaction deleted} other{{count} transactions deleted}}'**
  String eventTransactionsDeleted(int count);

  /// No description provided for @eventField.
  ///
  /// In en, this message translates to:
  /// **'Event'**
  String get eventField;

  /// No description provided for @eventFieldNone.
  ///
  /// In en, this message translates to:
  /// **'Not part of an event'**
  String get eventFieldNone;

  /// No description provided for @eventPickTitle.
  ///
  /// In en, this message translates to:
  /// **'Choose an event'**
  String get eventPickTitle;

  /// No description provided for @eventPickNone.
  ///
  /// In en, this message translates to:
  /// **'No event'**
  String get eventPickNone;

  /// No description provided for @eventPickEmpty.
  ///
  /// In en, this message translates to:
  /// **'No events yet. Create one from More or the Calendar.'**
  String get eventPickEmpty;

  /// No description provided for @eventsOnCalendar.
  ///
  /// In en, this message translates to:
  /// **'Events this month'**
  String get eventsOnCalendar;

  /// No description provided for @eventsOnCalendarNone.
  ///
  /// In en, this message translates to:
  /// **'No events this month'**
  String get eventsOnCalendarNone;

  /// No description provided for @eventsOnDay.
  ///
  /// In en, this message translates to:
  /// **'Events'**
  String get eventsOnDay;

  /// No description provided for @eventItemCategory.
  ///
  /// In en, this message translates to:
  /// **'Category'**
  String get eventItemCategory;

  /// No description provided for @eventItemCategoryHelp.
  ///
  /// In en, this message translates to:
  /// **'Spending in this category on the event counts here automatically.'**
  String get eventItemCategoryHelp;

  /// No description provided for @eventItemCategoryRequired.
  ///
  /// In en, this message translates to:
  /// **'Choose a category'**
  String get eventItemCategoryRequired;

  /// No description provided for @eventItemCategoryTaken.
  ///
  /// In en, this message translates to:
  /// **'This category already has a budget item'**
  String get eventItemCategoryTaken;

  /// No description provided for @eventItemCategoryPick.
  ///
  /// In en, this message translates to:
  /// **'Choose a category'**
  String get eventItemCategoryPick;

  /// No description provided for @categoryPickHint.
  ///
  /// In en, this message translates to:
  /// **'Pick a main category, or one of the subcategories under it.'**
  String get categoryPickHint;

  /// No description provided for @categorySubCount.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 subcategory} other{{count} subcategories}}'**
  String categorySubCount(int count);

  /// No description provided for @eventCountedBadge.
  ///
  /// In en, this message translates to:
  /// **'Counts in monthly budget'**
  String get eventCountedBadge;

  /// No description provided for @budgetEventsLeftOut.
  ///
  /// In en, this message translates to:
  /// **'{amount} on events is left out of this month'**
  String budgetEventsLeftOut(String amount);

  /// No description provided for @budgetTypeMonthly.
  ///
  /// In en, this message translates to:
  /// **'Monthly'**
  String get budgetTypeMonthly;

  /// No description provided for @budgetTypeEvents.
  ///
  /// In en, this message translates to:
  /// **'Events'**
  String get budgetTypeEvents;

  /// No description provided for @budgetEventsSummary.
  ///
  /// In en, this message translates to:
  /// **'Planned events this month'**
  String get budgetEventsSummary;

  /// No description provided for @budgetEventsEmpty.
  ///
  /// In en, this message translates to:
  /// **'No events this month. Plan a birthday, wedding or trip and give it its own budget.'**
  String get budgetEventsEmpty;

  /// No description provided for @budgetEventsTotal.
  ///
  /// In en, this message translates to:
  /// **'{spent} spent of {budget} planned'**
  String budgetEventsTotal(String spent, String budget);

  /// No description provided for @budgetEventsHint.
  ///
  /// In en, this message translates to:
  /// **'Each event has its own budget. It either counts in your monthly budget or is left out. Change that from the event.'**
  String get budgetEventsHint;

  /// No description provided for @eventBudgetAndSpending.
  ///
  /// In en, this message translates to:
  /// **'Budget and spending'**
  String get eventBudgetAndSpending;

  /// No description provided for @eventUncategorized.
  ///
  /// In en, this message translates to:
  /// **'Uncategorized'**
  String get eventUncategorized;

  /// No description provided for @eventNoBudgetSet.
  ///
  /// In en, this message translates to:
  /// **'No budget set'**
  String get eventNoBudgetSet;

  /// No description provided for @fxCurrencyTitle.
  ///
  /// In en, this message translates to:
  /// **'Currency of this transaction'**
  String get fxCurrencyTitle;

  /// No description provided for @fxMainSuffix.
  ///
  /// In en, this message translates to:
  /// **'{code} (main)'**
  String fxMainSuffix(String code);

  /// No description provided for @fxRateOnDate.
  ///
  /// In en, this message translates to:
  /// **'Rate for {date}'**
  String fxRateOnDate(String date);

  /// No description provided for @fxRateNearest.
  ///
  /// In en, this message translates to:
  /// **'Rate from {date}, the closest day with a published rate'**
  String fxRateNearest(String date);

  /// No description provided for @fxLookingUp.
  ///
  /// In en, this message translates to:
  /// **'Looking up the rate…'**
  String get fxLookingUp;

  /// No description provided for @fxLookupFailed.
  ///
  /// In en, this message translates to:
  /// **'Couldn\'t look up the rate. Enter it yourself.'**
  String get fxLookupFailed;

  /// No description provided for @fxRemembered.
  ///
  /// In en, this message translates to:
  /// **'Your last rate for {currency}, from {date}'**
  String fxRemembered(String currency, String date);

  /// No description provided for @fxEnteredByYou.
  ///
  /// In en, this message translates to:
  /// **'Rate entered by you'**
  String get fxEnteredByYou;

  /// No description provided for @fxRefreshRate.
  ///
  /// In en, this message translates to:
  /// **'Look up the rate for this date'**
  String get fxRefreshRate;

  /// No description provided for @fxCountsAs.
  ///
  /// In en, this message translates to:
  /// **'Counts as {amount}'**
  String fxCountsAs(String amount);

  /// No description provided for @fxRateRequired.
  ///
  /// In en, this message translates to:
  /// **'Enter the exchange rate'**
  String get fxRateRequired;

  /// No description provided for @fxTileNote.
  ///
  /// In en, this message translates to:
  /// **'{amount} at {rate}'**
  String fxTileNote(String amount, String rate);

  /// No description provided for @fxSaveHint.
  ///
  /// In en, this message translates to:
  /// **'Budgets and totals use the converted amount, fixed at this rate.'**
  String get fxSaveHint;

  /// No description provided for @goalsTitle.
  ///
  /// In en, this message translates to:
  /// **'Savings goals'**
  String get goalsTitle;

  /// No description provided for @goalsHelp.
  ///
  /// In en, this message translates to:
  /// **'Set money aside for something you want. Goals don\'t change your account balances.'**
  String get goalsHelp;

  /// No description provided for @goalsEmpty.
  ///
  /// In en, this message translates to:
  /// **'No goals yet. Tap + to start one.'**
  String get goalsEmpty;

  /// No description provided for @goalsCount.
  ///
  /// In en, this message translates to:
  /// **'{n, plural, =0{None yet} =1{1 goal} other{{n} goals}}'**
  String goalsCount(int n);

  /// No description provided for @newGoal.
  ///
  /// In en, this message translates to:
  /// **'New goal'**
  String get newGoal;

  /// No description provided for @editGoal.
  ///
  /// In en, this message translates to:
  /// **'Edit goal'**
  String get editGoal;

  /// No description provided for @goalName.
  ///
  /// In en, this message translates to:
  /// **'Goal name'**
  String get goalName;

  /// No description provided for @goalNameRequired.
  ///
  /// In en, this message translates to:
  /// **'Please name your goal'**
  String get goalNameRequired;

  /// No description provided for @goalTarget.
  ///
  /// In en, this message translates to:
  /// **'Target amount'**
  String get goalTarget;

  /// No description provided for @goalTargetRequired.
  ///
  /// In en, this message translates to:
  /// **'Enter an amount above zero'**
  String get goalTargetRequired;

  /// No description provided for @goalTargetDate.
  ///
  /// In en, this message translates to:
  /// **'Target date (optional)'**
  String get goalTargetDate;

  /// No description provided for @goalNoDate.
  ///
  /// In en, this message translates to:
  /// **'No date'**
  String get goalNoDate;

  /// No description provided for @goalRemoveDate.
  ///
  /// In en, this message translates to:
  /// **'Remove date'**
  String get goalRemoveDate;

  /// No description provided for @goalSavedOf.
  ///
  /// In en, this message translates to:
  /// **'{saved} of {target}'**
  String goalSavedOf(String saved, String target);

  /// No description provided for @goalReached.
  ///
  /// In en, this message translates to:
  /// **'Goal reached'**
  String get goalReached;

  /// No description provided for @goalRemaining.
  ///
  /// In en, this message translates to:
  /// **'{amount} to go'**
  String goalRemaining(String amount);

  /// No description provided for @goalEstimate.
  ///
  /// In en, this message translates to:
  /// **'At this pace: {date}'**
  String goalEstimate(String date);

  /// No description provided for @goalNeededPerMonth.
  ///
  /// In en, this message translates to:
  /// **'{amount} a month gets you there on time'**
  String goalNeededPerMonth(String amount);

  /// No description provided for @goalDaysLeft.
  ///
  /// In en, this message translates to:
  /// **'{n, plural, =0{Due today} =1{1 day left} other{{n} days left}}'**
  String goalDaysLeft(int n);

  /// No description provided for @goalPastDue.
  ///
  /// In en, this message translates to:
  /// **'Past its date'**
  String get goalPastDue;

  /// No description provided for @goalAddMoney.
  ///
  /// In en, this message translates to:
  /// **'Add money'**
  String get goalAddMoney;

  /// No description provided for @goalTakeOut.
  ///
  /// In en, this message translates to:
  /// **'Take out'**
  String get goalTakeOut;

  /// No description provided for @goalTakeOutTooMuch.
  ///
  /// In en, this message translates to:
  /// **'You can\'t take out more than is saved'**
  String get goalTakeOutTooMuch;

  /// No description provided for @goalLinkedAccount.
  ///
  /// In en, this message translates to:
  /// **'Linked account (optional)'**
  String get goalLinkedAccount;

  /// No description provided for @goalNoAccount.
  ///
  /// In en, this message translates to:
  /// **'None, I add money myself'**
  String get goalNoAccount;

  /// No description provided for @goalLinkHelp.
  ///
  /// In en, this message translates to:
  /// **'Progress follows this account\'s balance, so there is nothing to add by hand.'**
  String get goalLinkHelp;

  /// No description provided for @goalRemoveAccount.
  ///
  /// In en, this message translates to:
  /// **'Unlink account'**
  String get goalRemoveAccount;

  /// No description provided for @goalLinkedTo.
  ///
  /// In en, this message translates to:
  /// **'Follows the balance of {account}'**
  String goalLinkedTo(Object account);

  /// No description provided for @goalHistory.
  ///
  /// In en, this message translates to:
  /// **'History'**
  String get goalHistory;

  /// No description provided for @goalHistoryEmpty.
  ///
  /// In en, this message translates to:
  /// **'Nothing added yet'**
  String get goalHistoryEmpty;

  /// No description provided for @goalNote.
  ///
  /// In en, this message translates to:
  /// **'Note (optional)'**
  String get goalNote;

  /// No description provided for @deleteGoal.
  ///
  /// In en, this message translates to:
  /// **'Delete goal'**
  String get deleteGoal;

  /// No description provided for @deleteGoalBody.
  ///
  /// In en, this message translates to:
  /// **'“{name}” and its history will be deleted. This can\'t be undone.'**
  String deleteGoalBody(String name);

  /// No description provided for @streakDays.
  ///
  /// In en, this message translates to:
  /// **'{n, plural, =1{1-day streak} other{{n}-day streak}}'**
  String streakDays(int n);

  /// No description provided for @streakStart.
  ///
  /// In en, this message translates to:
  /// **'Start a streak'**
  String get streakStart;

  /// No description provided for @streakStartHelp.
  ///
  /// In en, this message translates to:
  /// **'Log today\'s spending, or mark a quiet day.'**
  String get streakStartHelp;

  /// No description provided for @streakKeepHelp.
  ///
  /// In en, this message translates to:
  /// **'Log something today to keep it going.'**
  String get streakKeepHelp;

  /// No description provided for @streakDoneHelp.
  ///
  /// In en, this message translates to:
  /// **'Today is logged. Best: {best}'**
  String streakDoneHelp(int best);

  /// No description provided for @streakNothingToLog.
  ///
  /// In en, this message translates to:
  /// **'Nothing to log today'**
  String get streakNothingToLog;

  /// No description provided for @streakRestMarked.
  ///
  /// In en, this message translates to:
  /// **'Marked as a day with nothing to log'**
  String get streakRestMarked;

  /// No description provided for @undo.
  ///
  /// In en, this message translates to:
  /// **'Undo'**
  String get undo;

  /// No description provided for @recapTitle.
  ///
  /// In en, this message translates to:
  /// **'Last week'**
  String get recapTitle;

  /// No description provided for @recapDates.
  ///
  /// In en, this message translates to:
  /// **'{start} – {end}'**
  String recapDates(String start, String end);

  /// No description provided for @recapSpent.
  ///
  /// In en, this message translates to:
  /// **'You spent {amount}'**
  String recapSpent(String amount);

  /// No description provided for @recapMore.
  ///
  /// In en, this message translates to:
  /// **'{percent}% more than the week before'**
  String recapMore(int percent);

  /// No description provided for @recapLess.
  ///
  /// In en, this message translates to:
  /// **'{percent}% less than the week before'**
  String recapLess(int percent);

  /// No description provided for @recapSame.
  ///
  /// In en, this message translates to:
  /// **'About the same as the week before'**
  String get recapSame;

  /// No description provided for @recapTop.
  ///
  /// In en, this message translates to:
  /// **'Most on {category}: {amount}'**
  String recapTop(String category, String amount);

  /// No description provided for @recapBudgetLeft.
  ///
  /// In en, this message translates to:
  /// **'{amount} left in this month\'s budget'**
  String recapBudgetLeft(String amount);

  /// No description provided for @recapBudgetOver.
  ///
  /// In en, this message translates to:
  /// **'{amount} over this month\'s budget'**
  String recapBudgetOver(String amount);

  /// No description provided for @recapDismiss.
  ///
  /// In en, this message translates to:
  /// **'Dismiss'**
  String get recapDismiss;

  /// No description provided for @milestonesTitle.
  ///
  /// In en, this message translates to:
  /// **'Milestones'**
  String get milestonesTitle;

  /// No description provided for @milestonesHelp.
  ///
  /// In en, this message translates to:
  /// **'Small wins that come from using the app. They are worked out from your records, so there is nothing to switch on.'**
  String get milestonesHelp;

  /// No description provided for @milestonesCount.
  ///
  /// In en, this message translates to:
  /// **'{earned} of {total} earned'**
  String milestonesCount(int earned, int total);

  /// No description provided for @milestonesNew.
  ///
  /// In en, this message translates to:
  /// **'{n} new'**
  String milestonesNew(int n);

  /// No description provided for @milestoneNewTag.
  ///
  /// In en, this message translates to:
  /// **'New'**
  String get milestoneNewTag;

  /// No description provided for @milestoneProgress.
  ///
  /// In en, this message translates to:
  /// **'{current} / {target}'**
  String milestoneProgress(int current, int target);

  /// No description provided for @milestone_firstEntry_title.
  ///
  /// In en, this message translates to:
  /// **'First entry'**
  String get milestone_firstEntry_title;

  /// No description provided for @milestone_firstEntry_body.
  ///
  /// In en, this message translates to:
  /// **'Log your first transaction.'**
  String get milestone_firstEntry_body;

  /// No description provided for @milestone_entries100_title.
  ///
  /// In en, this message translates to:
  /// **'100 entries'**
  String get milestone_entries100_title;

  /// No description provided for @milestone_entries100_body.
  ///
  /// In en, this message translates to:
  /// **'Log 100 transactions.'**
  String get milestone_entries100_body;

  /// No description provided for @milestone_entries500_title.
  ///
  /// In en, this message translates to:
  /// **'500 entries'**
  String get milestone_entries500_title;

  /// No description provided for @milestone_entries500_body.
  ///
  /// In en, this message translates to:
  /// **'Log 500 transactions.'**
  String get milestone_entries500_body;

  /// No description provided for @milestone_entries1000_title.
  ///
  /// In en, this message translates to:
  /// **'1,000 entries'**
  String get milestone_entries1000_title;

  /// No description provided for @milestone_entries1000_body.
  ///
  /// In en, this message translates to:
  /// **'Log 1,000 transactions.'**
  String get milestone_entries1000_body;

  /// No description provided for @milestone_firstIncome_title.
  ///
  /// In en, this message translates to:
  /// **'Money in'**
  String get milestone_firstIncome_title;

  /// No description provided for @milestone_firstIncome_body.
  ///
  /// In en, this message translates to:
  /// **'Log your first income.'**
  String get milestone_firstIncome_body;

  /// No description provided for @milestone_firstTransfer_title.
  ///
  /// In en, this message translates to:
  /// **'Moved money'**
  String get milestone_firstTransfer_title;

  /// No description provided for @milestone_firstTransfer_body.
  ///
  /// In en, this message translates to:
  /// **'Log your first transfer between accounts.'**
  String get milestone_firstTransfer_body;

  /// No description provided for @milestone_streak7_title.
  ///
  /// In en, this message translates to:
  /// **'A week in a row'**
  String get milestone_streak7_title;

  /// No description provided for @milestone_streak7_body.
  ///
  /// In en, this message translates to:
  /// **'Keep a 7-day streak.'**
  String get milestone_streak7_body;

  /// No description provided for @milestone_streak30_title.
  ///
  /// In en, this message translates to:
  /// **'A month in a row'**
  String get milestone_streak30_title;

  /// No description provided for @milestone_streak30_body.
  ///
  /// In en, this message translates to:
  /// **'Keep a 30-day streak.'**
  String get milestone_streak30_body;

  /// No description provided for @milestone_streak100_title.
  ///
  /// In en, this message translates to:
  /// **'100 days in a row'**
  String get milestone_streak100_title;

  /// No description provided for @milestone_streak100_body.
  ///
  /// In en, this message translates to:
  /// **'Keep a 100-day streak.'**
  String get milestone_streak100_body;

  /// No description provided for @milestone_streak365_title.
  ///
  /// In en, this message translates to:
  /// **'A year in a row'**
  String get milestone_streak365_title;

  /// No description provided for @milestone_streak365_body.
  ///
  /// In en, this message translates to:
  /// **'Keep a 365-day streak.'**
  String get milestone_streak365_body;

  /// No description provided for @milestone_fullMonth_title.
  ///
  /// In en, this message translates to:
  /// **'Every day of a month'**
  String get milestone_fullMonth_title;

  /// No description provided for @milestone_fullMonth_body.
  ///
  /// In en, this message translates to:
  /// **'Log something, or mark a quiet day, on every day of a whole month.'**
  String get milestone_fullMonth_body;

  /// No description provided for @milestone_budgetSet_title.
  ///
  /// In en, this message translates to:
  /// **'Budget set'**
  String get milestone_budgetSet_title;

  /// No description provided for @milestone_budgetSet_body.
  ///
  /// In en, this message translates to:
  /// **'Set a monthly budget.'**
  String get milestone_budgetSet_body;

  /// No description provided for @milestone_withinBudget_title.
  ///
  /// In en, this message translates to:
  /// **'Within budget'**
  String get milestone_withinBudget_title;

  /// No description provided for @milestone_withinBudget_body.
  ///
  /// In en, this message translates to:
  /// **'Finish a whole month at or under your budget.'**
  String get milestone_withinBudget_body;

  /// No description provided for @milestone_goalSet_title.
  ///
  /// In en, this message translates to:
  /// **'Aiming high'**
  String get milestone_goalSet_title;

  /// No description provided for @milestone_goalSet_body.
  ///
  /// In en, this message translates to:
  /// **'Create your first savings goal.'**
  String get milestone_goalSet_body;

  /// No description provided for @milestone_goalReached_title.
  ///
  /// In en, this message translates to:
  /// **'Goal reached'**
  String get milestone_goalReached_title;

  /// No description provided for @milestone_goalReached_body.
  ///
  /// In en, this message translates to:
  /// **'Reach one of your savings goals.'**
  String get milestone_goalReached_body;

  /// No description provided for @reminderStreakBody.
  ///
  /// In en, this message translates to:
  /// **'Log today to keep your {n}-day streak going.'**
  String reminderStreakBody(int n);

  /// No description provided for @tour_welcome_title.
  ///
  /// In en, this message translates to:
  /// **'Welcome to WAIS'**
  String get tour_welcome_title;

  /// No description provided for @tour_welcome_body.
  ///
  /// In en, this message translates to:
  /// **'A quick tour of the main screens. Stop any time.'**
  String get tour_welcome_body;

  /// No description provided for @tour_today_title.
  ///
  /// In en, this message translates to:
  /// **'Your streak'**
  String get tour_today_title;

  /// No description provided for @tour_today_body.
  ///
  /// In en, this message translates to:
  /// **'Log something every day to grow your streak.'**
  String get tour_today_body;

  /// No description provided for @tour_quietDay_title.
  ///
  /// In en, this message translates to:
  /// **'Nothing to log?'**
  String get tour_quietDay_title;

  /// No description provided for @tour_quietDay_body.
  ///
  /// In en, this message translates to:
  /// **'Tap this icon and the day still counts toward your streak.'**
  String get tour_quietDay_body;

  /// No description provided for @tour_period_title.
  ///
  /// In en, this message translates to:
  /// **'Pick a month'**
  String get tour_period_title;

  /// No description provided for @tour_period_body.
  ///
  /// In en, this message translates to:
  /// **'Arrows change the month. Tap the name to jump to today.'**
  String get tour_period_body;

  /// No description provided for @tour_tabs_title.
  ///
  /// In en, this message translates to:
  /// **'Four views'**
  String get tour_tabs_title;

  /// No description provided for @tour_tabs_body.
  ///
  /// In en, this message translates to:
  /// **'Days, Calendar, Months and Overview: pick how you want to see your entries.'**
  String get tour_tabs_body;

  /// No description provided for @tour_calendar_title.
  ///
  /// In en, this message translates to:
  /// **'Try the Calendar'**
  String get tour_calendar_title;

  /// No description provided for @tour_calendar_body.
  ///
  /// In en, this message translates to:
  /// **'Tap Calendar to see each day\'s totals.'**
  String get tour_calendar_body;

  /// No description provided for @tour_fab_title.
  ///
  /// In en, this message translates to:
  /// **'The + button'**
  String get tour_fab_title;

  /// No description provided for @tour_fab_body.
  ///
  /// In en, this message translates to:
  /// **'Add an expense, income or transfer. Tap it to look inside.'**
  String get tour_fab_body;

  /// No description provided for @tour_formulas_title.
  ///
  /// In en, this message translates to:
  /// **'Calculator built in'**
  String get tour_formulas_title;

  /// No description provided for @tour_formulas_body.
  ///
  /// In en, this message translates to:
  /// **'Type sums like 120 + 45.50 right in the amount, then press = . No need to open another app.'**
  String get tour_formulas_body;

  /// No description provided for @tour_currency_title.
  ///
  /// In en, this message translates to:
  /// **'Other currencies'**
  String get tour_currency_title;

  /// No description provided for @tour_currency_body.
  ///
  /// In en, this message translates to:
  /// **'Paid in another currency? Tap the sign to pick it. The rate is looked up for you.'**
  String get tour_currency_body;

  /// No description provided for @tour_events_title.
  ///
  /// In en, this message translates to:
  /// **'Plan an event'**
  String get tour_events_title;

  /// No description provided for @tour_events_body.
  ///
  /// In en, this message translates to:
  /// **'On Calendar, + plans a trip, birthday or wedding with its own budget. Tap it to look inside.'**
  String get tour_events_body;

  /// No description provided for @tour_eventName_title.
  ///
  /// In en, this message translates to:
  /// **'Name and dates'**
  String get tour_eventName_title;

  /// No description provided for @tour_eventName_body.
  ///
  /// In en, this message translates to:
  /// **'Name the event and pick its dates. Budget items come next.'**
  String get tour_eventName_body;

  /// No description provided for @tour_eventSeparate_title.
  ///
  /// In en, this message translates to:
  /// **'Keep it separate'**
  String get tour_eventSeparate_title;

  /// No description provided for @tour_eventSeparate_body.
  ///
  /// In en, this message translates to:
  /// **'Switch this on to keep its spending out of your monthly budget.'**
  String get tour_eventSeparate_body;

  /// No description provided for @tour_search_title.
  ///
  /// In en, this message translates to:
  /// **'Search'**
  String get tour_search_title;

  /// No description provided for @tour_search_body.
  ///
  /// In en, this message translates to:
  /// **'Find an entry by note, category or account.'**
  String get tour_search_body;

  /// No description provided for @tour_bookmarks_title.
  ///
  /// In en, this message translates to:
  /// **'Starred entries'**
  String get tour_bookmarks_title;

  /// No description provided for @tour_bookmarks_body.
  ///
  /// In en, this message translates to:
  /// **'Your starred entries live here.'**
  String get tour_bookmarks_body;

  /// No description provided for @tour_filter_title.
  ///
  /// In en, this message translates to:
  /// **'Filter'**
  String get tour_filter_title;

  /// No description provided for @tour_filter_body.
  ///
  /// In en, this message translates to:
  /// **'Show only some categories or accounts.'**
  String get tour_filter_body;

  /// No description provided for @tour_export_title.
  ///
  /// In en, this message translates to:
  /// **'Export to a spreadsheet'**
  String get tour_export_title;

  /// No description provided for @tour_export_body.
  ///
  /// In en, this message translates to:
  /// **'On Overview, send any month, year or all time to Excel or CSV. Every entry comes with its category, account and note. A month gets its own day-by-day and category sheets, a year or all time adds the comparisons, and your plans are included.'**
  String get tour_export_body;

  /// No description provided for @tour_openStats_title.
  ///
  /// In en, this message translates to:
  /// **'Open Insights'**
  String get tour_openStats_title;

  /// No description provided for @tour_openStats_body.
  ///
  /// In en, this message translates to:
  /// **'Tap Insights to see where your money goes.'**
  String get tour_openStats_body;

  /// No description provided for @tour_statsViews_title.
  ///
  /// In en, this message translates to:
  /// **'Three views'**
  String get tour_statsViews_title;

  /// No description provided for @tour_statsViews_body.
  ///
  /// In en, this message translates to:
  /// **'Chart, Budget and Notes.'**
  String get tour_statsViews_body;

  /// No description provided for @tour_statsPeriod_title.
  ///
  /// In en, this message translates to:
  /// **'Choose a period'**
  String get tour_statsPeriod_title;

  /// No description provided for @tour_statsPeriod_body.
  ///
  /// In en, this message translates to:
  /// **'View a week, month, quarter or year.'**
  String get tour_statsPeriod_body;

  /// No description provided for @tour_openAccounts_title.
  ///
  /// In en, this message translates to:
  /// **'Open Accounts'**
  String get tour_openAccounts_title;

  /// No description provided for @tour_openAccounts_body.
  ///
  /// In en, this message translates to:
  /// **'Tap Accounts to see where your money is.'**
  String get tour_openAccounts_body;

  /// No description provided for @tour_accountsAdd_title.
  ///
  /// In en, this message translates to:
  /// **'Add an account'**
  String get tour_accountsAdd_title;

  /// No description provided for @tour_accountsAdd_body.
  ///
  /// In en, this message translates to:
  /// **'Add cash, bank, e-wallet or card accounts. Loans, coops and paluwagan are set up as plans instead: use New plan on this form, or Plans under More.'**
  String get tour_accountsAdd_body;

  /// No description provided for @tour_accountsEdit_title.
  ///
  /// In en, this message translates to:
  /// **'Rearrange'**
  String get tour_accountsEdit_title;

  /// No description provided for @tour_accountsEdit_body.
  ///
  /// In en, this message translates to:
  /// **'Tap the pencil to reorder.'**
  String get tour_accountsEdit_body;

  /// No description provided for @tour_openMore_title.
  ///
  /// In en, this message translates to:
  /// **'Open More'**
  String get tour_openMore_title;

  /// No description provided for @tour_openMore_body.
  ///
  /// In en, this message translates to:
  /// **'Tap More for settings and extras.'**
  String get tour_openMore_body;

  /// No description provided for @tour_repeats_title.
  ///
  /// In en, this message translates to:
  /// **'Repeats'**
  String get tour_repeats_title;

  /// No description provided for @tour_repeats_body.
  ///
  /// In en, this message translates to:
  /// **'Rent, salary or a subscription? Set it once and it logs itself.'**
  String get tour_repeats_body;

  /// No description provided for @tour_moreEvents_title.
  ///
  /// In en, this message translates to:
  /// **'Event budgets'**
  String get tour_moreEvents_title;

  /// No description provided for @tour_moreEvents_body.
  ///
  /// In en, this message translates to:
  /// **'All your planned events and what you have spent on each.'**
  String get tour_moreEvents_body;

  /// No description provided for @tour_passcode_title.
  ///
  /// In en, this message translates to:
  /// **'Passcode'**
  String get tour_passcode_title;

  /// No description provided for @tour_passcode_body.
  ///
  /// In en, this message translates to:
  /// **'Lock the app with a passcode or Face ID.'**
  String get tour_passcode_body;

  /// No description provided for @tour_style_title.
  ///
  /// In en, this message translates to:
  /// **'Make it yours'**
  String get tour_style_title;

  /// No description provided for @tour_style_body.
  ///
  /// In en, this message translates to:
  /// **'Pick a dark or light look and an accent colour.'**
  String get tour_style_body;

  /// No description provided for @tour_goals_title.
  ///
  /// In en, this message translates to:
  /// **'Savings goals'**
  String get tour_goals_title;

  /// No description provided for @tour_goals_body.
  ///
  /// In en, this message translates to:
  /// **'Set money aside for something you want.'**
  String get tour_goals_body;

  /// No description provided for @tour_plans_title.
  ///
  /// In en, this message translates to:
  /// **'Loans, coops and circles'**
  String get tour_plans_title;

  /// No description provided for @tour_plans_body.
  ///
  /// In en, this message translates to:
  /// **'Set up a loan, a coop or a paluwagan as a plan. It gets a schedule, due-date reminders, pay-ahead with rebates and its own account, so you do not have to enter it by hand.'**
  String get tour_plans_body;

  /// No description provided for @tour_milestones_title.
  ///
  /// In en, this message translates to:
  /// **'Milestones'**
  String get tour_milestones_title;

  /// No description provided for @tour_milestones_body.
  ///
  /// In en, this message translates to:
  /// **'Small wins you earn as you use the app.'**
  String get tour_milestones_body;

  /// No description provided for @tour_backup_title.
  ///
  /// In en, this message translates to:
  /// **'Back up your data'**
  String get tour_backup_title;

  /// No description provided for @tour_backup_body.
  ///
  /// In en, this message translates to:
  /// **'Save or restore all your data. Do it before changing phones.'**
  String get tour_backup_body;

  /// No description provided for @tour_reminder_title.
  ///
  /// In en, this message translates to:
  /// **'Daily reminder'**
  String get tour_reminder_title;

  /// No description provided for @tour_reminder_body.
  ///
  /// In en, this message translates to:
  /// **'A nightly nudge to log, skipped if you already have.'**
  String get tour_reminder_body;

  /// No description provided for @tour_done_title.
  ///
  /// In en, this message translates to:
  /// **'You are all set'**
  String get tour_done_title;

  /// No description provided for @tour_done_body.
  ///
  /// In en, this message translates to:
  /// **'Replay this any time from App tour under More.'**
  String get tour_done_body;

  /// No description provided for @tourNext.
  ///
  /// In en, this message translates to:
  /// **'Next'**
  String get tourNext;

  /// No description provided for @tourBack.
  ///
  /// In en, this message translates to:
  /// **'Back'**
  String get tourBack;

  /// No description provided for @tourSkip.
  ///
  /// In en, this message translates to:
  /// **'Skip tour'**
  String get tourSkip;

  /// No description provided for @tourFinish.
  ///
  /// In en, this message translates to:
  /// **'Finish'**
  String get tourFinish;

  /// No description provided for @tourStepOf.
  ///
  /// In en, this message translates to:
  /// **'{n} of {total}'**
  String tourStepOf(int n, int total);

  /// No description provided for @tourTapHint.
  ///
  /// In en, this message translates to:
  /// **'Tap the highlighted spot to continue'**
  String get tourTapHint;

  /// No description provided for @gettingStartedTitle.
  ///
  /// In en, this message translates to:
  /// **'Getting started'**
  String get gettingStartedTitle;

  /// No description provided for @gettingStartedHelp.
  ///
  /// In en, this message translates to:
  /// **'A few steps to get the most out of WAIS. Each one ticks itself when it is done.'**
  String get gettingStartedHelp;

  /// No description provided for @setupProgress.
  ///
  /// In en, this message translates to:
  /// **'{done} of {total} done'**
  String setupProgress(int done, int total);

  /// No description provided for @setupNext.
  ///
  /// In en, this message translates to:
  /// **'Next: {step}'**
  String setupNext(String step);

  /// No description provided for @setupHide.
  ///
  /// In en, this message translates to:
  /// **'Hide'**
  String get setupHide;

  /// No description provided for @setupShowCard.
  ///
  /// In en, this message translates to:
  /// **'Show this checklist on the Journal tab'**
  String get setupShowCard;

  /// No description provided for @setupAllDone.
  ///
  /// In en, this message translates to:
  /// **'Everything is set up.'**
  String get setupAllDone;

  /// No description provided for @setup_tour.
  ///
  /// In en, this message translates to:
  /// **'Take the app tour'**
  String get setup_tour;

  /// No description provided for @setup_account.
  ///
  /// In en, this message translates to:
  /// **'Add an account'**
  String get setup_account;

  /// No description provided for @setup_transaction.
  ///
  /// In en, this message translates to:
  /// **'Log your first transaction'**
  String get setup_transaction;

  /// No description provided for @setup_budget.
  ///
  /// In en, this message translates to:
  /// **'Set a budget'**
  String get setup_budget;

  /// No description provided for @setup_backup.
  ///
  /// In en, this message translates to:
  /// **'Make a backup'**
  String get setup_backup;

  /// No description provided for @setup_reminder.
  ///
  /// In en, this message translates to:
  /// **'Turn on the daily reminder'**
  String get setup_reminder;

  /// No description provided for @setup_passcode.
  ///
  /// In en, this message translates to:
  /// **'Set a passcode'**
  String get setup_passcode;

  /// No description provided for @setup_goal.
  ///
  /// In en, this message translates to:
  /// **'Create a savings goal'**
  String get setup_goal;

  /// No description provided for @appTourTitle.
  ///
  /// In en, this message translates to:
  /// **'App tour'**
  String get appTourTitle;

  /// No description provided for @appTourSubtitle.
  ///
  /// In en, this message translates to:
  /// **'A guided walkthrough you can take any time'**
  String get appTourSubtitle;

  /// No description provided for @widgetsTitle.
  ///
  /// In en, this message translates to:
  /// **'Home screen widgets'**
  String get widgetsTitle;

  /// No description provided for @widgetsSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Streak, budget and goals at a glance'**
  String get widgetsSubtitle;

  /// No description provided for @widgetsHelp.
  ///
  /// In en, this message translates to:
  /// **'Add a WAIS widget from your home screen\'s widget picker. Widgets show what the app last knew, so open WAIS now and then to refresh them.'**
  String get widgetsHelp;

  /// No description provided for @widgetsHelpIos.
  ///
  /// In en, this message translates to:
  /// **'Touch and hold your home screen (or lock screen), tap + (or Customise), then choose WAIS. Widgets show what the app last knew, so open WAIS now and then to refresh them.'**
  String get widgetsHelpIos;

  /// No description provided for @widgetsHideAmounts.
  ///
  /// In en, this message translates to:
  /// **'Hide amounts on widgets'**
  String get widgetsHideAmounts;

  /// No description provided for @widgetsHideAmountsHelp.
  ///
  /// In en, this message translates to:
  /// **'Show dots instead of money. Always on while the app passcode is on.'**
  String get widgetsHideAmountsHelp;

  /// No description provided for @widgetsLockedNote.
  ///
  /// In en, this message translates to:
  /// **'Amounts stay hidden because the passcode is on.'**
  String get widgetsLockedNote;

  /// No description provided for @widgetsAddToHome.
  ///
  /// In en, this message translates to:
  /// **'Add to home screen'**
  String get widgetsAddToHome;

  /// No description provided for @widgetsAddCouldNot.
  ///
  /// In en, this message translates to:
  /// **'Your launcher did not let WAIS add it. Add it from the widget picker instead.'**
  String get widgetsAddCouldNot;

  /// No description provided for @widgetKindToday.
  ///
  /// In en, this message translates to:
  /// **'Today and streak'**
  String get widgetKindToday;

  /// No description provided for @widgetKindBudget.
  ///
  /// In en, this message translates to:
  /// **'Month budget'**
  String get widgetKindBudget;

  /// No description provided for @widgetKindGoal.
  ///
  /// In en, this message translates to:
  /// **'Savings goal'**
  String get widgetKindGoal;

  /// No description provided for @widgetKindQuickAdd.
  ///
  /// In en, this message translates to:
  /// **'Quick add'**
  String get widgetKindQuickAdd;

  /// No description provided for @widgetToday.
  ///
  /// In en, this message translates to:
  /// **'Today'**
  String get widgetToday;

  /// No description provided for @widgetLogged.
  ///
  /// In en, this message translates to:
  /// **'Logged today'**
  String get widgetLogged;

  /// No description provided for @widgetNothingLogged.
  ///
  /// In en, this message translates to:
  /// **'Nothing logged yet'**
  String get widgetNothingLogged;

  /// No description provided for @widgetBudget.
  ///
  /// In en, this message translates to:
  /// **'Budget'**
  String get widgetBudget;

  /// No description provided for @widgetLeftOf.
  ///
  /// In en, this message translates to:
  /// **'left of {total}'**
  String widgetLeftOf(String total);

  /// No description provided for @widgetOverBudget.
  ///
  /// In en, this message translates to:
  /// **'over budget'**
  String get widgetOverBudget;

  /// No description provided for @widgetOverBy.
  ///
  /// In en, this message translates to:
  /// **'over {total}'**
  String widgetOverBy(String total);

  /// No description provided for @widgetDaysLeft.
  ///
  /// In en, this message translates to:
  /// **'{n, plural, =1{1 day left} other{{n} days left}}'**
  String widgetDaysLeft(int n);

  /// No description provided for @widgetSetBudget.
  ///
  /// In en, this message translates to:
  /// **'Set a monthly budget'**
  String get widgetSetBudget;

  /// No description provided for @widgetNoGoal.
  ///
  /// In en, this message translates to:
  /// **'Add a savings goal'**
  String get widgetNoGoal;

  /// No description provided for @widgetGoalReached.
  ///
  /// In en, this message translates to:
  /// **'Goal reached'**
  String get widgetGoalReached;

  /// No description provided for @widgetGoalOf.
  ///
  /// In en, this message translates to:
  /// **'{saved} of {target}'**
  String widgetGoalOf(String saved, String target);

  /// No description provided for @widgetAdd.
  ///
  /// In en, this message translates to:
  /// **'Add'**
  String get widgetAdd;

  /// No description provided for @widgetOpenToUpdate.
  ///
  /// In en, this message translates to:
  /// **'Open WAIS to update'**
  String get widgetOpenToUpdate;

  /// No description provided for @widgetSpent.
  ///
  /// In en, this message translates to:
  /// **'spent'**
  String get widgetSpent;

  /// No description provided for @inactivitySetting.
  ///
  /// In en, this message translates to:
  /// **'Inactive accounts'**
  String get inactivitySetting;

  /// No description provided for @inactivityIntro.
  ///
  /// In en, this message translates to:
  /// **'Get reminded to use an account before inactivity gets it frozen or closed.'**
  String get inactivityIntro;

  /// No description provided for @inactivityEnable.
  ///
  /// In en, this message translates to:
  /// **'Inactive account alerts'**
  String get inactivityEnable;

  /// No description provided for @inactivityTime.
  ///
  /// In en, this message translates to:
  /// **'Notification time'**
  String get inactivityTime;

  /// No description provided for @inactivityAccounts.
  ///
  /// In en, this message translates to:
  /// **'Accounts to watch'**
  String get inactivityAccounts;

  /// No description provided for @inactivityNoAccounts.
  ///
  /// In en, this message translates to:
  /// **'Add an account first, then choose which ones to watch here.'**
  String get inactivityNoAccounts;

  /// No description provided for @inactivityAfterTitle.
  ///
  /// In en, this message translates to:
  /// **'Alert after'**
  String get inactivityAfterTitle;

  /// No description provided for @inactivityAfter.
  ///
  /// In en, this message translates to:
  /// **'{n, plural, =1{After 1 day} other{After {n} days}}'**
  String inactivityAfter(int n);

  /// No description provided for @inactivityDaysOption.
  ///
  /// In en, this message translates to:
  /// **'{n, plural, =1{1 day} other{{n} days}}'**
  String inactivityDaysOption(int n);

  /// No description provided for @inactivityLast.
  ///
  /// In en, this message translates to:
  /// **'Last activity {date}'**
  String inactivityLast(String date);

  /// No description provided for @inactivityNoActivity.
  ///
  /// In en, this message translates to:
  /// **'No transactions yet'**
  String get inactivityNoActivity;

  /// No description provided for @inactivityNotifTitle.
  ///
  /// In en, this message translates to:
  /// **'{name} may go inactive'**
  String inactivityNotifTitle(String name);

  /// No description provided for @inactivityNotifBody.
  ///
  /// In en, this message translates to:
  /// **'Nothing logged for {n} days or more. Make a small transaction so it isn\'t frozen or closed.'**
  String inactivityNotifBody(int n);

  /// No description provided for @xl_sheetOverview.
  ///
  /// In en, this message translates to:
  /// **'Overview'**
  String get xl_sheetOverview;

  /// No description provided for @xl_sheetBudget.
  ///
  /// In en, this message translates to:
  /// **'Budget vs Actual'**
  String get xl_sheetBudget;

  /// No description provided for @xl_sheetByMonth.
  ///
  /// In en, this message translates to:
  /// **'Spending by Month'**
  String get xl_sheetByMonth;

  /// No description provided for @xl_sheetCashFlow.
  ///
  /// In en, this message translates to:
  /// **'Cash Flow'**
  String get xl_sheetCashFlow;

  /// No description provided for @xl_sheetAccounts.
  ///
  /// In en, this message translates to:
  /// **'Accounts'**
  String get xl_sheetAccounts;

  /// No description provided for @xl_sheetEvents.
  ///
  /// In en, this message translates to:
  /// **'Events'**
  String get xl_sheetEvents;

  /// No description provided for @xl_sheetGoals.
  ///
  /// In en, this message translates to:
  /// **'Goals'**
  String get xl_sheetGoals;

  /// No description provided for @xl_sheetTransactions.
  ///
  /// In en, this message translates to:
  /// **'Transactions'**
  String get xl_sheetTransactions;

  /// No description provided for @xl_sheetAbout.
  ///
  /// In en, this message translates to:
  /// **'About'**
  String get xl_sheetAbout;

  /// No description provided for @xl_income.
  ///
  /// In en, this message translates to:
  /// **'Income'**
  String get xl_income;

  /// No description provided for @xl_expense.
  ///
  /// In en, this message translates to:
  /// **'Expense'**
  String get xl_expense;

  /// No description provided for @xl_transfer.
  ///
  /// In en, this message translates to:
  /// **'Transfer'**
  String get xl_transfer;

  /// No description provided for @xl_spent.
  ///
  /// In en, this message translates to:
  /// **'Spent'**
  String get xl_spent;

  /// No description provided for @xl_uncategorised.
  ///
  /// In en, this message translates to:
  /// **'Uncategorised'**
  String get xl_uncategorised;

  /// No description provided for @xl_total.
  ///
  /// In en, this message translates to:
  /// **'Total'**
  String get xl_total;

  /// No description provided for @xl_month.
  ///
  /// In en, this message translates to:
  /// **'Month'**
  String get xl_month;

  /// No description provided for @xl_year.
  ///
  /// In en, this message translates to:
  /// **'Year'**
  String get xl_year;

  /// No description provided for @xl_category.
  ///
  /// In en, this message translates to:
  /// **'Category'**
  String get xl_category;

  /// No description provided for @xl_subcategory.
  ///
  /// In en, this message translates to:
  /// **'Subcategory'**
  String get xl_subcategory;

  /// No description provided for @xl_account.
  ///
  /// In en, this message translates to:
  /// **'Account'**
  String get xl_account;

  /// No description provided for @xl_toAccount.
  ///
  /// In en, this message translates to:
  /// **'To account'**
  String get xl_toAccount;

  /// No description provided for @xl_group.
  ///
  /// In en, this message translates to:
  /// **'Group'**
  String get xl_group;

  /// No description provided for @xl_amount.
  ///
  /// In en, this message translates to:
  /// **'Amount'**
  String get xl_amount;

  /// No description provided for @xl_fee.
  ///
  /// In en, this message translates to:
  /// **'Fee'**
  String get xl_fee;

  /// No description provided for @xl_date.
  ///
  /// In en, this message translates to:
  /// **'Date'**
  String get xl_date;

  /// No description provided for @xl_type.
  ///
  /// In en, this message translates to:
  /// **'Type'**
  String get xl_type;

  /// No description provided for @xl_note.
  ///
  /// In en, this message translates to:
  /// **'Note'**
  String get xl_note;

  /// No description provided for @xl_description.
  ///
  /// In en, this message translates to:
  /// **'Description'**
  String get xl_description;

  /// No description provided for @xl_tags.
  ///
  /// In en, this message translates to:
  /// **'Tags'**
  String get xl_tags;

  /// No description provided for @xl_starred.
  ///
  /// In en, this message translates to:
  /// **'Starred'**
  String get xl_starred;

  /// No description provided for @xl_transferFees.
  ///
  /// In en, this message translates to:
  /// **'Transfer fees'**
  String get xl_transferFees;

  /// No description provided for @xl_net.
  ///
  /// In en, this message translates to:
  /// **'Net'**
  String get xl_net;

  /// No description provided for @xl_savingsRate.
  ///
  /// In en, this message translates to:
  /// **'Savings rate'**
  String get xl_savingsRate;

  /// No description provided for @xl_status.
  ///
  /// In en, this message translates to:
  /// **'Status'**
  String get xl_status;

  /// No description provided for @xl_ovTitle.
  ///
  /// In en, this message translates to:
  /// **'Financial overview'**
  String get xl_ovTitle;

  /// No description provided for @xl_kpiIncome.
  ///
  /// In en, this message translates to:
  /// **'Total income'**
  String get xl_kpiIncome;

  /// No description provided for @xl_kpiSpent.
  ///
  /// In en, this message translates to:
  /// **'Total spent'**
  String get xl_kpiSpent;

  /// No description provided for @xl_kpiNet.
  ///
  /// In en, this message translates to:
  /// **'Net saved'**
  String get xl_kpiNet;

  /// No description provided for @xl_kpiRate.
  ///
  /// In en, this message translates to:
  /// **'Savings rate'**
  String get xl_kpiRate;

  /// No description provided for @xl_kpiEntries.
  ///
  /// In en, this message translates to:
  /// **'Entries'**
  String get xl_kpiEntries;

  /// No description provided for @xl_kpiAvgMonth.
  ///
  /// In en, this message translates to:
  /// **'Average month'**
  String get xl_kpiAvgMonth;

  /// No description provided for @xl_kpiBiggest.
  ///
  /// In en, this message translates to:
  /// **'Biggest spending month'**
  String get xl_kpiBiggest;

  /// No description provided for @xl_kpiTopCategory.
  ///
  /// In en, this message translates to:
  /// **'Top category'**
  String get xl_kpiTopCategory;

  /// No description provided for @xl_kpiNetWorth.
  ///
  /// In en, this message translates to:
  /// **'Net worth today'**
  String get xl_kpiNetWorth;

  /// No description provided for @xl_subIncome.
  ///
  /// In en, this message translates to:
  /// **'money in'**
  String get xl_subIncome;

  /// No description provided for @xl_subSpent.
  ///
  /// In en, this message translates to:
  /// **'money out, transfer fees included'**
  String get xl_subSpent;

  /// No description provided for @xl_subNet.
  ///
  /// In en, this message translates to:
  /// **'income minus spending'**
  String get xl_subNet;

  /// No description provided for @xl_subRate.
  ///
  /// In en, this message translates to:
  /// **'of income kept'**
  String get xl_subRate;

  /// No description provided for @xl_subAvgMonth.
  ///
  /// In en, this message translates to:
  /// **'spent per month'**
  String get xl_subAvgMonth;

  /// No description provided for @xl_subNetWorth.
  ///
  /// In en, this message translates to:
  /// **'accounts counted in totals'**
  String get xl_subNetWorth;

  /// No description provided for @xl_subOfSpending.
  ///
  /// In en, this message translates to:
  /// **'of spending'**
  String get xl_subOfSpending;

  /// No description provided for @xl_chartFlow.
  ///
  /// In en, this message translates to:
  /// **'Income and spending by month'**
  String get xl_chartFlow;

  /// No description provided for @xl_chartTop.
  ///
  /// In en, this message translates to:
  /// **'Where the money went'**
  String get xl_chartTop;

  /// No description provided for @xl_topTable.
  ///
  /// In en, this message translates to:
  /// **'Top categories'**
  String get xl_topTable;

  /// No description provided for @xl_share.
  ///
  /// In en, this message translates to:
  /// **'Share'**
  String get xl_share;

  /// No description provided for @xl_jumpTo.
  ///
  /// In en, this message translates to:
  /// **'Jump to'**
  String get xl_jumpTo;

  /// No description provided for @xl_dOverview.
  ///
  /// In en, this message translates to:
  /// **'The headline numbers and charts.'**
  String get xl_dOverview;

  /// No description provided for @xl_dBudget.
  ///
  /// In en, this message translates to:
  /// **'Pick a month and compare spending with your budgets.'**
  String get xl_dBudget;

  /// No description provided for @xl_dByMonth.
  ///
  /// In en, this message translates to:
  /// **'Pick a year and see every category month by month.'**
  String get xl_dByMonth;

  /// No description provided for @xl_dCashFlow.
  ///
  /// In en, this message translates to:
  /// **'Income, spending and savings for every month.'**
  String get xl_dCashFlow;

  /// No description provided for @xl_dAccounts.
  ///
  /// In en, this message translates to:
  /// **'Money in and out of each account, and balances today.'**
  String get xl_dAccounts;

  /// No description provided for @xl_dEvents.
  ///
  /// In en, this message translates to:
  /// **'Planned events: budget, spent and what is left.'**
  String get xl_dEvents;

  /// No description provided for @xl_dGoals.
  ///
  /// In en, this message translates to:
  /// **'Savings goals and how far along each one is.'**
  String get xl_dGoals;

  /// No description provided for @xl_dTransactions.
  ///
  /// In en, this message translates to:
  /// **'Every entry, ready to filter and sort.'**
  String get xl_dTransactions;

  /// No description provided for @xl_bvaTitle.
  ///
  /// In en, this message translates to:
  /// **'Budget vs actual'**
  String get xl_bvaTitle;

  /// No description provided for @xl_bvaPick.
  ///
  /// In en, this message translates to:
  /// **'Pick a month'**
  String get xl_bvaPick;

  /// No description provided for @xl_overallBudget.
  ///
  /// In en, this message translates to:
  /// **'Overall monthly budget'**
  String get xl_overallBudget;

  /// No description provided for @xl_overallHint.
  ///
  /// In en, this message translates to:
  /// **'Leave empty to add up the category budgets.'**
  String get xl_overallHint;

  /// No description provided for @xl_budgeted.
  ///
  /// In en, this message translates to:
  /// **'Budgeted'**
  String get xl_budgeted;

  /// No description provided for @xl_left.
  ///
  /// In en, this message translates to:
  /// **'Left'**
  String get xl_left;

  /// No description provided for @xl_used.
  ///
  /// In en, this message translates to:
  /// **'Used'**
  String get xl_used;

  /// No description provided for @xl_onTrack.
  ///
  /// In en, this message translates to:
  /// **'On track'**
  String get xl_onTrack;

  /// No description provided for @xl_nearLimit.
  ///
  /// In en, this message translates to:
  /// **'Near limit'**
  String get xl_nearLimit;

  /// No description provided for @xl_overBudget.
  ///
  /// In en, this message translates to:
  /// **'Over budget'**
  String get xl_overBudget;

  /// No description provided for @xl_noBudget.
  ///
  /// In en, this message translates to:
  /// **'No budget'**
  String get xl_noBudget;

  /// No description provided for @xl_bvaHelp.
  ///
  /// In en, this message translates to:
  /// **'Amber cells are yours to change. Budgets come from the app; try other numbers here to see what happens.'**
  String get xl_bvaHelp;

  /// No description provided for @xl_bmTitle.
  ///
  /// In en, this message translates to:
  /// **'Spending by month'**
  String get xl_bmTitle;

  /// No description provided for @xl_bmPick.
  ///
  /// In en, this message translates to:
  /// **'Pick a year'**
  String get xl_bmPick;

  /// No description provided for @xl_avgActive.
  ///
  /// In en, this message translates to:
  /// **'Average per active month'**
  String get xl_avgActive;

  /// No description provided for @xl_bmHelp.
  ///
  /// In en, this message translates to:
  /// **'Darker cells mean more spending.'**
  String get xl_bmHelp;

  /// No description provided for @xl_cfTitle.
  ///
  /// In en, this message translates to:
  /// **'Cash flow'**
  String get xl_cfTitle;

  /// No description provided for @xl_runningNet.
  ///
  /// In en, this message translates to:
  /// **'Running net'**
  String get xl_runningNet;

  /// No description provided for @xl_cfHelp.
  ///
  /// In en, this message translates to:
  /// **'One row for every month from the first entry to the last, including quiet ones.'**
  String get xl_cfHelp;

  /// No description provided for @xl_acTitle.
  ///
  /// In en, this message translates to:
  /// **'Accounts'**
  String get xl_acTitle;

  /// No description provided for @xl_opening.
  ///
  /// In en, this message translates to:
  /// **'Opening balance'**
  String get xl_opening;

  /// No description provided for @xl_transfersIn.
  ///
  /// In en, this message translates to:
  /// **'Transfers in'**
  String get xl_transfersIn;

  /// No description provided for @xl_transfersOut.
  ///
  /// In en, this message translates to:
  /// **'Transfers out'**
  String get xl_transfersOut;

  /// No description provided for @xl_balanceToday.
  ///
  /// In en, this message translates to:
  /// **'Balance today'**
  String get xl_balanceToday;

  /// No description provided for @xl_hiddenTag.
  ///
  /// In en, this message translates to:
  /// **'hidden'**
  String get xl_hiddenTag;

  /// No description provided for @xl_acTotal.
  ///
  /// In en, this message translates to:
  /// **'Total (accounts counted in totals)'**
  String get xl_acTotal;

  /// No description provided for @xl_acHelp.
  ///
  /// In en, this message translates to:
  /// **'Income, spending and transfers cover the exported period. Balance today is the real balance now.'**
  String get xl_acHelp;

  /// No description provided for @xl_evTitle.
  ///
  /// In en, this message translates to:
  /// **'Events'**
  String get xl_evTitle;

  /// No description provided for @xl_eventName.
  ///
  /// In en, this message translates to:
  /// **'Event'**
  String get xl_eventName;

  /// No description provided for @xl_dates.
  ///
  /// In en, this message translates to:
  /// **'Dates'**
  String get xl_dates;

  /// No description provided for @xl_budgetCol.
  ///
  /// In en, this message translates to:
  /// **'Budget'**
  String get xl_budgetCol;

  /// No description provided for @xl_finished.
  ///
  /// In en, this message translates to:
  /// **'Finished'**
  String get xl_finished;

  /// No description provided for @xl_evHelp.
  ///
  /// In en, this message translates to:
  /// **'Budget and spending for each planned event, all time.'**
  String get xl_evHelp;

  /// No description provided for @xl_glTitle.
  ///
  /// In en, this message translates to:
  /// **'Savings goals'**
  String get xl_glTitle;

  /// No description provided for @xl_goalName.
  ///
  /// In en, this message translates to:
  /// **'Goal'**
  String get xl_goalName;

  /// No description provided for @xl_target.
  ///
  /// In en, this message translates to:
  /// **'Target'**
  String get xl_target;

  /// No description provided for @xl_saved.
  ///
  /// In en, this message translates to:
  /// **'Saved'**
  String get xl_saved;

  /// No description provided for @xl_remaining.
  ///
  /// In en, this message translates to:
  /// **'Remaining'**
  String get xl_remaining;

  /// No description provided for @xl_progress.
  ///
  /// In en, this message translates to:
  /// **'Progress'**
  String get xl_progress;

  /// No description provided for @xl_targetDate.
  ///
  /// In en, this message translates to:
  /// **'Target date'**
  String get xl_targetDate;

  /// No description provided for @xl_needPerMonth.
  ///
  /// In en, this message translates to:
  /// **'Needed per month'**
  String get xl_needPerMonth;

  /// No description provided for @xl_reached.
  ///
  /// In en, this message translates to:
  /// **'Reached'**
  String get xl_reached;

  /// No description provided for @xl_txTitle.
  ///
  /// In en, this message translates to:
  /// **'All entries'**
  String get xl_txTitle;

  /// No description provided for @xl_abTitle.
  ///
  /// In en, this message translates to:
  /// **'About this workbook'**
  String get xl_abTitle;

  /// No description provided for @xl_abMade.
  ///
  /// In en, this message translates to:
  /// **'Made with'**
  String get xl_abMade;

  /// No description provided for @xl_abSheets.
  ///
  /// In en, this message translates to:
  /// **'What is where'**
  String get xl_abSheets;

  /// No description provided for @xl_abColours.
  ///
  /// In en, this message translates to:
  /// **'Colour guide'**
  String get xl_abColours;

  /// No description provided for @xl_abAmber.
  ///
  /// In en, this message translates to:
  /// **'Amber cells are numbers you can change.'**
  String get xl_abAmber;

  /// No description provided for @xl_abLive.
  ///
  /// In en, this message translates to:
  /// **'Totals, charts and statuses are formulas, so they update when you change a budget or a number.'**
  String get xl_abLive;

  /// No description provided for @xl_abTx.
  ///
  /// In en, this message translates to:
  /// **'The other sheets read the Transactions sheet. Add rows there and keep the Month column in the form 2026-11.'**
  String get xl_abTx;

  /// No description provided for @xl_abPickers.
  ///
  /// In en, this message translates to:
  /// **'Budget vs Actual and Spending by Month have pickers: choose a month or year from the drop-down.'**
  String get xl_abPickers;

  /// No description provided for @xl_abMonthStart.
  ///
  /// In en, this message translates to:
  /// **'Months follow the month start day set in the app.'**
  String get xl_abMonthStart;

  /// No description provided for @xl_sheetInsights.
  ///
  /// In en, this message translates to:
  /// **'Insights'**
  String get xl_sheetInsights;

  /// No description provided for @xl_sheetByCategory.
  ///
  /// In en, this message translates to:
  /// **'Spending by Category'**
  String get xl_sheetByCategory;

  /// No description provided for @xl_sheetDayByDay.
  ///
  /// In en, this message translates to:
  /// **'Day by Day'**
  String get xl_sheetDayByDay;

  /// No description provided for @xl_dByCategory.
  ///
  /// In en, this message translates to:
  /// **'Where the month\'s money went, with last month beside it.'**
  String get xl_dByCategory;

  /// No description provided for @xl_dDayByDay.
  ///
  /// In en, this message translates to:
  /// **'Each day of the month: what came in, what went out and the running total.'**
  String get xl_dDayByDay;

  /// No description provided for @xl_dBudgetMonth.
  ///
  /// In en, this message translates to:
  /// **'Budgets against what you spent this month.'**
  String get xl_dBudgetMonth;

  /// No description provided for @xl_catTitle.
  ///
  /// In en, this message translates to:
  /// **'Spending by Category'**
  String get xl_catTitle;

  /// No description provided for @xl_catHelp.
  ///
  /// In en, this message translates to:
  /// **'Spending and income by category for this month. Last month comes from your full history.'**
  String get xl_catHelp;

  /// No description provided for @xl_catSpendTitle.
  ///
  /// In en, this message translates to:
  /// **'Spending by category'**
  String get xl_catSpendTitle;

  /// No description provided for @xl_catIncomeTitle.
  ///
  /// In en, this message translates to:
  /// **'Income by category'**
  String get xl_catIncomeTitle;

  /// No description provided for @xl_prevMonth.
  ///
  /// In en, this message translates to:
  /// **'Last month'**
  String get xl_prevMonth;

  /// No description provided for @xl_dayTitle.
  ///
  /// In en, this message translates to:
  /// **'Day by Day'**
  String get xl_dayTitle;

  /// No description provided for @xl_dayHelp.
  ///
  /// In en, this message translates to:
  /// **'One row for each day of the month. The chart shows how much was spent each day.'**
  String get xl_dayHelp;

  /// No description provided for @xl_kpiAvgDay.
  ///
  /// In en, this message translates to:
  /// **'Average a day'**
  String get xl_kpiAvgDay;

  /// No description provided for @xl_subAvgDay.
  ///
  /// In en, this message translates to:
  /// **'spent per day so far'**
  String get xl_subAvgDay;

  /// No description provided for @xl_kpiBiggestDay.
  ///
  /// In en, this message translates to:
  /// **'Biggest day'**
  String get xl_kpiBiggestDay;

  /// No description provided for @xl_vs.
  ///
  /// In en, this message translates to:
  /// **'vs'**
  String get xl_vs;

  /// No description provided for @xl_chartDaily.
  ///
  /// In en, this message translates to:
  /// **'Spending by day'**
  String get xl_chartDaily;

  /// No description provided for @xl_ovPlans.
  ///
  /// In en, this message translates to:
  /// **'Plans'**
  String get xl_ovPlans;

  /// No description provided for @xl_ovPlanOwe.
  ///
  /// In en, this message translates to:
  /// **'You owe'**
  String get xl_ovPlanOwe;

  /// No description provided for @xl_ovPlanOwed.
  ///
  /// In en, this message translates to:
  /// **'Owed to you'**
  String get xl_ovPlanOwed;

  /// No description provided for @xl_ovPlanCoop.
  ///
  /// In en, this message translates to:
  /// **'Held in coops'**
  String get xl_ovPlanCoop;

  /// No description provided for @xl_ovPlanDue.
  ///
  /// In en, this message translates to:
  /// **'Due within 30 days'**
  String get xl_ovPlanDue;

  /// No description provided for @xl_abMonthOnly.
  ///
  /// In en, this message translates to:
  /// **'This workbook covers one month. For trends across months and years, export a year or all time.'**
  String get xl_abMonthOnly;

  /// No description provided for @xl_sheetDaily.
  ///
  /// In en, this message translates to:
  /// **'Daily Map'**
  String get xl_sheetDaily;

  /// No description provided for @xl_dInsights.
  ///
  /// In en, this message translates to:
  /// **'Highlights, weekday habits, biggest expenses and bills that repeat.'**
  String get xl_dInsights;

  /// No description provided for @xl_dDaily.
  ///
  /// In en, this message translates to:
  /// **'A calendar heat map of a whole year, darker when you spent more.'**
  String get xl_dDaily;

  /// No description provided for @xl_day.
  ///
  /// In en, this message translates to:
  /// **'Day'**
  String get xl_day;

  /// No description provided for @xl_showing.
  ///
  /// In en, this message translates to:
  /// **'Showing'**
  String get xl_showing;

  /// No description provided for @xl_entriesWord.
  ///
  /// In en, this message translates to:
  /// **'entries'**
  String get xl_entriesWord;

  /// No description provided for @xl_avg3.
  ///
  /// In en, this message translates to:
  /// **'3-month average'**
  String get xl_avg3;

  /// No description provided for @xl_change.
  ///
  /// In en, this message translates to:
  /// **'Change'**
  String get xl_change;

  /// No description provided for @xl_inTitle.
  ///
  /// In en, this message translates to:
  /// **'Insights'**
  String get xl_inTitle;

  /// No description provided for @xl_inHighlights.
  ///
  /// In en, this message translates to:
  /// **'Highlights'**
  String get xl_inHighlights;

  /// No description provided for @xl_inInsight.
  ///
  /// In en, this message translates to:
  /// **'Insight'**
  String get xl_inInsight;

  /// No description provided for @xl_inValue.
  ///
  /// In en, this message translates to:
  /// **'Value'**
  String get xl_inValue;

  /// No description provided for @xl_inDetail.
  ///
  /// In en, this message translates to:
  /// **'Detail'**
  String get xl_inDetail;

  /// No description provided for @xl_inAvgDaily.
  ///
  /// In en, this message translates to:
  /// **'Average daily spending'**
  String get xl_inAvgDaily;

  /// No description provided for @xl_inOver.
  ///
  /// In en, this message translates to:
  /// **'over'**
  String get xl_inOver;

  /// No description provided for @xl_inDays.
  ///
  /// In en, this message translates to:
  /// **'days'**
  String get xl_inDays;

  /// No description provided for @xl_inBiggest.
  ///
  /// In en, this message translates to:
  /// **'Biggest single expense'**
  String get xl_inBiggest;

  /// No description provided for @xl_inBusiest.
  ///
  /// In en, this message translates to:
  /// **'Busiest weekday'**
  String get xl_inBusiest;

  /// No description provided for @xl_inQuietest.
  ///
  /// In en, this message translates to:
  /// **'Quietest weekday'**
  String get xl_inQuietest;

  /// No description provided for @xl_inNoSpend.
  ///
  /// In en, this message translates to:
  /// **'Days with no spending'**
  String get xl_inNoSpend;

  /// No description provided for @xl_inBestMonth.
  ///
  /// In en, this message translates to:
  /// **'Best month for saving'**
  String get xl_inBestMonth;

  /// No description provided for @xl_inWorstMonth.
  ///
  /// In en, this message translates to:
  /// **'Toughest month'**
  String get xl_inWorstMonth;

  /// No description provided for @xl_inRecent.
  ///
  /// In en, this message translates to:
  /// **'Latest month vs recent average'**
  String get xl_inRecent;

  /// No description provided for @xl_inVs.
  ///
  /// In en, this message translates to:
  /// **'vs'**
  String get xl_inVs;

  /// No description provided for @xl_inPrev3.
  ///
  /// In en, this message translates to:
  /// **'the 3 months before'**
  String get xl_inPrev3;

  /// No description provided for @xl_inRise.
  ///
  /// In en, this message translates to:
  /// **'Biggest rise by category'**
  String get xl_inRise;

  /// No description provided for @xl_inRepeating.
  ///
  /// In en, this message translates to:
  /// **'Repeating bills and subscriptions'**
  String get xl_inRepeating;

  /// No description provided for @xl_inPerMonth.
  ///
  /// In en, this message translates to:
  /// **'a month'**
  String get xl_inPerMonth;

  /// No description provided for @xl_inWeekday.
  ///
  /// In en, this message translates to:
  /// **'Spending by weekday'**
  String get xl_inWeekday;

  /// No description provided for @xl_entriesCol.
  ///
  /// In en, this message translates to:
  /// **'Entries'**
  String get xl_entriesCol;

  /// No description provided for @xl_avgEntry.
  ///
  /// In en, this message translates to:
  /// **'Per entry'**
  String get xl_avgEntry;

  /// No description provided for @xl_inLargest.
  ///
  /// In en, this message translates to:
  /// **'Largest expenses'**
  String get xl_inLargest;

  /// No description provided for @xl_inRepeatTitle.
  ///
  /// In en, this message translates to:
  /// **'Likely repeating bills and subscriptions'**
  String get xl_inRepeatTitle;

  /// No description provided for @xl_inRepeatHelp.
  ///
  /// In en, this message translates to:
  /// **'The same note with a similar amount, in at least three different months.'**
  String get xl_inRepeatHelp;

  /// No description provided for @xl_inMonths.
  ///
  /// In en, this message translates to:
  /// **'Months'**
  String get xl_inMonths;

  /// No description provided for @xl_inTypical.
  ///
  /// In en, this message translates to:
  /// **'Typical amount'**
  String get xl_inTypical;

  /// No description provided for @xl_inLast.
  ///
  /// In en, this message translates to:
  /// **'Last seen'**
  String get xl_inLast;

  /// No description provided for @xl_noRepeating.
  ///
  /// In en, this message translates to:
  /// **'Nothing repeating found yet.'**
  String get xl_noRepeating;

  /// No description provided for @xl_inTopNotes.
  ///
  /// In en, this message translates to:
  /// **'Where it keeps going'**
  String get xl_inTopNotes;

  /// No description provided for @xl_inTopNotesHelp.
  ///
  /// In en, this message translates to:
  /// **'The notes you use most, by total spent.'**
  String get xl_inTopNotesHelp;

  /// No description provided for @xl_inTimes.
  ///
  /// In en, this message translates to:
  /// **'Times'**
  String get xl_inTimes;

  /// No description provided for @xl_inAverage.
  ///
  /// In en, this message translates to:
  /// **'Average'**
  String get xl_inAverage;

  /// No description provided for @xl_dmTitle.
  ///
  /// In en, this message translates to:
  /// **'Daily map'**
  String get xl_dmTitle;

  /// No description provided for @xl_dmHelp.
  ///
  /// In en, this message translates to:
  /// **'Each square is a day. Darker means more spent.'**
  String get xl_dmHelp;

  /// No description provided for @xl_dmSpentYear.
  ///
  /// In en, this message translates to:
  /// **'Spent this year'**
  String get xl_dmSpentYear;

  /// No description provided for @xl_dmAvgDay.
  ///
  /// In en, this message translates to:
  /// **'Average per day'**
  String get xl_dmAvgDay;

  /// No description provided for @xl_dmBusiest.
  ///
  /// In en, this message translates to:
  /// **'Busiest day'**
  String get xl_dmBusiest;

  /// No description provided for @xl_bmAgainst.
  ///
  /// In en, this message translates to:
  /// **'Against budget'**
  String get xl_bmAgainst;

  /// No description provided for @xl_bmAgainstHelp.
  ///
  /// In en, this message translates to:
  /// **'How much of each category\'s monthly budget was used. Over 100% is red, over 80% amber.'**
  String get xl_bmAgainstHelp;

  /// No description provided for @xl_inFoundPerMonth.
  ///
  /// In en, this message translates to:
  /// **'found, added up per month'**
  String get xl_inFoundPerMonth;

  /// No description provided for @plansTitle.
  ///
  /// In en, this message translates to:
  /// **'Plans'**
  String get plansTitle;

  /// No description provided for @plansHelp.
  ///
  /// In en, this message translates to:
  /// **'Loans you pay or gave, and savings circles. Each plan keeps its own account and posts real transactions as you go, so your balances stay right.'**
  String get plansHelp;

  /// No description provided for @plansEmpty.
  ///
  /// In en, this message translates to:
  /// **'No plans yet. Tap + to set one up.'**
  String get plansEmpty;

  /// No description provided for @plansCount.
  ///
  /// In en, this message translates to:
  /// **'{n, plural, =0{None yet} =1{1 plan} other{{n} plans}}'**
  String plansCount(int n);

  /// No description provided for @newPlan.
  ///
  /// In en, this message translates to:
  /// **'New plan'**
  String get newPlan;

  /// No description provided for @planKindBorrowed.
  ///
  /// In en, this message translates to:
  /// **'A loan I\'m paying back'**
  String get planKindBorrowed;

  /// No description provided for @planKindBorrowedHint.
  ///
  /// In en, this message translates to:
  /// **'I borrowed money and repay it in instalments: a bank, lending app, family, or a loan from my coop.'**
  String get planKindBorrowedHint;

  /// No description provided for @planKindLent.
  ///
  /// In en, this message translates to:
  /// **'A loan I gave'**
  String get planKindLent;

  /// No description provided for @planKindLentHint.
  ///
  /// In en, this message translates to:
  /// **'Someone borrowed money from me and pays me back.'**
  String get planKindLentHint;

  /// No description provided for @loanNewBorrowed.
  ///
  /// In en, this message translates to:
  /// **'New loan'**
  String get loanNewBorrowed;

  /// No description provided for @loanNewLent.
  ///
  /// In en, this message translates to:
  /// **'Loan you gave'**
  String get loanNewLent;

  /// No description provided for @planName.
  ///
  /// In en, this message translates to:
  /// **'Plan name'**
  String get planName;

  /// No description provided for @planNameRequired.
  ///
  /// In en, this message translates to:
  /// **'Please name this plan'**
  String get planNameRequired;

  /// No description provided for @planLenderOptional.
  ///
  /// In en, this message translates to:
  /// **'Lender (optional)'**
  String get planLenderOptional;

  /// No description provided for @planBorrowerOptional.
  ///
  /// In en, this message translates to:
  /// **'Borrower (optional)'**
  String get planBorrowerOptional;

  /// No description provided for @planNote.
  ///
  /// In en, this message translates to:
  /// **'Note (optional)'**
  String get planNote;

  /// No description provided for @loanPrincipal.
  ///
  /// In en, this message translates to:
  /// **'Loan amount'**
  String get loanPrincipal;

  /// No description provided for @loanAmountRequired.
  ///
  /// In en, this message translates to:
  /// **'Enter an amount above zero'**
  String get loanAmountRequired;

  /// No description provided for @loanInterest.
  ///
  /// In en, this message translates to:
  /// **'Interest'**
  String get loanInterest;

  /// No description provided for @interestNone.
  ///
  /// In en, this message translates to:
  /// **'None'**
  String get interestNone;

  /// No description provided for @interestFlat.
  ///
  /// In en, this message translates to:
  /// **'Flat'**
  String get interestFlat;

  /// No description provided for @interestReducing.
  ///
  /// In en, this message translates to:
  /// **'Reducing'**
  String get interestReducing;

  /// No description provided for @interestFlatHelp.
  ///
  /// In en, this message translates to:
  /// **'Flat: the rate is charged on the original amount for every year of the loan.'**
  String get interestFlatHelp;

  /// No description provided for @interestReducingHelp.
  ///
  /// In en, this message translates to:
  /// **'Reducing: the rate is charged on what is still owed.'**
  String get interestReducingHelp;

  /// No description provided for @loanRate.
  ///
  /// In en, this message translates to:
  /// **'Interest rate (% a year)'**
  String get loanRate;

  /// No description provided for @loanRateRequired.
  ///
  /// In en, this message translates to:
  /// **'Enter a rate above zero'**
  String get loanRateRequired;

  /// No description provided for @loanTerms.
  ///
  /// In en, this message translates to:
  /// **'Number of payments'**
  String get loanTerms;

  /// No description provided for @loanTermsRequired.
  ///
  /// In en, this message translates to:
  /// **'Enter 1 to 600'**
  String get loanTermsRequired;

  /// No description provided for @loanFrequency.
  ///
  /// In en, this message translates to:
  /// **'A payment every'**
  String get loanFrequency;

  /// No description provided for @freqWeekly.
  ///
  /// In en, this message translates to:
  /// **'Week'**
  String get freqWeekly;

  /// No description provided for @freqBiweekly.
  ///
  /// In en, this message translates to:
  /// **'2 weeks'**
  String get freqBiweekly;

  /// No description provided for @freqMonthly.
  ///
  /// In en, this message translates to:
  /// **'Month'**
  String get freqMonthly;

  /// No description provided for @loanFirstDue.
  ///
  /// In en, this message translates to:
  /// **'First payment date'**
  String get loanFirstDue;

  /// No description provided for @loanUpfrontFee.
  ///
  /// In en, this message translates to:
  /// **'Fees taken from the loan (optional)'**
  String get loanUpfrontFee;

  /// No description provided for @loanFeeTooBig.
  ///
  /// In en, this message translates to:
  /// **'Fees must be less than the loan'**
  String get loanFeeTooBig;

  /// No description provided for @loanAlreadyRunning.
  ///
  /// In en, this message translates to:
  /// **'This loan is already running'**
  String get loanAlreadyRunning;

  /// No description provided for @loanAlreadyRunningHelp.
  ///
  /// In en, this message translates to:
  /// **'Nothing is posted. Say how many payments you have already made and we carry on from there.'**
  String get loanAlreadyRunningHelp;

  /// No description provided for @loanPaidSoFar.
  ///
  /// In en, this message translates to:
  /// **'Payments already made'**
  String get loanPaidSoFar;

  /// No description provided for @loanPaidSoFarInvalid.
  ///
  /// In en, this message translates to:
  /// **'Must be less than the number of payments'**
  String get loanPaidSoFarInvalid;

  /// No description provided for @loanReceivedInto.
  ///
  /// In en, this message translates to:
  /// **'Money was received into'**
  String get loanReceivedInto;

  /// No description provided for @loanPaidOutOf.
  ///
  /// In en, this message translates to:
  /// **'Money was paid out of'**
  String get loanPaidOutOf;

  /// No description provided for @loanChooseAccount.
  ///
  /// In en, this message translates to:
  /// **'Choose an account'**
  String get loanChooseAccount;

  /// No description provided for @loanAccountRequired.
  ///
  /// In en, this message translates to:
  /// **'Choose an account'**
  String get loanAccountRequired;

  /// No description provided for @loanReleaseDate.
  ///
  /// In en, this message translates to:
  /// **'Date'**
  String get loanReleaseDate;

  /// No description provided for @loanPreview.
  ///
  /// In en, this message translates to:
  /// **'{payment} a payment · {interest} interest in total'**
  String loanPreview(String payment, String interest);

  /// No description provided for @loanPreviewNoInterest.
  ///
  /// In en, this message translates to:
  /// **'{payment} a payment · no interest'**
  String loanPreviewNoInterest(String payment);

  /// No description provided for @loanAccountNote.
  ///
  /// In en, this message translates to:
  /// **'A new account with this name keeps the balance.'**
  String get loanAccountNote;

  /// No description provided for @planOwed.
  ///
  /// In en, this message translates to:
  /// **'Still owed'**
  String get planOwed;

  /// No description provided for @planOwedToYou.
  ///
  /// In en, this message translates to:
  /// **'Still owed to you'**
  String get planOwedToYou;

  /// No description provided for @planPaidOf.
  ///
  /// In en, this message translates to:
  /// **'{paid} of {total} payments'**
  String planPaidOf(int paid, int total);

  /// No description provided for @planNextDue.
  ///
  /// In en, this message translates to:
  /// **'Next: {date} · {amount}'**
  String planNextDue(String date, String amount);

  /// No description provided for @planAllPaid.
  ///
  /// In en, this message translates to:
  /// **'Fully paid'**
  String get planAllPaid;

  /// No description provided for @planTotalInterest.
  ///
  /// In en, this message translates to:
  /// **'Total interest {amount}'**
  String planTotalInterest(String amount);

  /// No description provided for @planSchedule.
  ///
  /// In en, this message translates to:
  /// **'Schedule'**
  String get planSchedule;

  /// No description provided for @planPay.
  ///
  /// In en, this message translates to:
  /// **'Pay'**
  String get planPay;

  /// No description provided for @planReceive.
  ///
  /// In en, this message translates to:
  /// **'Receive'**
  String get planReceive;

  /// No description provided for @planPaidOn.
  ///
  /// In en, this message translates to:
  /// **'Paid {date}'**
  String planPaidOn(String date);

  /// No description provided for @planOverdue.
  ///
  /// In en, this message translates to:
  /// **'Overdue'**
  String get planOverdue;

  /// No description provided for @planPayTitle.
  ///
  /// In en, this message translates to:
  /// **'Payment {n}'**
  String planPayTitle(int n);

  /// No description provided for @planPayFrom.
  ///
  /// In en, this message translates to:
  /// **'Pay from'**
  String get planPayFrom;

  /// No description provided for @planReceiveInto.
  ///
  /// In en, this message translates to:
  /// **'Receive into'**
  String get planReceiveInto;

  /// No description provided for @planSplit.
  ///
  /// In en, this message translates to:
  /// **'{principal} principal + {interest} interest'**
  String planSplit(String principal, String interest);

  /// No description provided for @planUndo.
  ///
  /// In en, this message translates to:
  /// **'Undo payment'**
  String get planUndo;

  /// No description provided for @planUndoBody.
  ///
  /// In en, this message translates to:
  /// **'The transactions it posted will be deleted and the payment will be due again.'**
  String get planUndoBody;

  /// No description provided for @plansGroup.
  ///
  /// In en, this message translates to:
  /// **'Plans'**
  String get plansGroup;

  /// No description provided for @accountPlanSetup.
  ///
  /// In en, this message translates to:
  /// **'Plan in need to setup'**
  String get accountPlanSetup;

  /// No description provided for @accountPlanSetupHelp.
  ///
  /// In en, this message translates to:
  /// **'This account was set up the old way, as a loan or insurance account. It still works. Set the loan up under More > Plans so it gets a schedule and reminders.'**
  String get accountPlanSetupHelp;

  /// No description provided for @accountPlanManaged.
  ///
  /// In en, this message translates to:
  /// **'This account belongs to a plan. Open the plan to change or delete it.'**
  String get accountPlanManaged;

  /// No description provided for @planViewTransactions.
  ///
  /// In en, this message translates to:
  /// **'View transactions'**
  String get planViewTransactions;

  /// No description provided for @xl_acPlanStatus.
  ///
  /// In en, this message translates to:
  /// **'Plan'**
  String get xl_acPlanStatus;

  /// No description provided for @xl_acPlanNeedsSetup.
  ///
  /// In en, this message translates to:
  /// **'Plan in need to setup'**
  String get xl_acPlanNeedsSetup;

  /// No description provided for @accountPlanSetupAction.
  ///
  /// In en, this message translates to:
  /// **'Set up as plan'**
  String get accountPlanSetupAction;

  /// No description provided for @loanAdoptTitle.
  ///
  /// In en, this message translates to:
  /// **'Set up as plan'**
  String get loanAdoptTitle;

  /// No description provided for @loanAdoptNote.
  ///
  /// In en, this message translates to:
  /// **'Linking {account}. Its balance and transactions stay as they are and nothing new is posted. Enter the loan\'s original terms and how many payments are already made.'**
  String loanAdoptNote(String account);

  /// No description provided for @loanAdoptBalance.
  ///
  /// In en, this message translates to:
  /// **'On the account now: {amount}'**
  String loanAdoptBalance(String amount);

  /// No description provided for @loanAdoptMismatch.
  ///
  /// In en, this message translates to:
  /// **'These terms leave {schedule} still to pay, but the account shows {account}. Check the amount, the number of payments and how many are made, or carry on if the difference is expected.'**
  String loanAdoptMismatch(String schedule, String account);

  /// No description provided for @accountPlanHint.
  ///
  /// In en, this message translates to:
  /// **'A loan, coop or paluwagan? Set it up as a plan: it gets a schedule, reminders and its own account.'**
  String get accountPlanHint;

  /// No description provided for @planAhead.
  ///
  /// In en, this message translates to:
  /// **'Pay ahead or settle'**
  String get planAhead;

  /// No description provided for @planAheadTitle.
  ///
  /// In en, this message translates to:
  /// **'Pay ahead'**
  String get planAheadTitle;

  /// No description provided for @planAheadHow.
  ///
  /// In en, this message translates to:
  /// **'How many instalments?'**
  String get planAheadHow;

  /// No description provided for @planAheadCount.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 instalment} other{{count} instalments}}'**
  String planAheadCount(int count);

  /// No description provided for @planAheadAll.
  ///
  /// In en, this message translates to:
  /// **'Pay it all off'**
  String get planAheadAll;

  /// No description provided for @planAheadScheduled.
  ///
  /// In en, this message translates to:
  /// **'As scheduled'**
  String get planAheadScheduled;

  /// No description provided for @planAheadRebate.
  ///
  /// In en, this message translates to:
  /// **'Rebate (interest waived)'**
  String get planAheadRebate;

  /// No description provided for @planAheadRebateHelp.
  ///
  /// In en, this message translates to:
  /// **'Some lenders take interest off when you pay early. Enter what yours agreed to, or leave it empty if there is none. It is their figure, so check it with them.'**
  String get planAheadRebateHelp;

  /// No description provided for @planAheadSuggest.
  ///
  /// In en, this message translates to:
  /// **'Unearned interest: {amount}'**
  String planAheadSuggest(String amount);

  /// No description provided for @planAheadRebateTooMuch.
  ///
  /// In en, this message translates to:
  /// **'That is more than the interest on these instalments'**
  String get planAheadRebateTooMuch;

  /// No description provided for @planAheadPay.
  ///
  /// In en, this message translates to:
  /// **'You pay'**
  String get planAheadPay;

  /// No description provided for @planAheadReceive.
  ///
  /// In en, this message translates to:
  /// **'You receive'**
  String get planAheadReceive;

  /// No description provided for @planAheadSettles.
  ///
  /// In en, this message translates to:
  /// **'This settles the loan.'**
  String get planAheadSettles;

  /// No description provided for @planPaidOnRebate.
  ///
  /// In en, this message translates to:
  /// **'Paid {date} · rebate {amount}'**
  String planPaidOnRebate(String date, String amount);

  /// No description provided for @planExtra.
  ///
  /// In en, this message translates to:
  /// **'Pay extra'**
  String get planExtra;

  /// No description provided for @planExtraHelp.
  ///
  /// In en, this message translates to:
  /// **'An extra payment shortens the loan from the end of the schedule.'**
  String get planExtraHelp;

  /// No description provided for @planExtraTooMuch.
  ///
  /// In en, this message translates to:
  /// **'That is more than the principal still owed'**
  String get planExtraTooMuch;

  /// No description provided for @planExtraEntry.
  ///
  /// In en, this message translates to:
  /// **'Extra payment'**
  String get planExtraEntry;

  /// No description provided for @planDelete.
  ///
  /// In en, this message translates to:
  /// **'Delete plan'**
  String get planDelete;

  /// No description provided for @planDeleteBody.
  ///
  /// In en, this message translates to:
  /// **'“{name}” and its schedule will be deleted. Its account and all transactions stay.'**
  String planDeleteBody(String name);

  /// No description provided for @planEdit.
  ///
  /// In en, this message translates to:
  /// **'Edit plan'**
  String get planEdit;

  /// No description provided for @planAccountIs.
  ///
  /// In en, this message translates to:
  /// **'Account: {name}'**
  String planAccountIs(String name);

  /// No description provided for @planKindCircle.
  ///
  /// In en, this message translates to:
  /// **'A savings circle (paluwagan)'**
  String get planKindCircle;

  /// No description provided for @planKindCircleHint.
  ///
  /// In en, this message translates to:
  /// **'A group where everyone pays in each round and one member takes the whole pot in turn.'**
  String get planKindCircleHint;

  /// No description provided for @circleNew.
  ///
  /// In en, this message translates to:
  /// **'New savings circle'**
  String get circleNew;

  /// No description provided for @circleOrganiserOptional.
  ///
  /// In en, this message translates to:
  /// **'Organiser (optional)'**
  String get circleOrganiserOptional;

  /// No description provided for @circleRunIt.
  ///
  /// In en, this message translates to:
  /// **'I run this circle'**
  String get circleRunIt;

  /// No description provided for @circleRunItHelp.
  ///
  /// In en, this message translates to:
  /// **'Keep track of what each member has paid you, and cover a short member when needed.'**
  String get circleRunItHelp;

  /// No description provided for @circleMembers.
  ///
  /// In en, this message translates to:
  /// **'Number of members'**
  String get circleMembers;

  /// No description provided for @circleMembersInvalid.
  ///
  /// In en, this message translates to:
  /// **'Enter 2 to 60'**
  String get circleMembersInvalid;

  /// No description provided for @circleContribution.
  ///
  /// In en, this message translates to:
  /// **'Each member pays per round'**
  String get circleContribution;

  /// No description provided for @circleMyTurn.
  ///
  /// In en, this message translates to:
  /// **'Your turn (round number)'**
  String get circleMyTurn;

  /// No description provided for @circleMyTurnInvalid.
  ///
  /// In en, this message translates to:
  /// **'Must be between 1 and the number of members'**
  String get circleMyTurnInvalid;

  /// No description provided for @circleFirstRound.
  ///
  /// In en, this message translates to:
  /// **'First round date'**
  String get circleFirstRound;

  /// No description provided for @circleReceiverPays.
  ///
  /// In en, this message translates to:
  /// **'The member receiving also pays that round'**
  String get circleReceiverPays;

  /// No description provided for @circlePreview.
  ///
  /// In en, this message translates to:
  /// **'The pot is {pot}. You pay {pay} in all.'**
  String circlePreview(String pot, String pay);

  /// No description provided for @circleMemberNames.
  ///
  /// In en, this message translates to:
  /// **'Other members (optional)'**
  String get circleMemberNames;

  /// No description provided for @circleMemberRound.
  ///
  /// In en, this message translates to:
  /// **'Round {n}: member name'**
  String circleMemberRound(int n);

  /// No description provided for @circleAlreadyRunning.
  ///
  /// In en, this message translates to:
  /// **'This circle has already started'**
  String get circleAlreadyRunning;

  /// No description provided for @circleAlreadyRunningHelp.
  ///
  /// In en, this message translates to:
  /// **'Nothing is posted. Say how many rounds are done and we carry on from there.'**
  String get circleAlreadyRunningHelp;

  /// No description provided for @circleRoundsDone.
  ///
  /// In en, this message translates to:
  /// **'Rounds already done'**
  String get circleRoundsDone;

  /// No description provided for @circleRoundsDoneInvalid.
  ///
  /// In en, this message translates to:
  /// **'Must be less than the number of members'**
  String get circleRoundsDoneInvalid;

  /// No description provided for @circleStillToPay.
  ///
  /// In en, this message translates to:
  /// **'Still to pay in'**
  String get circleStillToPay;

  /// No description provided for @circleRoundsPaid.
  ///
  /// In en, this message translates to:
  /// **'{paid} of {total} contributions paid'**
  String circleRoundsPaid(int paid, int total);

  /// No description provided for @circlePotOn.
  ///
  /// In en, this message translates to:
  /// **'Your pot: {amount} on {date}'**
  String circlePotOn(String amount, String date);

  /// No description provided for @circlePotReceived.
  ///
  /// In en, this message translates to:
  /// **'You received the pot of {amount}'**
  String circlePotReceived(String amount);

  /// No description provided for @circlePutIn.
  ///
  /// In en, this message translates to:
  /// **'You\'ve put in {amount} so far'**
  String circlePutIn(String amount);

  /// No description provided for @circleAhead.
  ///
  /// In en, this message translates to:
  /// **'You are {amount} ahead: you\'ve had the pot and still owe the later rounds'**
  String circleAhead(String amount);

  /// No description provided for @circleMembersOwe.
  ///
  /// In en, this message translates to:
  /// **'Members owe you {amount}'**
  String circleMembersOwe(String amount);

  /// No description provided for @circleRound.
  ///
  /// In en, this message translates to:
  /// **'Round {n}'**
  String circleRound(int n);

  /// No description provided for @circleYourTurn.
  ///
  /// In en, this message translates to:
  /// **'Your turn'**
  String get circleYourTurn;

  /// No description provided for @circleReceiverIs.
  ///
  /// In en, this message translates to:
  /// **'Receiver: {name}'**
  String circleReceiverIs(String name);

  /// No description provided for @circleYou.
  ///
  /// In en, this message translates to:
  /// **'You'**
  String get circleYou;

  /// No description provided for @circleYourContribution.
  ///
  /// In en, this message translates to:
  /// **'Your contribution'**
  String get circleYourContribution;

  /// No description provided for @circleReceivePot.
  ///
  /// In en, this message translates to:
  /// **'Your pot'**
  String get circleReceivePot;

  /// No description provided for @circleMemberPaidCash.
  ///
  /// In en, this message translates to:
  /// **'Paid'**
  String get circleMemberPaidCash;

  /// No description provided for @circleMemberCovered.
  ///
  /// In en, this message translates to:
  /// **'Covered by you'**
  String get circleMemberCovered;

  /// No description provided for @circleMemberWaiting.
  ///
  /// In en, this message translates to:
  /// **'Waiting'**
  String get circleMemberWaiting;

  /// No description provided for @circleMarkPaid.
  ///
  /// In en, this message translates to:
  /// **'Paid me'**
  String get circleMarkPaid;

  /// No description provided for @circleCover.
  ///
  /// In en, this message translates to:
  /// **'I covered it'**
  String get circleCover;

  /// No description provided for @circlePaidBack.
  ///
  /// In en, this message translates to:
  /// **'Paid me back'**
  String get circlePaidBack;

  /// No description provided for @circleUndoCover.
  ///
  /// In en, this message translates to:
  /// **'Undo'**
  String get circleUndoCover;

  /// No description provided for @circleCoverFrom.
  ///
  /// In en, this message translates to:
  /// **'Cover from'**
  String get circleCoverFrom;

  /// No description provided for @circleRepayInto.
  ///
  /// In en, this message translates to:
  /// **'Paid back into'**
  String get circleRepayInto;

  /// No description provided for @circleMemberUndo.
  ///
  /// In en, this message translates to:
  /// **'Undo'**
  String get circleMemberUndo;

  /// No description provided for @planOrganiserOptional.
  ///
  /// In en, this message translates to:
  /// **'Organiser (optional)'**
  String get planOrganiserOptional;

  /// No description provided for @planKindCoop.
  ///
  /// In en, this message translates to:
  /// **'My coop membership'**
  String get planKindCoop;

  /// No description provided for @planKindCoopHint.
  ///
  /// In en, this message translates to:
  /// **'I keep share capital or savings in a cooperative: deposits, withdrawals and dividends. (A loan from the coop goes under “A loan I\'m paying back”.)'**
  String get planKindCoopHint;

  /// No description provided for @coopNew.
  ///
  /// In en, this message translates to:
  /// **'New coop membership'**
  String get coopNew;

  /// No description provided for @coopName.
  ///
  /// In en, this message translates to:
  /// **'Coop name (optional)'**
  String get coopName;

  /// No description provided for @coopRegular.
  ///
  /// In en, this message translates to:
  /// **'Regular contribution (optional)'**
  String get coopRegular;

  /// No description provided for @coopRegularHelp.
  ///
  /// In en, this message translates to:
  /// **'Leave empty if you only deposit now and then.'**
  String get coopRegularHelp;

  /// No description provided for @coopGoesTo.
  ///
  /// In en, this message translates to:
  /// **'Goes to'**
  String get coopGoesTo;

  /// No description provided for @bucketShare.
  ///
  /// In en, this message translates to:
  /// **'Share capital'**
  String get bucketShare;

  /// No description provided for @bucketSavings.
  ///
  /// In en, this message translates to:
  /// **'Savings'**
  String get bucketSavings;

  /// No description provided for @bucketPaidOut.
  ///
  /// In en, this message translates to:
  /// **'Paid to my account'**
  String get bucketPaidOut;

  /// No description provided for @coopFirstDue.
  ///
  /// In en, this message translates to:
  /// **'First contribution date'**
  String get coopFirstDue;

  /// No description provided for @coopOpeningShare.
  ///
  /// In en, this message translates to:
  /// **'Share capital you already hold'**
  String get coopOpeningShare;

  /// No description provided for @coopOpeningSavings.
  ///
  /// In en, this message translates to:
  /// **'Savings you already hold'**
  String get coopOpeningSavings;

  /// No description provided for @coopOpeningHelp.
  ///
  /// In en, this message translates to:
  /// **'These become your starting balance. Nothing is posted.'**
  String get coopOpeningHelp;

  /// No description provided for @coopTotal.
  ///
  /// In en, this message translates to:
  /// **'In the coop'**
  String get coopTotal;

  /// No description provided for @coopSplit.
  ///
  /// In en, this message translates to:
  /// **'Share capital {share} · Savings {savings}'**
  String coopSplit(String share, String savings);

  /// No description provided for @coopDividendsTotal.
  ///
  /// In en, this message translates to:
  /// **'Dividends received: {amount}'**
  String coopDividendsTotal(String amount);

  /// No description provided for @coopDeposit.
  ///
  /// In en, this message translates to:
  /// **'Deposit'**
  String get coopDeposit;

  /// No description provided for @coopWithdraw.
  ///
  /// In en, this message translates to:
  /// **'Withdraw'**
  String get coopWithdraw;

  /// No description provided for @coopDividend.
  ///
  /// In en, this message translates to:
  /// **'Dividend'**
  String get coopDividend;

  /// No description provided for @coopUpcoming.
  ///
  /// In en, this message translates to:
  /// **'Regular contributions'**
  String get coopUpcoming;

  /// No description provided for @coopHistory.
  ///
  /// In en, this message translates to:
  /// **'History'**
  String get coopHistory;

  /// No description provided for @coopHistoryEmpty.
  ///
  /// In en, this message translates to:
  /// **'Nothing yet'**
  String get coopHistoryEmpty;

  /// No description provided for @coopSkip.
  ///
  /// In en, this message translates to:
  /// **'Skip this one'**
  String get coopSkip;

  /// No description provided for @coopContribution.
  ///
  /// In en, this message translates to:
  /// **'Contribution'**
  String get coopContribution;

  /// No description provided for @coopDepositEntry.
  ///
  /// In en, this message translates to:
  /// **'Deposit'**
  String get coopDepositEntry;

  /// No description provided for @coopWithdrawalEntry.
  ///
  /// In en, this message translates to:
  /// **'Withdrawal'**
  String get coopWithdrawalEntry;

  /// No description provided for @coopDividendEntry.
  ///
  /// In en, this message translates to:
  /// **'Dividend'**
  String get coopDividendEntry;

  /// No description provided for @coopDividendPaidOutEntry.
  ///
  /// In en, this message translates to:
  /// **'Dividend, paid to you'**
  String get coopDividendPaidOutEntry;

  /// No description provided for @coopOpeningEntry.
  ///
  /// In en, this message translates to:
  /// **'Starting balance'**
  String get coopOpeningEntry;

  /// No description provided for @coopTooMuch.
  ///
  /// In en, this message translates to:
  /// **'That is more than {name} holds ({amount})'**
  String coopTooMuch(String name, String amount);

  /// No description provided for @coopDepositFrom.
  ///
  /// In en, this message translates to:
  /// **'Deposit from'**
  String get coopDepositFrom;

  /// No description provided for @coopWithdrawInto.
  ///
  /// In en, this message translates to:
  /// **'Withdraw into'**
  String get coopWithdrawInto;

  /// No description provided for @coopDividendInto.
  ///
  /// In en, this message translates to:
  /// **'Paid into'**
  String get coopDividendInto;

  /// No description provided for @coopWhich.
  ///
  /// In en, this message translates to:
  /// **'Which one'**
  String get coopWhich;

  /// No description provided for @loanCoop.
  ///
  /// In en, this message translates to:
  /// **'Loan from a coop (optional)'**
  String get loanCoop;

  /// No description provided for @loanCoopNone.
  ///
  /// In en, this message translates to:
  /// **'Not from a coop'**
  String get loanCoopNone;

  /// No description provided for @loanBuildUp.
  ///
  /// In en, this message translates to:
  /// **'Capital build-up taken from the loan'**
  String get loanBuildUp;

  /// No description provided for @loanBuildUpHelp.
  ///
  /// In en, this message translates to:
  /// **'This part goes to your share capital in the coop instead of to you.'**
  String get loanBuildUpHelp;

  /// No description provided for @loanBuildUpTooBig.
  ///
  /// In en, this message translates to:
  /// **'Fees and build-up must be less than the loan'**
  String get loanBuildUpTooBig;

  /// No description provided for @planSectionLoans.
  ///
  /// In en, this message translates to:
  /// **'Borrowing and lending'**
  String get planSectionLoans;

  /// No description provided for @planSectionSaving.
  ///
  /// In en, this message translates to:
  /// **'Saving with others'**
  String get planSectionSaving;

  /// No description provided for @planTagBorrowed.
  ///
  /// In en, this message translates to:
  /// **'Loan I owe'**
  String get planTagBorrowed;

  /// No description provided for @planTagLent.
  ///
  /// In en, this message translates to:
  /// **'Loan I gave'**
  String get planTagLent;

  /// No description provided for @planTagCoop.
  ///
  /// In en, this message translates to:
  /// **'Coop'**
  String get planTagCoop;

  /// No description provided for @planTagCircle.
  ///
  /// In en, this message translates to:
  /// **'Circle'**
  String get planTagCircle;

  /// No description provided for @planRemindersTitle.
  ///
  /// In en, this message translates to:
  /// **'Plan reminders'**
  String get planRemindersTitle;

  /// No description provided for @planRemindersIntro.
  ///
  /// In en, this message translates to:
  /// **'Get a notification before a loan payment, a circle round, your pot or a coop contribution is due.'**
  String get planRemindersIntro;

  /// No description provided for @planRemindersEnable.
  ///
  /// In en, this message translates to:
  /// **'Remind me about plans'**
  String get planRemindersEnable;

  /// No description provided for @planRemindersWhen.
  ///
  /// In en, this message translates to:
  /// **'Remind me'**
  String get planRemindersWhen;

  /// No description provided for @planRemindersTime.
  ///
  /// In en, this message translates to:
  /// **'Time of day'**
  String get planRemindersTime;

  /// No description provided for @planRemindersOnDay.
  ///
  /// In en, this message translates to:
  /// **'On the day'**
  String get planRemindersOnDay;

  /// No description provided for @planRemindersDaysBefore.
  ///
  /// In en, this message translates to:
  /// **'{n, plural, =1{1 day before} other{{n} days before}}'**
  String planRemindersDaysBefore(int n);

  /// No description provided for @planRemindersWhenPick.
  ///
  /// In en, this message translates to:
  /// **'When should we remind you?'**
  String get planRemindersWhenPick;

  /// No description provided for @planRemindersEmpty.
  ///
  /// In en, this message translates to:
  /// **'Nothing to remind you about yet. Set up a plan first.'**
  String get planRemindersEmpty;

  /// No description provided for @planRemindersTooltip.
  ///
  /// In en, this message translates to:
  /// **'Reminders'**
  String get planRemindersTooltip;

  /// No description provided for @planNotifPay.
  ///
  /// In en, this message translates to:
  /// **'{name}: payment due'**
  String planNotifPay(String name);

  /// No description provided for @planNotifExpect.
  ///
  /// In en, this message translates to:
  /// **'{name}: payment expected'**
  String planNotifExpect(String name);

  /// No description provided for @planNotifPot.
  ///
  /// In en, this message translates to:
  /// **'{name}: your pot is due'**
  String planNotifPot(String name);

  /// No description provided for @planNotifBody.
  ///
  /// In en, this message translates to:
  /// **'{amount} · due {date}'**
  String planNotifBody(String amount, String date);

  /// No description provided for @planNotifBodyOverdue.
  ///
  /// In en, this message translates to:
  /// **'{amount} · was due {date}'**
  String planNotifBodyOverdue(String amount, String date);

  /// No description provided for @xl_sheetPlans.
  ///
  /// In en, this message translates to:
  /// **'Plans'**
  String get xl_sheetPlans;

  /// No description provided for @xl_dPlans.
  ///
  /// In en, this message translates to:
  /// **'Loans, savings circles and coops, with what is paid and what is still to come.'**
  String get xl_dPlans;

  /// No description provided for @xl_plTitle.
  ///
  /// In en, this message translates to:
  /// **'Plans'**
  String get xl_plTitle;

  /// No description provided for @xl_planName.
  ///
  /// In en, this message translates to:
  /// **'Plan'**
  String get xl_planName;

  /// No description provided for @xl_planType.
  ///
  /// In en, this message translates to:
  /// **'Type'**
  String get xl_planType;

  /// No description provided for @xl_planWith.
  ///
  /// In en, this message translates to:
  /// **'With'**
  String get xl_planWith;

  /// No description provided for @xl_planAmount.
  ///
  /// In en, this message translates to:
  /// **'Amount'**
  String get xl_planAmount;

  /// No description provided for @xl_planPaid.
  ///
  /// In en, this message translates to:
  /// **'Paid so far'**
  String get xl_planPaid;

  /// No description provided for @xl_planToPay.
  ///
  /// In en, this message translates to:
  /// **'Still to pay'**
  String get xl_planToPay;

  /// No description provided for @xl_planNextDue.
  ///
  /// In en, this message translates to:
  /// **'Next due'**
  String get xl_planNextDue;

  /// No description provided for @xl_planNextAmount.
  ///
  /// In en, this message translates to:
  /// **'Next amount'**
  String get xl_planNextAmount;

  /// No description provided for @xl_planTypeBorrowed.
  ///
  /// In en, this message translates to:
  /// **'Loan I owe (amount = loan)'**
  String get xl_planTypeBorrowed;

  /// No description provided for @xl_planTypeLent.
  ///
  /// In en, this message translates to:
  /// **'Loan I gave (amount = loan)'**
  String get xl_planTypeLent;

  /// No description provided for @xl_planTypeCoop.
  ///
  /// In en, this message translates to:
  /// **'Coop (amount = in the coop now)'**
  String get xl_planTypeCoop;

  /// No description provided for @xl_planTypeCircle.
  ///
  /// In en, this message translates to:
  /// **'Circle (amount = the pot)'**
  String get xl_planTypeCircle;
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
