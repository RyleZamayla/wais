# WAIS

Personal money manager (Flutter, iOS + Android). *Wais* is Filipino for savvy with money. All data is stored locally (Drift/SQLite); no backend.
Project brief and feature notes: `docs/ideas.md`. Debug sample data: `docs/sample-data.md`. Reference screenshots: `docs/reference/`.

## Setup
```
flutter pub get
dart run build_runner build --delete-conflicting-outputs   # regenerate Drift code after schema changes
flutter gen-l10n                                           # regenerate localizations (also runs on build)
```
`build_runner` is pinned `<2.8.0` because newer versions break `drift_dev` with this Flutter SDK.

## Run
```
flutter devices
flutter run -d <device-id>        # e.g. the connected iPhone (unlock it, enable Developer Mode, trust this Mac)
```
In debug builds, More > "Load sample data (debug)" replaces the app's data with a full year of made-up history, from 1 January to today (about 1,500 entries, several on most days, as if everything were tracked diligently). It covers every feature: subcategories, tags, planned events, foreign-currency payments, repeats and instalments, card billing and budgets. See `docs/sample-data.md`.

Android: `flutter build apk --debug` (needs a JDK 17 and the Android SDK). iOS: open `ios/Runner.xcworkspace` once to pick your signing team; the minimum iOS version is 14.0.

## Quality
```
flutter analyze
flutter test
```

## Layout
`lib/core` (theme, db, utils, widgets), `lib/features/{transactions,stats,accounts,events,goals,streak,recap,milestones,setup,tour,lock,settings}`, `lib/l10n` (ARB files: add `app_<locale>.arb` to add a language).
Money is integer minor units. The app name lives in `lib/core/constants.dart`.

## The name and mark
WAIS stands for **W**allet, **A**ccounts, **I**ncome and **S**pending. The mark is a W that zigzags down and up, like money going out and coming in. Its four strokes carry the four ideas in their own colours (amber, teal, mint, rose), the same colours used for income and expense across the app. The mark is `lib/core/widgets/wais_mark.dart` (lock screen, About, More). `python3 tool/make_icons.py` redraws the iOS and Android launcher icons (including the Android adaptive and themed layers), the 512 px Play Store icon and the W on its own for widgets in `store_assets/` (needs Pillow). Keep the W's corners in `make_icons.py` and `wais_mark.dart` in step.
The Dart package is `wais`. The bundle ID (`com.engagis.cashcompass`) and the database file name (`cashcompass`) keep the app's first name on purpose, so existing installs and data are not lost.

## Features
- Trans tab: Daily, Calendar, Monthly and Summary views, search, bookmarks, filter, Excel/CSV export.
- Stats tab: category chart, budget progress, notes and event budgets.
- Events: one-off planned events (a trip, a birthday) with their own budget items; spending is linked to an event and can be left out of the monthly figures.
- Accounts: groups, credit-card billing cycle, balances derived from transactions.
- Foreign currency: a transaction can be entered in another currency. It is stored in the main currency, with the amount paid, the currency and the rate kept alongside; the rate is looked up for the transaction's date and can be edited.
- Calculator keypad: amount and fee fields take formulas such as `120 + 45.50` or `300 ÷ 4` (+ − × ÷), worked out with = or Done, so there is no need to switch apps.
- Engagement: logging streak (with "nothing to log today" days), savings goals, weekly recap, milestones, evening reminder that skips a day already logged, and a getting-started checklist.
- App tour: an interactive 29-step walkthrough that lights up the real buttons. Always available under More > App tour (`lib/features/tour/`).
- Home screen widgets (Android and iOS): Today and streak (with a 7-day chart), Month budget, Savings goal and Quick add; on iOS also as lock screen widgets. The app hands the widgets finished text and numbers (`lib/core/services/home_widgets.dart`, `widget_snapshot.dart`, kept current by `home_widget_sync.dart`); the native side only draws them, so it never touches the database: Android in `android/app/src/main/kotlin/.../widgets/`, iOS in `ios/WaisWidgets/` (SwiftUI/WidgetKit; `tool/render_ios_widgets.sh` draws the views to PNGs). Taps open the app through `wais://app/<route>`. More > Home screen widgets has the hide-amounts switch, and on Android add buttons (iOS has no such API).
  iOS needs the App Group `group.com.ryle.cashcompass` on both `com.ryle.cashcompass` and `com.ryle.cashcompass.WaisWidgets` for the signing team (Xcode's automatic signing registers it). The extension takes its version from Flutter through `ios/WaisWidgets/Widgets.xcconfig`.
- More: main currency, transaction/period settings, repeats and installments (including "first Monday"-style monthly repeats), event budgets, savings goals, milestones, backup/restore/reset, passcode and Face ID, daily reminder, style (dark/light/auto and accent colour), language.

## Things to know
- Almost everything stays on the device. The one exception: looking up an exchange rate for a foreign-currency transaction asks the free Frankfurter service (`api.frankfurter.dev`), sending only the two currency codes and the date. If it cannot be reached, you type the rate yourself.
- Widgets show what the app last knew, so a figure for an earlier day or month shows a dash until the app is opened. Amounts turn to dots while the app passcode is on, or when the user switches Hide amounts on.
- Backups are plain zip files and are **not encrypted**; keep them somewhere safe.
- Changing the main currency only changes the label; stored amounts are not converted.
- Not built yet: the "carry-over" setting, extra languages (add `lib/l10n/app_<locale>.arb`), and the custom features in `docs/ideas.md` section 8.
- Face ID, notifications and the Keychain only work on a real device or simulator, not in the unit tests.
