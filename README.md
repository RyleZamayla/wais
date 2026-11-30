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

Android: `flutter build apk --debug` (needs a JDK 17 and the Android SDK).
Release: `flutter build apk --release` gives an APK that can be installed directly on a phone without Google Play (for a tester on a Huawei device, say); `flutter build appbundle --release` gives the bundle for Play Console. Both are signed with the upload key from `android/key.properties` (never committed), or with the debug key when that file is missing, which is fine for a local test build only. iOS: open `ios/Runner.xcworkspace` once to pick your signing team; the minimum iOS version is 14.0.

## Quality
```
flutter analyze
flutter test
```

## Layout
`lib/core` (theme, db, utils, widgets), `lib/features/{transactions,stats,accounts,events,goals,streak,recap,milestones,setup,tour,lock,settings}`, `lib/l10n` (ARB files: add `app_<locale>.arb` to add a language). `site/` (landing page and privacy policy), `tool/` (icons, screenshots, posters).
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

## Website and privacy policy
`site/` is the public website, served at https://wais.rlx-dev.com by GitHub Pages: `index.html` is the landing page and `privacy.html` is the privacy policy that the Play listing links to. `.github/workflows/pages.yml` deploys only `site/` whenever it changes on `main` (`docs/` holds the reference app's screenshots and is deliberately never published). Page images are in `site/img/`: `p_*.webp` are transparent phone cutouts made from `store_screenshots/android/raw` with `tool/frame_shots.py`, and `og.png` is the social-preview image.
The policy text exists twice and must be changed together: `site/privacy.html` and the in-app screen `lib/features/settings/privacy_screen.dart` (strings `privacy*` in `lib/l10n/app_en.arb`). It says WAIS is a paid app bought through Google Play, with no in-app purchases, ads, analytics or accounts, and discloses the exchange-rate lookup. Update it, and the Play Data safety form, before adding anything that collects or sends data.
After a UI change, retake the store images with `tool/screenshots.sh android` (boots nothing for you: start the emulator first), then `python3 tool/make_posters.py android`, and rebuild the `site/img/p_*.webp` cutouts; the workbook picture on the landing page uses the same sample figures, so update it too.

## Things to know
- Almost everything stays on the device. The one exception: looking up an exchange rate for a foreign-currency transaction asks the free Frankfurter service (`api.frankfurter.dev`), sending only the two currency codes and the date. If it cannot be reached, you type the rate yourself. Android declares the `INTERNET` permission for that alone (HTTPS only), and `test/network_usage_test.dart` fails if any other code uses the network or a networking, ads or analytics package is added. Android cannot limit the permission to one host, so keep the privacy policy true if that ever changes.
- Widgets show what the app last knew, so a figure for an earlier day or month shows a dash until the app is opened. Amounts turn to dots while the app passcode is on, or when the user switches Hide amounts on.
- Backups are plain zip files and are **not encrypted**; keep them somewhere safe.
- Changing the main currency only changes the label; stored amounts are not converted.
- Not built yet: the "carry-over" setting, extra languages (add `lib/l10n/app_<locale>.arb`), and the custom features in `docs/ideas.md` section 8.
- Face ID, notifications and the Keychain only work on a real device or simulator, not in the unit tests.
