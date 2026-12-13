# HAUS Project Handover

## What is ready

HAUS is ready for a controlled application review using local Demo Mode, the verified Flutter Web build, and the Android debug APK. The repository includes architecture, database, security, testing, release, and contribution documentation.

## Run locally

From the repository root:

```powershell
flutter pub get
flutter run -d chrome
```

On the authentication landing screen, select **Jelajahi Demo / Explore Demo**. No Supabase configuration is needed for this walkthrough.

## Demonstrate the product

1. Open Demo Mode and point out the synthetic-data banner.
2. Show the profile, daily target, schedule, reminders, progress, history, and streak.
3. Edit a local schedule and show that the shared screens update.
4. Open a pending reminder and use the clearly simulated demo evidence action.
5. Show the updated progress/history, then reset or exit Demo Mode.
6. Explain that real camera, Storage, Auth, notifications, and RLS require the blocked isolated backend/device validation.

## Build commands

```powershell
flutter analyze
flutter test
flutter build apk --debug
flutter build web --release
```

Artifact locations and hashes are recorded in [RELEASE_GUIDE.md](RELEASE_GUIDE.md).

## Safe authenticated setup

Only use an isolated Supabase project. Copy [supabase.example.json](../config/supabase.example.json) to the ignored `config/supabase.local.json`, use a publishable/anon key, apply migrations in order, and create synthetic users. Never use the original production project.

## Presentation script

Recommended 60-second summary:

> HAUS is a Flutter hydration habit tracker. It turns a personalized daily target into reminders, records actual consumption, preserves history, and calculates streaks. I added an isolated local recruiter demo so reviewers can explore the core experience without credentials or production data. The authenticated backend uses Supabase RLS and transactional RPCs, while the repository documents the remaining device and live-environment validation boundaries.

## Handover boundaries

- Do not push or publish without owner authorization.
- Do not call the debug APK production-ready.
- Do not apply migrations to the original production backend.
- Resolve the actions in [KNOWN_LIMITATIONS.md](KNOWN_LIMITATIONS.md) before a public release.
