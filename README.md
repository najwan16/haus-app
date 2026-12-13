# HAUS - Hydration Habit Tracker

> A Flutter application that helps people build a consistent water-drinking habit through personalized schedules, progress tracking, evidence capture, history, and streaks.

[![Flutter QA](https://github.com/najwan16/haus-app/actions/workflows/flutter-qa.yml/badge.svg)](https://github.com/najwan16/haus-app/actions/workflows/flutter-qa.yml)

HAUS stands for **Habit Air Putih Untuk Hidup Sehat**. It turns a daily hydration goal into a practical routine: plan the schedule, receive reminders, record actual intake, review progress, and build a streak.

This repository is an independent HAUS application copy. It must not be connected to the original production Supabase project.

## Portfolio snapshot

| Area | Summary |
| --- | --- |
| Product | Hydration habit tracking for daily routines |
| Primary platform | Flutter Android and Flutter Web demo |
| Backend | Supabase Auth, PostgreSQL, RPC, Storage, and Realtime |
| Demo access | Explore Demo works locally without registration or backend credentials |
| Testing | 20 local tests passed; analyzer and Web release build passed |
| Current release | `1.0.0+1` pre-release/test artifact |

## Why I built HAUS

Many people know they should drink more water, but a daily intention is easy to forget. HAUS focuses on the habit loop instead of presenting a generic water counter:

1. Set a realistic daily target.
2. Break the target into a personal schedule.
3. Record actual consumption, including late intake.
4. See progress, history, and streak feedback.
5. Use a safe interactive demo when a backend account is not available.

## MVP scope

The MVP is the smallest useful version of HAUS:

- Daily hydration target.
- Recommended or manually configured drinking schedule.
- Time and volume configuration for each reminder.
- Water intake recording.
- Daily progress against the target.
- History of completed consumption.
- Streak calculation based on completed daily targets.
- Account/profile flow for the Supabase-backed application.
- Offline synthetic Explore Demo for recruiters and technical reviewers.

The project intentionally does not include leaderboards, points, communities, chatbots, or medical diagnosis/recommendation systems.

## Features that make HAUS interesting

### Personalized schedule instead of a generic counter

Users can start from a recommendation or create their own schedule. Each slot has its own time and volume, making the target actionable throughout the day.

### Actual intake is separate from the planned slot

The app preserves the difference between what was planned and what was actually consumed. Late consumption can still be recorded with the real time and volume rather than being forced into an inaccurate schedule value.

### Progress and streaks are based on daily target rules

The dashboard shows consumed volume, daily target, completion progress, and streak context. Domain calculations are covered by automated tests for dates, target snapshots, progress caps, and consecutive successful days.

### Evidence capture on supported native platforms

The authenticated native flow can attach photo/video evidence through the private Storage path. Evidence is treated as an attachment to an intake record, not as automatic proof of the volume consumed.

### Recruiter-friendly Demo Mode

Explore Demo opens without registration and uses synthetic in-memory data. A reviewer can explore the dashboard, schedule, history, progress, streak, local interactions, reset behavior, and exit behavior without touching production data.

## Product walkthrough

```text
Landing/Auth -> Explore Demo -> Dashboard
                              |-> Edit schedule
                              |-> Record demo intake
                              |-> Review history
                              |-> View streak/progress
                              |-> Reset or exit demo
```

## Screenshots

The committed screenshots below were captured from the local Flutter Web Demo Mode with synthetic data.

### Dashboard and daily progress

![HAUS demo dashboard](docs/screenshots/haus-dashboard.png)

### Schedule configuration

![HAUS hydration schedule](docs/screenshots/haus-schedule.png)

### Consumption history

![HAUS consumption history](docs/screenshots/haus-history.png)

### Screenshot slots for future portfolio captures

Add your own images to `docs/screenshots/` and replace the filenames below. Recommended captures:

<!-- IMAGE SLOT: Replace with an onboarding/auth screenshot. -->
> **Image placeholder:** add `docs/screenshots/01-auth-and-demo.png` here.

<!-- IMAGE SLOT: Replace with a profile or hydration target screenshot. -->
> **Image placeholder:** add `docs/screenshots/02-profile-target.png` here.

<!-- IMAGE SLOT: Replace with the intake/evidence recording screen. -->
> **Image placeholder:** add `docs/screenshots/03-intake-evidence.png` here.

<!-- IMAGE SLOT: Replace with the streak or achievement screen. -->
> **Image placeholder:** add `docs/screenshots/04-streak.png` here.

<!-- IMAGE SLOT: Replace with a responsive desktop layout capture. -->
> **Image placeholder:** add `docs/screenshots/05-responsive-web.png` here.

**Screenshot guidance:** use synthetic names and values, hide email addresses, crop out credentials, and do not include real user photos, videos, tokens, or private Supabase data.

## Demo access

From the repository root:

```powershell
flutter pub get
flutter run -d chrome
```

Select **Jelajahi Demo / Explore Demo** on the initial screen. Demo Mode requires no account and does not call Supabase, Storage, Realtime, or native notification services.

For an authenticated development build, use only an isolated Supabase project:

```powershell
flutter run -d chrome --dart-define-from-file=config/supabase.local.json
```

Never commit `config/supabase.local.json`, service-role keys, database passwords, signing keys, or private media.

## Technology stack

- Flutter 3.47.8 / Dart 3.13.7 in the verified local environment.
- Dart null safety, Material UI, and Provider state management.
- Supabase Auth, PostgreSQL, PostgREST, RPC, private Storage, and Realtime.
- `image_picker`, `video_player`, `flutter_local_notifications`, `timezone`, `share_plus`, and `shared_preferences`.
- Flutter Web for the browser-based recruiter demo.

## Architecture

The application keeps UI, orchestration, data access, and demo data separated:

```mermaid
flowchart LR
  UI["Flutter screens and widgets"] --> C["HausController"]
  C --> R["HausRepository"]
  R --> A["Supabase Auth"]
  R --> P["PostgreSQL with RLS"]
  R --> F["Authenticated RPCs"]
  R --> S["Private Storage"]
  R --> RT["Realtime"]
  C --> D["DemoDataSource"]
  D --> L["Synthetic in-memory state"]
```

See [ARCHITECTURE.md](docs/ARCHITECTURE.md), [BACKEND_ARCHITECTURE.md](docs/BACKEND_ARCHITECTURE.md), and [CODE_STRUCTURE.md](docs/CODE_STRUCTURE.md).

## Project structure

```text
lib/
  core/       constants and theme
  models/     domain models and calculations
  screens/    auth, profile, plan, dashboard, evidence, history
  services/   controller, repository, demo source, camera, notifications
  widgets/    reusable UI components
test/         unit, regression, demo, and widget tests
supabase/     migrations and synthetic seed
docs/         architecture, database, security, testing, and release notes
scripts/      safe local validation and build helpers
```

## Database and security

The schema includes profiles, hydration plans, reminder schedules, daily reminders, water intakes, evidence, and daily target snapshots. Row-Level Security and ownership-aware database operations are part of the authenticated boundary.

Migrations must be applied in order to a new isolated Supabase project:

1. [001_haus.sql](supabase/migrations/001_haus.sql)
2. [002_flexible_tracking_streak.sql](supabase/migrations/002_flexible_tracking_streak.sql)

Read [DATABASE.md](docs/DATABASE.md), [DATA_DICTIONARY.md](docs/DATA_DICTIONARY.md), [ERD.md](docs/ERD.md), and [SECURITY.md](docs/SECURITY.md) before configuring a backend.

## Installation and validation

```powershell
flutter pub get
dart format --output=none --set-exit-if-changed lib test
flutter analyze
flutter test
flutter build web --release
```

Latest verified local result: **20 tests passed, 0 failed, 0 skipped**; analyzer, Web release build, and static Supabase migration validation passed. Live RLS, Storage, RPC, Realtime, native camera, notification, and iOS distribution tests remain environment-dependent.

See [TESTING.md](docs/TESTING.md) and [TEST_RESULTS.md](docs/TEST_RESULTS.md).

## What I can present in a portfolio or interview

You can safely share the following project aspects:

- Problem framing: turning a hydration intention into a repeatable habit loop.
- MVP prioritization: target, schedule, intake, progress, history, and streak.
- Flutter architecture: screens, controller, repository, models, and reusable widgets.
- Backend design: Supabase Auth, PostgreSQL schema, RLS, RPC, Storage, and Realtime boundaries.
- Data integrity: constraints, duplicate prevention, target snapshots, local date handling, and streak rules.
- Demo Mode design: isolated synthetic data source with no production access.
- QA evidence: analyzer, unit/regression tests, widget acceptance, static migration validation, and Web build.
- Platform tradeoffs: native camera/notifications versus browser limitations.
- Security decisions: no service-role key in the client, ignored local configuration, private media policies, and synthetic test data.
- Release thinking: separate app identifiers, debug/pre-release labeling, artifact hashes, and documented limitations.

Avoid sharing:

- Supabase keys from private configuration files.
- Service-role keys, database passwords, signing keys, or keystores.
- Real email addresses, user records, photos, or videos.
- Unverified claims such as “production-ready”, “RLS fully tested”, or “live demo” unless you have evidence.

## Known limitations

- Live Supabase RLS, Storage, RPC, duplicate-prevention, and Realtime tests require an authorized isolated project and synthetic accounts.
- Android camera, permission, notification, and background behavior require a supported device.
- iOS builds and distribution require macOS/Xcode and Apple signing assets.
- The Android artifact is debug-signed and is not a production release.
- No verified live hosting URL or GitHub Release is claimed.
- No project license has been added without owner authorization.

See [KNOWN_LIMITATIONS.md](docs/KNOWN_LIMITATIONS.md), [WEB_DEPLOYMENT.md](docs/WEB_DEPLOYMENT.md), and [RELEASE_GUIDE.md](docs/RELEASE_GUIDE.md).

## Contribution and license

Read [CONTRIBUTING.md](CONTRIBUTING.md) before proposing changes. Contributions should preserve the hydration-tracking scope, use synthetic data, avoid production backend access, and include reproducible validation evidence.

Git history currently identifies `najwan16` as the repository author. Third-party packages retain their own licenses. No project `LICENSE` file is currently present, so the repository is not yet published under an explicit open-source license.

## Contact and repository

- Repository: [github.com/najwan16/haus-app](https://github.com/najwan16/haus-app)
- Suggested project description: `Flutter hydration habit tracker with Supabase backend and an isolated recruiter demo.`
- Suggested topics: `flutter`, `dart`, `supabase`, `postgresql`, `hydration-tracker`, `habit-tracker`, `flutter-web`, `mobile-app`, `demo-mode`
