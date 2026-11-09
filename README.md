# CashCompass

Personal money manager (Flutter, iOS + Android). All data is stored locally (Drift/SQLite); no backend.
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
In debug builds, More > "Load sample data (debug)" fills the app with made-up data.

## Quality
```
flutter analyze
flutter test
```

## Layout
`lib/core` (theme, db, utils, widgets), `lib/features/{transactions,stats,accounts,settings,my_features}`, `lib/l10n` (ARB files: add `app_<locale>.arb` to add a language).
Money is integer minor units. The app name lives in `lib/core/constants.dart`.
