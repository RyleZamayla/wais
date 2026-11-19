# Money Manager Mobile App: Project Brief and Ideas

Claude Code: read this whole file before planning or writing code. It is the source of truth for
scope, build order, and my custom feature ideas. Reference screenshots are in `docs/reference/`.
Work one phase at a time and wait for my approval before moving on (see "How to work").

---

## 1. Overview
A personal money manager mobile app in Flutter, modeled on a commercial money manager app I use,
with room for my own features.

- Do NOT copy the other app's name, logo, icons, ads, or branding. Use an original name
  (placeholder constant `MoneyLedger`, defined in one place), Material Icons, and my own styling.
- Do NOT use real figures from the screenshots as seed data. Use made-up sample data.
- Flutter (Dart, null-safe), iOS and Android.
- All data stored locally on the device. No backend or accounts. The only network call is the exchange-rate lookup for a foreign-currency transaction (the user can type the rate instead).
- Keep the data layer behind repository interfaces so cloud sync can be added later.
- Dark theme by default with a coral/red accent. A light theme and an Auto option were added on 2026-11-14 (More > Style).
- Default currency PHP (₱). The main currency is a setting (it only relabels; stored amounts are not converted), with one formatter used everywhere. A single transaction can also be entered in another currency; the rate is looked up for its date.

## 2. Suggested stack (propose changes if there is a good reason)
- State management: Riverpod
- Local database: Drift (SQLite), with migrations set up from day one
- Routing: go_router
- Charts: fl_chart
- Other: intl, table_calendar (or a custom calendar grid)
- Money is stored as integer minor units (centavos), never as double.

## 3. Project structure and quality
- Feature-first layout: `lib/features/{transactions,stats,accounts,settings}` plus `lib/core` (theme, db, utils, widgets).
- Custom features go in `lib/features/<feature_name>/` so existing modules stay untouched.
- Unit tests: money formatting, balance calculation, period/week grouping, budget math.
- Widget tests: the add-transaction flow.
- A debug-only seed-data button or script so every screen can be checked.
- Run `flutter analyze` and the tests after each phase and fix problems.
- README with setup and run instructions.

