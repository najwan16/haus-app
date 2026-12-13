# HAUS Data Dictionary

| Table | Key fields | Relationships / purpose |
|---|---|---|
| `profiles` | `user_id`, `name`, `weight_kg`, `activity_hours`, `updated_at` | One profile per `auth.users` record; user preferences used for plan setup |
| `hydration_plans` | `id`, `user_id`, `mode`, `target_ml`, `is_active`, `created_at` | User plans; partial unique index allows one active plan per user |
| `reminder_schedules` | `id`, `plan_id`, `user_id`, `scheduled_time`, `volume_ml`, `enabled` | Repeating slots belonging to a plan; unique by plan/time |
| `daily_reminders` | `id`, `schedule_id`, `user_id`, `day`, `scheduled_time`, `volume_ml`, `daily_target_ml`, `status`, evidence fields | Date-specific reminder snapshot; unique by schedule/day |
| `water_intakes` | `id`, `daily_reminder_id`, `user_id`, `volume_ml`, `consumed_at` | Actual recorded amount/time; one intake per daily reminder |
| `intake_evidence` | `id`, `intake_id`, `user_id`, `media_type`, `storage_path`, `uploaded_at` | Evidence metadata; one record per intake and unique Storage path |
| `daily_hydration_targets` | `user_id`, `day`, `target_ml`, `created_at` | Historical daily target snapshot used by streak calculation |

## Enumerations and rules

- `hydration_plans.mode`: `recommended` or `manual`.
- `daily_reminders.status`: `pending` or `completed`.
- Evidence media: `photo` or `video`.
- Profile weight: 20–350 kg; activity: 0–24 hours.
- Daily target: 500–6,000 ml.
- Schedule/intake volume: 50–2,000 ml.
- Evidence: JPEG or MP4, maximum 20 MiB.

## ERD

See [ERD.md](ERD.md) for the schema relationship diagram derived from migrations 001 and 002.

