# HAUS Entity Relationship Diagram

```mermaid
erDiagram
    AUTH_USERS ||--|| PROFILES : owns
    AUTH_USERS ||--o{ HYDRATION_PLANS : creates
    HYDRATION_PLANS ||--o{ REMINDER_SCHEDULES : contains
    AUTH_USERS ||--o{ REMINDER_SCHEDULES : owns
    REMINDER_SCHEDULES ||--o{ DAILY_REMINDERS : snapshots
    AUTH_USERS ||--o{ DAILY_REMINDERS : owns
    DAILY_REMINDERS ||--o| WATER_INTAKES : records
    AUTH_USERS ||--o{ WATER_INTAKES : owns
    WATER_INTAKES ||--o| INTAKE_EVIDENCE : documents
    AUTH_USERS ||--o{ INTAKE_EVIDENCE : owns
    AUTH_USERS ||--o{ DAILY_HYDRATION_TARGETS : snapshots

    PROFILES {
        uuid user_id PK
        text name
        numeric weight_kg
        numeric activity_hours
        timestamptz updated_at
    }
    HYDRATION_PLANS {
        uuid id PK
        uuid user_id FK
        text mode
        integer target_ml
        boolean is_active
    }
    REMINDER_SCHEDULES {
        uuid id PK
        uuid plan_id FK
        uuid user_id FK
        time scheduled_time
        integer volume_ml
        boolean enabled
    }
    DAILY_REMINDERS {
        uuid id PK
        uuid schedule_id FK
        uuid user_id FK
        date day
        integer daily_target_ml
        text status
    }
    WATER_INTAKES {
        uuid id PK
        uuid daily_reminder_id FK
        uuid user_id FK
        integer volume_ml
        timestamptz consumed_at
    }
    INTAKE_EVIDENCE {
        uuid id PK
        uuid intake_id FK
        uuid user_id FK
        text media_type
        text storage_path
    }
    DAILY_HYDRATION_TARGETS {
        uuid user_id PK
        date day PK
        integer target_ml
    }
```

`AUTH_USERS` and `STORAGE_OBJECTS` are Supabase-managed relations. The evidence bucket is `intake-evidence`; its object path begins with the owning Auth user ID but is not a relational table in the application schema.
