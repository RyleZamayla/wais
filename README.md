# WAIS

Personal money manager (Flutter, iOS + Android). *Wais* is Filipino for savvy with money. All data is stored locally (Drift/SQLite); no backend.
Project brief: `docs/ideas.md`. Reference screenshots: `docs/reference/`.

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
In debug builds, More > "Load sample data (debug)" replaces the app's data with about three months of made-up history (1 September to today).

Android: `flutter build apk --debug` (needs a JDK 17 and the Android SDK). iOS: open `ios/Runner.xcworkspace` once to pick your signing team; the minimum iOS version is 14.0.

## Quality
```
flutter analyze
flutter test
```

## Layout
`lib/core` (theme, db, utils, widgets), `lib/features/{transactions,stats,accounts,settings,my_features}`, `lib/l10n` (ARB files: add `app_<locale>.arb` to add a language).
Money is integer minor units. The app name lives in `lib/core/constants.dart`.

## The name and mark
WAIS stands for **W**allet, **A**ccounts, **I**ncome and **S**pending. The app shows this through its mark instead of spelling it out: four tiles, each with its own colour and glyph (amber wallet, teal bank, mint arrow in, rose arrow out). The same colours are used for income and expense across the app. The mark is `lib/core/widgets/wais_mark.dart` (also on the lock screen and About screen), and `python3 tool/make_icons.py` redraws the app icons from the same shapes (needs Pillow).
The Dart package is `wais`. The bundle ID (`com.engagis.cashcompass`) and the database file name (`cashcompass`) keep the app's first name on purpose, so existing installs and data are not lost.

## Features
- Trans tab: Daily, Calendar, Monthly, Summary and Description views, search, bookmarks, filter, Excel/CSV export.
- Stats tab: category chart, budget progress and notes.
- Accounts: groups, credit-card billing cycle, balances derived from transactions.
- More: currencies and exchange rates, transaction/period settings, repeats and installments, backup/restore/reset, passcode and Face ID, daily reminder, accent colour, language.

## Things to know
- Everything stays on the device. Backups are plain zip files and are **not encrypted**; keep them somewhere safe.
- Changing the main currency only changes the label; stored amounts are not converted.
- Not built yet: light theme, "carry-over" setting, extra languages (add `lib/l10n/app_<locale>.arb`), and the custom features in `docs/ideas.md` section 8.
- Face ID, notifications and the Keychain only work on a real device or simulator, not in the unit tests.
