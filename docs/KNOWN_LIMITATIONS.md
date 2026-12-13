# HAUS Known Limitations

## Critical validation limitations

1. The Supabase database was not executed remotely from this workspace. Static migration checks passed, but live RLS, Storage ownership, RPC transaction, duplicate, anonymous denial, and Realtime tests remain unverified.
2. No Android device was connected. Camera permissions, evidence capture, upload, notifications, background behavior, and physical startup remain unverified.
3. iOS requires macOS/Xcode and Apple signing assets, which are unavailable on this Windows host.
4. Authenticated browser flow was not completed. The committed screenshots are from the offline Explore Demo flow and use synthetic local data; they do not prove Supabase authentication.

## Release limitations

- The Android artifact is debug-signed.
- The Android/iOS package identifiers were separated from the original app, but the native launcher art remains the Flutter starter icon.
- No verified hosting URL or GitHub Release exists.
- No project `LICENSE` was added without owner authorization.
- Build outputs are local ignored artifacts, not committed release binaries.

## Dependency and environment limitations

- `flutter pub get` reports 37 newer package versions incompatible with current constraints; upgrades were not silently applied.
- Android SDK license/device availability and macOS/Xcode remain external prerequisites.
- Demo Mode is in-memory and resets when exited or recreated.
- Web does not provide native-equivalent background notifications or guaranteed camera/media behavior.

## Data and privacy boundaries

- Demo data is synthetic and must remain synthetic.
- Do not put real user photos, videos, credentials, database passwords, service-role keys, or signing material in the repository or issue tracker.
- The original production Supabase project and original repository were not accessed or modified by this audit.
