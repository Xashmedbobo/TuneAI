# TuneAI.Mobile

Flutter cross-platform client for TuneAI (Android, iOS, Windows).

## Quick start

```powershell
cd TuneAI.Mobile
flutter pub get
flutter run
```

Point the API at a running `TuneAI.Backend` (default local: `http://127.0.0.1:5000/api`). See `lib/core/constants.dart` and root `run-local.ps1`.

## Tests

```powershell
flutter analyze --no-fatal-infos
flutter test
```
