# HAUS Database

## Scope and safety

The database contract is defined by [001_haus.sql](../supabase/migrations/001_haus.sql) followed by [002_flexible_tracking_streak.sql](../supabase/migrations/002_flexible_tracking_streak.sql). These files are intended for a new isolated demo/development Supabase project. They were inspected locally but were not executed remotely in PART 02 because no authorized isolated project was provided.

Never run these migrations against the original production project. The app uses a publishable client key only; database safety depends on RLS, RPC ownership checks, and private Storage policies.

## Migration order

1. `001_haus.sql`: core tables, constraints, RLS read policies, plan/intake RPCs, private evidence bucket/policies, and Realtime publication.
2. `002_flexible_tracking_streak.sql`: daily target snapshots, flexible completion RPC overload, target-aware reminder creation, and streak RPC.

Migration 002 cannot initialize a fresh database by itself because it alters objects created by 001.

## Integrity review

- Primary keys: UUIDs on all entity tables; `profiles` uses `user_id` as its key.
- Foreign keys: user-owned rows reference `auth.users`; schedules reference plans; daily reminders reference schedules; intakes reference daily reminders; evidence references intakes.
- Duplicate prevention: one active plan per user, one schedule time per plan, one daily reminder per schedule/day, one intake per reminder, and one evidence record per intake.
- Checks: profile ranges, plan target range, schedule volume range, intake volume range, media type, status/completion consistency, and private bucket size/MIME restrictions.
- Indexes: user/day reminder lookup, user/time intake lookup, and the active-plan partial unique index.
- RPC transaction boundaries: plan replacement locks the authenticated user row; completion locks the daily reminder row and updates reminder/intake/evidence in one transaction.
- PART 02 improvement: plan RPC now rejects a declared target that differs from the sum of schedule volumes.

## Fresh-database validation

Local static validation confirms migration 002 references objects created by 001 and that the application RPC/table names match the migration contract. Run `powershell -NoProfile -File scripts/test_supabase.ps1 -Mode static` for the repeatable local check. Supabase CLI, PostgreSQL client, Docker, and an authorized isolated project were unavailable, so actual SQL execution, migration replay, and database introspection are `BLOCKED` rather than claimed successful.

For an authorized isolated demo project, configure `config/supabase.local.json`, create two synthetic users and profiles, then run `powershell -NoProfile -File scripts/test_supabase.ps1 -Mode live` with `HAUS_TEST_EMAIL_A`, `HAUS_TEST_PASSWORD_A`, `HAUS_TEST_EMAIL_B`, and `HAUS_TEST_PASSWORD_B`. The live smoke test verifies authentication, owner reads, cross-user read isolation, and cross-user profile writes. It never prints credentials or tokens and must not be pointed at production.

## Synthetic seed

[demo_seed.sql](../supabase/seed/demo_seed.sql) is repeatable and uses only the synthetic `haus.demo@example.invalid` account. It does not create Auth credentials or copy production data. Create that synthetic user in the isolated project first, then run the seed as an authorized database operator.

