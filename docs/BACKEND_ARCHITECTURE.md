# HAUS Backend Architecture

```text
Flutter client
  ├─ Supabase Auth: email/password session
  ├─ PostgREST: authenticated reads under RLS
  ├─ RPC: security-definer transactional writes/calculations
  ├─ Storage: private intake-evidence bucket
  └─ Realtime: daily_reminders stream filtered by user_id
        │
        ▼
Supabase PostgreSQL + Auth + Storage + Realtime
```

## Client boundary

- `HausController` coordinates authentication, stage transitions, retries, uploads, and refreshes.
- `HausRepository` is the only application data-access boundary for tables, RPCs, Realtime, and signed evidence URLs.
- `main.dart` initializes Supabase from compile-time `SUPABASE_URL` and `SUPABASE_ANON_KEY` values.
- Evidence upload is intentionally two-step: upload to private Storage, then call `complete_water_intake`; the RPC verifies the object exists and belongs to the authenticated user.

## Server operations

| Operation | Server behavior |
|---|---|
| `save_hydration_plan` | Validates mode, target, slot count/volume/time, target-sum equality, serializes same-user writes, deactivates old plan, inserts replacement plan/schedules |
| `ensure_daily_reminders` | Authenticates caller, restricts requested date to a small window, snapshots target in migration 002, inserts current active reminders idempotently |
| `complete_water_intake` (3 args) | Legacy-compatible completion using scheduled volume/time |
| `complete_water_intake` (5 args) | Validates actual volume/time, caller/path/object ownership, locks reminder, and atomically writes completion, intake, and evidence |
| `get_hydration_streak` | Computes daily consumed totals against stored daily targets |

## Realtime

The client subscribes to `daily_reminders` using the authenticated user ID and reloads the dashboard on updates. Publication setup is present in migration 001. Actual Realtime delivery and cross-account filtering require isolated-project integration tests and remain unverified.

## Failure boundaries

The client presents friendly auth/PostgREST/Storage/network errors. It treats a lost completion response as indeterminate, re-reads the server before retrying, and only removes an uploaded object after server state confirms no completion. This behavior is covered by code review but not by a live Storage/RPC test in PART 02.

