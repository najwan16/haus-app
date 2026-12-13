# HAUS Code Structure — PART 01

## Architectural shape

HAUS keeps a deliberately small Flutter architecture:

```text
lib/main.dart
  └── HausController (ChangeNotifier / application state)
        ├── HausRepository (Supabase data boundary)
        ├── HausNotifications (local notification boundary)
        └── Screens (user interaction and presentation)
              └── Widgets + Theme + Models
```

The existing architecture was retained because it is understandable, already covered by tests, and changing state management or navigation would create unnecessary behavioral risk.

## Responsibilities

| Area | Location | Responsibility |
|---|---|---|
| Application bootstrap | `lib/main.dart` | Initialize Flutter/Supabase, show startup configuration errors, provide `HausController`, select top-level stages |
| Shared configuration | `lib/core/app_constants.dart` | Centralize product limits, notification timing, evidence bucket, and recovery keys |
| Theme | `lib/core/theme.dart` | HAUS colors and Material theme |
| Domain models | `lib/models/haus_models.dart` | `WaterSlot`, `WaterEvent`, `DaySummary`, date/schedule calculations, backend row parsing |
| Screens | `lib/screens/` | Compose UI, collect user input, handle navigation, present loading/error/empty/success states |
| Shared widgets | `lib/widgets/ui_bits.dart` | Reusable page padding, panels, headers, logo, and notices |
| Application state | `lib/services/haus_controller.dart` | Auth transitions, stage transitions, orchestration of repository/notification/media operations, user-facing errors |
| Data access | `lib/services/haus_repository.dart` | Supabase table queries, RPC calls, Realtime stream, signed evidence URLs |
| Notifications | `lib/services/notification_service.dart` | Timezone setup, permissions, scheduling, cancellation, notification tap payloads |
| Camera recovery | `lib/services/camera_recovery.dart` | Persist and recover interrupted camera capture metadata |

## Screen responsibilities

- `AuthScreen`: sign-in/sign-up input and authentication actions.
- `ProfileScreen`: first-time and profile editing input.
- `PlanScreen`: recommended/manual hydration schedule creation and editing.
- `HomeScreen`: today’s progress, due/next reminders, navigation, lifecycle refresh, and recovery entry point.
- `EvidenceScreen`: camera-only capture, media preview, intake volume/time validation, and submit.
- `HistoryScreen`: date selection and historical intake presentation.
- `AchievementScreen`: achievement card rendering, optional image selection, and sharing.

## PART 01 improvements

1. Added `HausLimits` and `HausStorage` to remove repeated operational constants and storage keys from screens/services.
2. Replaced repository authentication force-unwrapping with an explicit `StateError` when an authenticated user is required.
3. Replaced nullable schedule-ID force-unwrapping with `whereType<String>()` filtering.
4. Hardened required Supabase row parsing with explicit `FormatException` messages for missing IDs, status, time, and numeric fields.
5. Reused shared limits for evidence size, video duration, intake validation, notification scheduling, home refresh, plan validation, and signed URL lifetime.
6. Reordered evidence imports and formatted all Dart source/tests consistently.
7. Replaced raw camera exception text shown to users with a safe actionable message; internal implementation details are not exposed in that UI path.

## Deliberate non-changes

- `HausController` remains the orchestration boundary; it was not split into multiple state managers without runtime tests proving the seams.
- Supabase schemas, RPC signatures, RLS policies, feature scope, and navigation behavior were not changed.
- No dependency was upgraded because current constraints resolve, tests pass, and upgrades require a separate compatibility decision.
- No production backend, credentials, Git remote, signing key, or generated build output was added to version control.

## Maintainability guidance

- Add new product limits to `lib/core/app_constants.dart` rather than duplicating literals.
- Keep Supabase table/RPC access in `HausRepository`.
- Keep cross-screen state transitions in `HausController`.
- Keep widgets focused on rendering and user input; move backend calls into the controller/repository path.
- Preserve explicit test coverage for date boundaries, plan replacement, actual intake values, and malformed backend data.

