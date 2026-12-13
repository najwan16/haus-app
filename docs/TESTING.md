# HAUS Testing Guide

## Scope

Automated tests cover deterministic domain logic, local synthetic Demo Mode, repository contracts, and the authentication landing screen. Tests do not use production Supabase credentials or personal data.

## Local commands

```powershell
flutter pub get
dart format --output=none --set-exit-if-changed lib test
flutter analyze
flutter test
flutter build web --release
```

Supabase checks are separated from general CI:

```powershell
powershell -NoProfile -File scripts/validate_supabase.ps1
powershell -NoProfile -File scripts/test_supabase.ps1 -Mode static
powershell -NoProfile -File scripts/test_supabase.ps1 -Mode live -ProjectUrl <isolated-demo-url> -AnonKey <isolated-anon-key>
```

`live` mode requires an authorized isolated demo project and synthetic accounts. It must not be pointed at production.

## Test layers

| Layer | Coverage | Environment | Status |
|---|---|---|---|
| Unit/domain | Progress, target snapshots, date keys, streaks, parsing, late intake, plan replacement | Flutter test VM | PASS |
| Local data source | Synthetic profile/plan/history, local intake, schedule changes, reset | Flutter test VM | PASS |
| Widget | Auth landing and Explore Demo entry | Flutter test renderer | PASS |
| Static backend | Migration order, SQL contracts, policy and secret-marker checks | PowerShell, no network | PASS |
| Live backend/security | RLS isolation, RPC, constraints, Storage, Realtime | Authorized isolated Supabase only | BLOCKED |
| Native integration | Camera, notifications, permission/background behavior | Android/iOS device | BLOCKED |

Assertions validate behavior rather than implementation details. A missing environment is recorded as `BLOCKED`, never as `PASS`.

See [KNOWN_ISSUES.md](KNOWN_ISSUES.md) and [TEST_RESULTS.md](TEST_RESULTS.md) for the current evidence.
