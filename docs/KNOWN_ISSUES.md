# HAUS Known Issues and Validation Limits

- Live Supabase integration tests are blocked until an isolated demo project, synthetic users, and authorization are available.
- `supabase`, `psql`, and Docker are not installed on the current host, so migrations were validated statically only.
- Android licenses/device and iOS/macOS/Xcode are unavailable; camera, permission, background notification, and release signing remain unverified.
- Authenticated browser flows and live Realtime behavior remain unverified.
- No live hosting deployment was authorized or claimed.
- `pub get` reports 37 newer dependency versions incompatible with the current constraints; upgrades remain intentionally deferred for compatibility review.
- Release signing is not configured; local Android evidence is debug-only.
