# HAUS Security Review — PART 02

## Verified from source

- Local Supabase configuration is ignored by Git; only placeholder values are committed in [supabase.example.json](../config/supabase.example.json).
- The client expects a publishable/anon key and does not contain a service-role key.
- Public RPC execution is revoked and authenticated execution is granted explicitly.
- Public tables have RLS enabled.
- User-owned reads require `auth.uid() = user_id`.
- Security-definer RPCs set `search_path` to `public, pg_temp`, validate caller identity, validate ownership, and apply row locks where mutation occurs.
- Evidence Storage is private, user-prefixed, restricted to image/jpeg and video/mp4, and limited to 20 MiB.
- Storage deletion is restricted when evidence is not referenced by an intake record.
- Repository history contains no tracked local config, service-role marker, JWT-looking secret, or private-key match from the performed history scan.

## Authorization matrix

| Resource | Direct client policy | Write path |
|---|---|---|
| `profiles` | Authenticated owner select/insert/update | Direct upsert under owner RLS |
| `hydration_plans` | Authenticated owner select | `save_hydration_plan` RPC |
| `reminder_schedules` | Authenticated owner select | `save_hydration_plan` RPC |
| `daily_reminders` | Authenticated owner select | `ensure_daily_reminders` and completion RPCs |
| `water_intakes` | Authenticated owner select | Completion RPC |
| `intake_evidence` | Authenticated owner select | Completion RPC |
| `daily_hydration_targets` | Authenticated owner select | Target snapshot RPC / privileged demo seed |
| `storage.objects` evidence bucket | Authenticated owner path read/upload/delete rules | Client upload then completion RPC |

## Remaining security verification

The repeatable local check is `powershell -NoProfile -File scripts/test_supabase.ps1 -Mode static`; it validates migration/seed markers without network access. Live verification is still blocked because there is no authorized isolated Supabase project, SQL client, or Supabase CLI in this environment. When a demo project is authorized, run `powershell -NoProfile -File scripts/test_supabase.ps1 -Mode live` with two synthetic accounts. The following must be tested before a public demo:

1. Two synthetic users cannot read, update, complete, or delete each other’s records/media.
2. Anonymous users cannot read tables, execute RPCs, or access evidence URLs.
3. Duplicate completion and duplicate plan writes preserve constraints/transaction behavior.
4. Signed URLs expire and do not expose unrelated objects.
5. Auth redirect URLs and email confirmation settings are restricted to demo origins.

No remote credentials were rotated or modified.

## Public repository checklist

Before publishing this repository, re-run the credential scan, confirm that local configuration and build outputs are ignored, remove any real media from screenshots, and verify that the target Supabase project is isolated from production. Do not add a project license or publish a live URL without owner authorization and evidence.

