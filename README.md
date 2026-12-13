# HAUS - Hydration Habit Tracker

HAUS (*Habit Air Putih Untuk Hidup Sehat*) is an existing Flutter application for building consistent hydration habits through personalized plans, reminders, intake tracking, evidence capture, history, and streaks.

> This repository is an independent HAUS application copy. It must not be connected to the original production Supabase project.

## Overview

HAUS addresses a simple habit problem: people often know they should drink more water but do not have a practical, trackable routine. The app turns a daily hydration target into scheduled reminders and records actual consumption against the plan.

### Implemented capabilities

- Email/password authentication through Supabase Auth.
- Profile creation and editing.
- Recommended and manual hydration plans.
- Configurable schedule times and volumes.
- Daily progress and target snapshots.
- Flexible late intake recording with actual volume/time.
- Camera-based photo/video evidence on supported native platforms.
- History, streak calculation, Realtime refresh, and local notifications on supported native platforms.
- Isolated local Explore Demo with synthetic data, local schedule/intake updates, reset, and exit behavior.

The product intentionally does not include leaderboards, points, communities, chatbots, or medical diagnosis/recommendation features.

## Screenshots and demo

The screenshots below were captured locally from the Flutter Web Demo Mode using synthetic data. They show the actual authentication entry point, dashboard, schedule editor, and history screen; no production account, private media, or personal data is included.

### Demo dashboard

![HAUS demo dashboard](docs/screenshots/haus-dashboard.png)

### Hydration schedule

![HAUS hydration schedule](docs/screenshots/haus-schedule.png)

### Consumption history

![HAUS consumption history](docs/screenshots/haus-history.png)

The local Demo Mode is the reproducible reviewer path:

1. Install Flutter and clone this repository.
2. Run `flutter pub get`.
3. Run `flutter run -d chrome` or `flutter run` on an Android device.
4. Select **Jelajahi Demo / Explore Demo** on the initial screen.

See [Demo Mode](docs/DEMO_MODE.md) and [Web Deployment](docs/WEB_DEPLOYMENT.md).

## Technology stack

- Flutter 3.47.8 / Dart 3.13.7 (tested environment).
- Material UI with Provider for controller state.
- Supabase Auth, PostgreSQL, PostgREST, RPC, private Storage, and Realtime.
- `image_picker`, `video_player`, local notifications, `timezone`, `share_plus`, and `shared_preferences`.
- Flutter Web for a browser demo; Android/iOS native capabilities remain platform-dependent.

## Architecture

The Flutter client is organized into screens, reusable widgets, models, and services. `HausController` coordinates application state and lifecycle; `HausRepository` is the authenticated data-access boundary; `DemoDataSource` is a separate in-memory synthetic source used only by Explore Demo.

<!-- mermaid-checked: no \n, no em-dash/en-dash, no {} in labels, subgraphs are id["label"], arrows are -->|"label"|, all subgraphs closed by end, ids unique -->
```mermaid
flowchart LR
  UI["Flutter screens and widgets"] --> C["HausController"]
  C --> R["HausRepository"]
  R --> A["Supabase Auth"]
  R --> P["PostgREST with RLS"]
  R --> F["Authenticated RPCs"]
  R --> S["Private Storage"]
  R --> RT["Realtime"]
  C --> D["DemoDataSource"]
  D --> L["In-memory synthetic state"]
```

Full diagrams and boundaries are in [ARCHITECTURE.md](docs/ARCHITECTURE.md) and [BACKEND_ARCHITECTURE.md](docs/BACKEND_ARCHITECTURE.md).

## Database architecture

Migrations must be applied in order to a **new isolated** Supabase project:

1. [001_haus.sql](supabase/migrations/001_haus.sql)
2. [002_flexible_tracking_streak.sql](supabase/migrations/002_flexible_tracking_streak.sql)

The schema contains profiles, hydration plans, reminder schedules, daily reminders, water intakes, evidence, and daily target snapshots. RLS and ownership checks are part of the security boundary. See [DATABASE.md](docs/DATABASE.md), [DATA_DICTIONARY.md](docs/DATA_DICTIONARY.md), and [ERD.md](docs/ERD.md).

## Project structure

