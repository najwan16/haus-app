# HAUS API and Service Reference

## Client services

| Component | Responsibility |
|---|---|
| `HausController` | Auth/session stage, profile/plan saves, loading/error state, completion orchestration, Demo Mode switching |
| `HausRepository` | Supabase table reads, RPC calls, Storage upload/signed URLs, Realtime subscription |
| `DemoDataSource` | Local synthetic profile, schedule, intake, history, streak, reset |
| `HausNotifications` | Native local notification initialization and schedule/cancel behavior |
| `CameraRecovery` | Recovery of interrupted native camera capture |

## Supabase RPC contract

| RPC | Arguments | Purpose |
|---|---|---|
| `save_hydration_plan` | `p_mode text`, `p_target_ml integer`, `p_slots jsonb` | Validates and atomically replaces the active plan |
| `ensure_daily_reminders` | `p_day date` | Creates idempotent reminders for the active plan in a small date window |
| `complete_water_intake` | Legacy 3-argument and flexible 5-argument overloads | Locks a reminder and writes completion/intake/evidence after ownership checks |
| `get_hydration_streak` | `p_until date` in migration 002 | Calculates target-aware streak data |

All RPCs require authenticated execution and are defined in [001_haus.sql](../supabase/migrations/001_haus.sql) and [002_flexible_tracking_streak.sql](../supabase/migrations/002_flexible_tracking_streak.sql). Verify the isolated target before applying migrations.

## Storage contract

- Bucket: `intake-evidence`.
- Visibility: private.
- Allowed media: `image/jpeg`, `video/mp4`.
- Maximum object size: 20 MiB.
- Path prefix: authenticated user ID.

This is a source-level contract; live Storage policy verification remains blocked. See [SECURITY.md](SECURITY.md).
