# Contributing to HAUS

Thank you for helping improve HAUS. Contributions should preserve its hydration habit-tracking purpose and keep the project safe to run from a clean checkout.

## Before opening a change

1. Read [README.md](README.md), [SECURITY.md](docs/SECURITY.md), and [TESTING.md](docs/TESTING.md).
2. Never use the original production Supabase project.
3. Use synthetic data and an isolated development backend for authenticated work.
4. Avoid adding features outside the documented product scope.

## Development checks

```powershell
flutter pub get
dart format --output=none --set-exit-if-changed lib test
flutter analyze
flutter test
```

Run the static Supabase checks when changing migrations or backend contracts. Do not include local configuration, tokens, screenshots containing personal data, generated build output, or signing files.

## Pull requests

Describe the behavior change, affected platforms, tests actually run, and any blocked validation. Keep changes focused and update the relevant docs/acceptance matrix. A reviewer must be able to distinguish source-verified behavior from environment-dependent claims.
