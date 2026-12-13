# HAUS 1.0.0+1

## Status

Pre-release application artifact. This is not a production release.

## Included

- Hydration profile, recommended/manual plans, schedules, progress, history, streaks, and authentication flows.
- Local synthetic Explore Demo that requires no account or Supabase credentials.
- Flutter Web release build configuration.
- Android debug APK built with the isolated application ID `id.haus.haus.demo`.

## Validation

- `flutter analyze`: passed.
- `flutter test`: 20 passed, 0 failed, 0 skipped.
- `flutter build apk --debug`: passed.
- `flutter build web --release`: passed.
- Static Supabase validation: passed.

## Limitations

- Android APK is debug-signed and not production-ready.
- Native camera, notifications, iOS distribution, authenticated backend flows, live hosting, and device startup validation remain unverified.
- Native launcher assets are still based on the Flutter starter icon and should be replaced with an owner-approved HAUS icon before public distribution.
- No project license or public GitHub release has been added.