```text
lib/
  core/       constants and theme
  models/     domain parsing and calculations
  screens/    authentication, profile, plan, dashboard, evidence, history
  services/   controller, repository, demo source, camera and notifications
  widgets/    reusable UI components
test/         unit, regression, demo, and widget tests
supabase/     migrations and synthetic seed
docs/         audit, architecture, security, testing, and release notes
scripts/      safe local validation/build helpers
```

See [CODE_STRUCTURE.md](docs/CODE_STRUCTURE.md).

## Requirements and installation

Install Flutter 3.47 or newer within the tested SDK range, Dart from the Flutter SDK, Android SDK for Android builds, and Java compatible with the Flutter Android toolchain. iOS builds require macOS/Xcode.

```powershell
flutter pub get
flutter analyze
flutter test
```

### Local configuration

Explore Demo requires no Supabase configuration. For authenticated development, copy [config/supabase.example.json](config/supabase.example.json) to `config/supabase.local.json` and fill it with an isolated project's URL and publishable/anon key. The local file is ignored by Git.

Never put a service-role key, database password, signing key, or private media in the client or repository.

### Supabase setup

Use only an authorized isolated demo/development project. Apply the migrations in order, create synthetic users, and optionally use [demo_seed.sql](supabase/seed/demo_seed.sql). The local static validator is:

```powershell
powershell -NoProfile -File scripts/validate_supabase.ps1
powershell -NoProfile -File scripts/test_supabase.ps1 -Mode static
```

Live validation requires explicit authorization and synthetic accounts; it was not completed in this environment. Details are in [DATABASE.md](docs/DATABASE.md) and [SECURITY.md](docs/SECURITY.md).

## Running the application

### Android

```powershell
flutter run -d <device-id>
flutter build apk --debug --dart-define-from-file=config/supabase.local.json
```

Camera, Storage, and notification behavior require a supported configured device. The debug APK is not a release-signing artifact.

### Web

```powershell
flutter run -d chrome
flutter build web --release
```

The no-define web build opens the isolated Demo Mode. Browser refresh fallback and static hosting guidance are in [WEB_DEPLOYMENT.md](docs/WEB_DEPLOYMENT.md). Native notifications, camera parity, and background behavior are limited on Web.

## Testing

```powershell
flutter pub get
dart format --output=none --set-exit-if-changed lib test
flutter analyze
flutter test
flutter build web --release
```

Actual latest local result: **20 tests passed, 0 failed, 0 skipped**; analyzer and Web release build passed. Static Supabase validation passed. Live backend security, native device, and authenticated browser testing are blocked by unavailable authorized environments. See [TEST_RESULTS.md](docs/TEST_RESULTS.md) and [TESTING.md](docs/TESTING.md).

GitHub Actions runs the credential-free checks in [flutter-qa.yml](.github/workflows/flutter-qa.yml).

## Security and privacy

- Demo Mode uses only synthetic in-memory data and never accesses Supabase.
- Authenticated data is protected by Supabase Auth, RLS, ownership-aware RPCs, and private Storage policies.
- Media is not treated as automatic proof of consumed volume.
- Local configuration, keys, and build artifacts are ignored where appropriate.
- Do not submit real user data or credentials to tests, issues, screenshots, or pull requests.

Read [SECURITY.md](docs/SECURITY.md) before configuring a backend.

## Known limitations

Live Supabase RLS/Storage/RPC/Realtime tests, Android camera/notification tests, iOS builds, authenticated browser journeys, release signing, and live hosting have not been verified in the current environment. Dependency upgrades are intentionally deferred; `flutter pub get` reports 37 newer incompatible versions. See [KNOWN_ISSUES.md](docs/KNOWN_ISSUES.md).

## Contributing

Read [CONTRIBUTING.md](CONTRIBUTING.md). Contributions should preserve the hydration-tracking scope, avoid production backend access, use synthetic data, and include reproducible test evidence.

## Attribution and license

Git history currently identifies `najwan16` as the repository author. Existing third-party package attributions remain governed by their package licenses.

No project `LICENSE` file is currently present. The project is therefore **not yet published under an explicit open-source license**. Do not add or assume a license without owner authorization. Suitable options to review with the owner include MIT (permissive reuse) or Apache-2.0 (permissive use with explicit patent terms).