## 4. Navigation
Bottom navigation, 4 tabs:
1. Trans. (label shows today's date as month/day)
2. Stats
3. Accounts
4. More (settings)

---

## 5. Feature breakdown

### 5.1 Transactions tab
Top bar: search icon, bookmarks (favorites) icon, filter icon. Below it: month navigator
(prev/next arrows and label), then sub-tabs **Daily, Calendar, Monthly, Summary, Description**.
A header shows Income (blue), Expense (red), Total for the selected period.
A floating "+" button opens the add-transaction screen.

- [ ] **Daily**: transactions grouped by day. Day header has the day number, weekday badge, and that day's income/expense totals. Each row: category (left), note and account (middle), amount (right, colored by type).
- [ ] **Calendar**: month grid. Each cell shows income (blue), expense (red), and net (white). Today highlighted. Tapping a day shows or jumps to that day's transactions.
- [ ] **Monthly**: yearly view. Navigator shows the year; each month is an expandable row (income, expense, net). Expanding shows weekly ranges (e.g. 11/1 ~ 11/7) with income and expense totals. Current week highlighted.
- [ ] **Summary**: card with expenses grouped by account type; budget card (total budget, progress bar with a "Today" marker, spent vs remaining); "Export data to Excel" button (.xlsx or .csv, then share sheet).
- [ ] **Description**: searchable list of transactions that have a description.

#### Add / edit transaction screen
- [ ] Toggle: Income / Expense / Transfer
- [ ] Fields: Date (picker), Amount (in-app calculator keypad: + − × ÷ formulas, worked out with = or Done), Category (picker), Account (picker), Note (autocomplete from previous notes)
- [ ] Transfer mode: From account, To account, Amount, optional fee
- [ ] Extras: "+ Tag" chips, Description with attach-photo (stored locally), Rep/Inst. control (repeat or installment)
- [ ] Edit mode: Delete, Copy, Bookmark buttons

#### Filter screen
- [ ] Full screen with month navigator, income and expense summary rings, tabs: Income categories, Expense categories, Account
- [ ] Checkboxes with an "All" option; Account tab shows transfer-in and transfer-out per account
- [ ] Applying a filter affects the transaction views

### 5.2 Stats tab
Segmented control **Stats / Budget / Note**, a period dropdown (W, M, Y, etc.), a period navigator,
and an Income / Expense toggle showing period totals.

- [ ] **Stats**: pie chart with percentage labels; ranked category list with colored percentage badge, name, amount. Tapping a category shows its transactions.
- [ ] **Budget**: remaining budget for the period, button to Budget Setting, progress bar with "Today" marker, per-category budget vs actual.
- [ ] **Note**: transactions grouped by note text, showing note, count, total; sort toggle.

### 5.3 Accounts tab
- [ ] Header cards: Assets, Liabilities, Total
- [ ] Account groups with subtotals: Cash, Accounts (bank and e-wallet), Card (credit cards show Balance Payable and Outstanding Balance)
- [ ] Pencil icon enters edit mode: delete (minus) button, show/hide (eye) toggle, drag handle to reorder accounts and groups
- [ ] "+" opens the add-account form: Group, Name, Amount (opening balance), Description
- [ ] Tapping an account shows its transaction history and running balance
- [ ] Seed sample groups: Cash, Accounts, Card

### 5.4 More (settings)
Build as real screens unless marked "later".
- [ ] Backup: export and import the local database file; complete reset with a confirmation dialog
- [ ] Passcode / biometric lock (on/off)
- [x] Main currency setting. Sub-currency (second currency) was built, then removed on 2026-11-14: not needed.
- [ ] Alarm setting: daily reminder to log expenses (local notifications)
- [ ] Style (theme) and Language setting (English first; use Flutter l10n, no hardcoded strings)
- [ ] Transaction settings: monthly start date, carry-over setting, period options
- [ ] Repeat setting: manage recurring transactions
- [ ] Copy-paste settings: what gets copied when duplicating a transaction
- [ ] Income and Expense category settings: CRUD, subcategories, icons, colors, reordering
- [ ] Accounts setting: account groups, include-in-totals toggle, etc.
- [ ] Budget setting: per-category monthly budgets
- [ ] Tag settings
- [x] ~~"My Features" placeholder~~ removed from More: custom features now sit where they are used (see section 8)

## 6. Data model (starting point, refine as needed)
Transaction, Account, AccountGroup, Category (parent for subcategories, income/expense type), Tag,
TransactionTag, Budget, RecurringRule, Attachment, AppSettings.
- A transfer is one logical transaction affecting two accounts.
- Account balances are derived (opening balance + transactions), not stored redundantly.

---

## 7. Build phases
Check each off when I have approved it.

- [ ] **Phase 1**: project setup, theme, navigation shell, Drift schema and repositories, seed data
- [ ] **Phase 2**: accounts and categories (CRUD)
- [ ] **Phase 3**: add/edit transaction screen, including transfers
- [ ] **Phase 4**: Daily, Calendar, Monthly, Summary, Description views, and the filter screen
- [ ] **Phase 5**: Stats (charts, budget, notes)
- [ ] **Phase 6**: settings, backup/restore, recurring transactions, notifications, passcode
- [ ] **Phase 7**: Excel/CSV export, polish, tests

## How to work
1. First read the screenshots in `docs/reference/` and this file. Summarize your understanding and list open questions. Ask before assuming anything important.
2. Propose a plan for the phases above and wait for my approval.
3. Build one phase at a time. At the end of each phase, tell me what works, how to run it, and what is next. Do not continue until I confirm.
4. Commit after each phase with a clear message.

---

## 8. My custom features
Do not build anything below unless its Status is **Ready** and I ask for it.

How to use: copy the template for each idea. Status: `Idea` -> `Planned` -> `Ready` -> `In progress` -> `Done`.
Priority: `P1` (want soon), `P2` (nice to have), `P3` (someday).

### Template
### <Feature name>
- **Status:** Idea
- **Priority:** P2
- **Problem / why I want it:** <what annoys me today, or what I want to be able to do>
- **What it should do:**
  - <behaviour 1>
  - <behaviour 2>
- **Where it lives in the app:** <new tab, inside Stats, button on Add Transaction, More > My Features>
- **Data needed:** <new tables/fields, or "uses existing transactions">
- **Edge cases / rules:** <transfers, hidden accounts, deleted categories, etc.>
- **Done when:** <how I will know it works>
- **Notes / links:** <screenshots, other apps I like>

### Logging streak
- **Status:** Done
- **Priority:** P1
- **Problem / why I want it:** A reason to open the app every day, so the records stay complete.
- **What it should do:**
  - Count the days in a row with at least one transaction made by hand (repeats that run by themselves do not count; future-dated ones do not count).
  - "Nothing to log today" marks a quiet day so it still counts. Undo is offered.
  - Today still open? The streak stays alive from yesterday until the day ends.
  - Show the best streak once today is logged.
- **Where it lives in the app:** a slim card at the top of the Trans tab (`lib/features/streak/today_card.dart`, logic in `lib/core/utils/streak.dart`).
- **Data needed:** none new. Quiet days are a setting (`streak_rest_days`, latest 400 kept), so backups carry them.
- **Done when:** the streak grows with each logged day, survives a quiet day, and resets after a missed day.

### Savings goals
- **Status:** Done
- **Priority:** P1
- **Problem / why I want it:** I want to set aside money for a goal and see my progress.
- **What it should do:**
  - Create a goal with a name, target amount, optional target date, icon and colour.
  - Add money to a goal, or take some out (never more than is saved). Each entry keeps a date and an optional note, and can be swiped away.
  - Show a progress ring, what is left, and what to put aside each month to make the date.
  - Forecast the finish date from the pace so far, once there is a week of history.
  - Reached goals say so and sort below the open ones.
- **Where it lives in the app:** More > Savings goals, and a shortcut on the Trans tab card (`lib/features/goals/`, logic in `lib/core/utils/goals.dart`).
- **Data needed:** `goals` and `goal_contributions` tables (schema v8), included in backups.
- **Edge cases / rules:** Goal amounts do not affect account balances. Deleting a goal deletes its history after a confirmation.
- **Done when:** I can create a goal, add contributions, and see progress.

### Weekly recap
- **Status:** Done
- **Priority:** P2
- **Problem / why I want it:** A reason to come back each week and a quick read on how spending is going.
- **What it should do:**
  - Once a week has ended, show a card for that week: total spent, the change on the week before, the category with the most spending (subcategories roll up into their parent) and what is left of this month's budget.
  - Closing the card hides it for that week; the next week brings a new one.
  - Weeks follow the first-weekday setting. A week with no spending shows nothing.
- **Where it lives in the app:** below the streak card on the Trans tab (`lib/features/recap/weekly_recap_card.dart`, logic in `lib/core/utils/weekly_recap.dart`).
- **Data needed:** none new. The closed week is a setting (`recap_dismissed_week`).
- **Edge cases / rules:** Income and transfers are left out. The budget figure matches the Overview tab (every expense in the month).
- **Done when:** the card shows last week's figures and stays closed once dismissed.

### Milestones
- **Status:** Done
- **Priority:** P2
- **Problem / why I want it:** Small, quiet wins that show progress without nagging.
- **What it should do:**
  - Nine milestones: first entry, 100 and 500 entries, 7/30/100-day streaks, every day of a whole month logged, a whole month within budget, and a savings goal reached.
  - Locked ones show their progress. New ones carry a "New" tag, and More shows a badge until they have been viewed.
  - Everything is worked out from existing records; nothing extra is stored except which ones were seen.
- **Where it lives in the app:** More > Milestones (`lib/features/milestones/`, logic in `lib/core/utils/milestones.dart`).
- **Data needed:** none new. The seen ids are a setting (`milestones_seen`).
- **Edge cases / rules:** Entries count hand-made transactions only (not repeats that ran by themselves, not future-dated ones). Streak milestones use the longest run ever. A month in progress never counts. "Within budget" uses the budget as it is now.
- **Done when:** milestones appear as the records earn them and the badge clears once viewed.

### Evening nudge
- **Status:** Done
- **Priority:** P2
- **Problem / why I want it:** The daily reminder should only speak up on days it is needed.
- **What it should do:**
  - When today is already logged (a transaction, or a day marked "nothing to log"), the first notification moves to tomorrow.
  - While a streak is alive, the text says so: "Log today to keep your 12-day streak going."
  - The reminder is scheduled again when the app opens or comes back to the foreground, and whenever today becomes logged or the streak changes.
- **Where it lives in the app:** More > Reminder (same switch and time as before); logic in `lib/core/services/reminder_sync.dart` and `lib/core/widgets/reminder_sync.dart`.
- **Data needed:** none new.
- **Edge cases / rules:** A phone cannot run code when a notification is due, so the skip is decided when the app last ran. Logging something outside the app is not possible, so this cannot misfire; if the app is never opened, the reminder keeps arriving daily.
- **Done when:** logging today stops tonight's reminder, and deleting that entry brings it back.

### App tour
- **Status:** Done
- **Priority:** P1
- **Problem / why I want it:** Anyone who forgets how the app works should be able to go over it again, with the real buttons pointed out.
- **What it should do:**
  - An interactive tour of 29 steps: the screen dims, the real button stays lit with a ring, and a short card says what it does. It covers the Journal, Insights, Accounts and More tabs, including the built-in calculator for amounts, other currencies, event planning, repeats, event budgets, passcode and style.
  - On "tap" steps (Calendar tab, Insights, Accounts, More) the lit area is open: the user taps the real thing and the tour moves on. Other steps wait for Next; Back and Skip are always there. It switches tabs and scrolls lists by itself.
  - Finishing the tour (not skipping) is remembered.
- **Where it lives in the app:** More > App tour, always there, one tap to start (`lib/features/tour/`: host, steps, targets). A screen takes part by giving a widget `key: tourKey(TourTarget.x)`.
- **Data needed:** none new. Setting: `tour_done`.
- **Edge cases / rules:** If a highlighted widget is not on screen the card shows centred without a highlight. Keep card text to one short sentence. Adding a step: add a `TourStepId` (and its two strings), and a `TourTarget` key if it needs one.
- **Done when:** anyone can take the tour at any time and tap through the app with the real buttons lit.

### Getting started checklist
- **Status:** Done
- **Priority:** P1
- **Problem / why I want it:** New users should find their way quickly.
- **What it should do:**
  - A card on the Journal tab for new users: "Getting started - 2 of 8 done", what comes next, a progress bar, and Hide. It opens the full checklist.
  - Eight steps, each ticking itself: take the app tour, add an account, log a first transaction, set a budget, make a backup (an export counts), turn on the reminder, set a passcode, create a savings goal. Tapping a step opens its screen (the tour row starts the app tour).
  - The card stays away once the user hides it, finishes everything, or has 30 or more entries (an established user). The full list is always under More > Getting started, with a switch to bring the card back.
- **Where it lives in the app:** the card on the Journal tab and More > Getting started (`lib/features/setup/`, logic in `lib/core/utils/setup_steps.dart`).
- **Data needed:** none new. Settings: `setup_hidden`, `last_backup` (set after a backup is exported), and the tour's `tour_done`.
- **Edge cases / rules:** Entries count hand-made transactions only. "Next:" always suggests the tour until it has been finished.
- **Done when:** a new user can follow the card to set the app up.

### Backlog (one-liners, to flesh out later)
- 
