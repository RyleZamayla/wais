# Sample data (debug)

More > "Load sample data (debug)" (debug builds only) calls `seedSampleData` in `lib/core/db/seed.dart`. It **replaces** accounts, categories, transactions, tags, repeats, events, budgets, savings goals and plans with made-up figures. Never real ones.

The aim is to show how the app looks after a year of tracking everything diligently, so every screen and every feature has something to show.

## Shape
- **Range:** 1 January of the current year up to today. Nothing is dated in the future. Run on 1 January it holds one day; run on 31 December it holds the whole year.
- **Repeatable:** the same `seed` (default 2026) gives the same data. A different seed changes amounts and which optional entries happen.
- **Volume:** about 1,500 entries by mid-November, several on most days (nearly every day has at least one).

## Accounts
| Account | Group | Notes |
|---|---|---|
| Wallet | Cash | Refilled by "ATM cash" transfers (fee) when low |
| Sample Bank | Accounts | Pay, rent, bills, card payments, transfers |
| E-Wallet | Accounts | Refilled by "Top up" transfers (fee) when low |
| Sample Savings | Savings | Monthly savings, interest, dividends |
| Sample Card | Card | Statement day 20, due day 10, limit 120,000; opens with a December bill carried over |
| Personal loan | Loan and Insurance | An old-style loan account (that group is retired), owed and repaid monthly, never overpaid. It shows "Plan in need to setup". |

Balances are checked along the way: cash, bank, e-wallet and savings are never overdrawn, and the card stays within its limit.

## What happens in the year
- **Every month:** pay on the 5th and 20th (a raise from July), rent, internet, electricity, water, phone plan (from March), Netflix, Spotify, cloud storage (USD), gym on the first Monday (from February), savings and loan transfers, the card statement paid on the 10th, interest at month end.
- **Quarterly:** insurance premium (Jan, Apr, Jul, Oct); dividends (Mar, Jun, Sep).
- **Every weekday:** commute twice, lunch, often breakfast, coffee and snacks, now and then ride-hailing or a client lunch (paid on the card, tagged Reimbursable, paid back at month end).
- **Weekends:** weekly groceries, markets, laundry, dinners out, outings, offering.
- **One-offs:** Valentine dinner, annual check-up, tax refund, mid-year and performance bonuses, dentist, laptop battery, birthday.
- **Uncategorised entries** with no note, as a hurried log would leave.

## Feature coverage
- **Subcategories:** 17 under Food, Transport, Bills, Entertainment, Health, Shopping and Home.
- **Tags:** Work, Family, Trip, Birthday, Reimbursable, Date night.
- **Planned events** (each excluded from the monthly figures, with budget items):
  - Singapore trip, 20-24 March: flights, hotel, food, activities, shopping, local transport, insurance. The Trip fund is moved from savings to the bank beforehand.
  - Mum's 60th birthday, 13 June: catering goes over its item budget, the party as a whole stays within budget.
  - Baguio weekend, 17-19 October.
  - Christmas, 24-25 December: still ahead, a few gifts and decorations bought early.
  - On the days away there is no commute or office lunch.
- **Savings goals:** "Emergency fund" (150,000, 10,000 put aside on the 5th of each month from February, due next 31 March) and "New laptop" (60,000, 6,000 a month from January, due 31 December).
- **Plans:** four plans, each with its own account. "Phone loan" (borrowed, 30,000 over 12 months at 12% flat; 3 payments made earlier, then 2 more paid ahead today from Sample Bank with 300 of interest waived, which shows the rebate), "Loan to Ana" (a loan you gave: 12,000 over 6 months, 2 payments received), "Office paluwagan" (circle of 10 at 2,000 a month, 7 rounds done, your turn is round 8) and "Sample Coop" (15,000 share capital and 8,000 savings held, 1,000 a month into savings). Only the pay-ahead posts transactions; the rest start from their opening figures. The old-style "Personal loan" under Loan and Insurance shows "Plan in need to setup" and can be adopted into a plan.
- **Foreign currency:** the Singapore trip in SGD, the cloud plan and an online course in USD, an online order in AUD. Each keeps the amount paid, the currency and a rate that drifts through the year. The pesos amount is the rate times the amount paid.
- **Repeats:** Rent, Phone plan (a 12-month instalment, 3 left), Netflix, and Gym (first Monday of the month). Each is due again after today, so the repeat engine carries on without duplicates.
- **Card billing:** a statement cycle with a live balance, due amount and utilisation.
- **Budgets:** an overall monthly budget and seven category budgets (some are exceeded in some months, on purpose).
- **Bookmarks and descriptions:** on the notable entries.

## Changing it
- Edit `lib/core/db/seed.dart`. The day-by-day routine is the loop near the end of the function; one-off entries are filed with `at(month, day, ...)`.
- `test/seed_test.dart` checks the shape above. Update it when the data changes on purpose.
- `test/ui_layout_test.dart` and `test/accounts_links_test.dart` also load the sample data.
