# HAUS Test Results

## Run metadata

- Date: 2026-12-13
- Host: Windows 11
- Flutter: 3.47.8
- Dart: Flutter-bundled 3.13.7
- Data: synthetic/local only; no production backend access

## Latest executed commands

| Command | Result | Evidence |
|---|---|---|
| `flutter pub get` | PASS | Dependencies resolved; 37 newer incompatible versions reported |
| `dart format lib test` | PASS | Formatting completed with no remaining changes |
| `flutter analyze` | PASS | `No issues found!` |
| `flutter test` | PASS | 20 tests passed, 0 failed, 0 skipped |
| `powershell -NoProfile -File scripts/validate_supabase.ps1` | PASS | Static migration/security validation |
| `powershell -NoProfile -File scripts/test_supabase.ps1 -Mode static` | PASS | Static Supabase smoke checks |
| `flutter build web --release` | PASS | Artifact generated under ignored `build/web/` |

## Coverage summary

- Unit/domain and regression tests: PASS.
- Demo isolation, intake, schedule update, reset: PASS.
- Auth landing/Explore Demo widget acceptance: PASS.
- Live Supabase RLS, Storage, RPC, duplicate prevention, and Realtime: BLOCKED; no authorized isolated project and local SQL tooling.
- Camera and native notification journeys: BLOCKED; no compatible device/iOS Xcode host.
- Authenticated browser journey: BLOCKED; no authorized isolated Supabase configuration.

No test was disabled or weakened to obtain a passing result.
