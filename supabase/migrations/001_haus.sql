-- HAUS schema. Run in a NEW Supabase project using SQL Editor.
create extension if not exists pgcrypto;

create table if not exists public.profiles (
 user_id uuid primary key references auth.users(id) on delete cascade,
 name text not null check (length(trim(name)) between 1 and 120),
 weight_kg numeric(6,2) not null check(weight_kg between 20 and 350),
 activity_hours numeric(4,1) not null check(activity_hours between 0 and 24),
 updated_at timestamptz not null default now()
);
create table if not exists public.hydration_plans (
 id uuid primary key default gen_random_uuid(), user_id uuid not null references auth.users(id) on delete cascade,
 mode text not null check(mode in ('recommended','manual')),
 target_ml integer not null check(target_ml between 500 and 6000),
 is_active boolean not null default true, created_at timestamptz not null default now()
);
create unique index if not exists idx_haus_one_active_plan on public.hydration_plans(user_id) where is_active;
create table if not exists public.reminder_schedules (
 id uuid primary key default gen_random_uuid(), plan_id uuid not null references public.hydration_plans(id) on delete cascade,
 user_id uuid not null references auth.users(id) on delete cascade,
 scheduled_time time not null, volume_ml integer not null check(volume_ml between 50 and 2000),
 enabled boolean not null default true, unique(plan_id, scheduled_time)
);
create table if not exists public.daily_reminders (
 id uuid primary key default gen_random_uuid(), schedule_id uuid not null references public.reminder_schedules(id),
 user_id uuid not null references auth.users(id) on delete cascade,
 day date not null, scheduled_time time not null,
 volume_ml integer not null check(volume_ml between 50 and 2000),
 status text not null default 'pending' check(status in ('pending','completed')),
 evidence_path text, evidence_type text check(evidence_type in ('photo','video')),
 completed_at timestamptz, unique(schedule_id,day),
 constraint haus_completion_consistency check ((status='pending' and completed_at is null and evidence_path is null)
   or (status='completed' and completed_at is not null and evidence_path is not null and evidence_type is not null))
);
create table if not exists public.water_intakes (
 id uuid primary key default gen_random_uuid(),
 daily_reminder_id uuid not null unique references public.daily_reminders(id) on delete cascade,
 user_id uuid not null references auth.users(id) on delete cascade,
 volume_ml integer not null check(volume_ml between 50 and 2000),
 consumed_at timestamptz not null default now()
);
create table if not exists public.intake_evidence (
 id uuid primary key default gen_random_uuid(),
 intake_id uuid not null unique references public.water_intakes(id) on delete cascade,
 user_id uuid not null references auth.users(id) on delete cascade,
 media_type text not null check(media_type in ('photo','video')),
 storage_path text not null unique,
 uploaded_at timestamptz not null default now()
);
create index if not exists idx_haus_daily_user_day on public.daily_reminders(user_id,day);
create index if not exists idx_haus_intakes_user_time on public.water_intakes(user_id,consumed_at desc);

alter table public.profiles enable row level security;
alter table public.hydration_plans enable row level security;
alter table public.reminder_schedules enable row level security;
alter table public.daily_reminders enable row level security;
alter table public.water_intakes enable row level security;
alter table public.intake_evidence enable row level security;

drop policy if exists "own_profiles_select" on public.profiles;
create policy "own_profiles_select" on public.profiles for select to authenticated using (auth.uid()=user_id);
drop policy if exists "own_profiles_write" on public.profiles;
create policy "own_profiles_write" on public.profiles for insert to authenticated with check (auth.uid()=user_id);
drop policy if exists "own_profiles_update" on public.profiles;
create policy "own_profiles_update" on public.profiles for update to authenticated using(auth.uid()=user_id) with check(auth.uid()=user_id);

drop policy if exists "own_plans_read" on public.hydration_plans;
create policy "own_plans_read" on public.hydration_plans for select to authenticated using (auth.uid()=user_id);
drop policy if exists "own_schedules_read" on public.reminder_schedules;
create policy "own_schedules_read" on public.reminder_schedules for select to authenticated using (auth.uid()=user_id);
drop policy if exists "own_daily_read" on public.daily_reminders;
create policy "own_daily_read" on public.daily_reminders for select to authenticated using (auth.uid()=user_id);
drop policy if exists "own_intakes_read" on public.water_intakes;
create policy "own_intakes_read" on public.water_intakes for select to authenticated using (auth.uid()=user_id);
drop policy if exists "own_evidence_read" on public.intake_evidence;
create policy "own_evidence_read" on public.intake_evidence for select to authenticated using (auth.uid()=user_id);

-- Atomic plan replacement, keeps old plans and completed history intact.
create or replace function public.save_hydration_plan(p_mode text,p_target_ml integer,p_slots jsonb)
returns uuid language plpgsql security definer set search_path = public, pg_temp as $$
declare uid uuid := auth.uid(); plan_id uuid; slot jsonb; n integer := 0; sum_ml integer := 0;
begin
 if uid is null then raise exception 'Login diperlukan'; end if;
 if p_mode not in ('recommended','manual') or p_target_ml not between 500 and 6000
   then raise exception 'Rencana tidak valid'; end if;
 if jsonb_typeof(p_slots) <> 'array' or jsonb_array_length(p_slots) not between 1 and 12
   then raise exception 'Jadwal harus 1 sampai 12'; end if;
 for slot in select * from jsonb_array_elements(p_slots) loop
   if not (slot ? 'time' and slot ? 'volume_ml') then raise exception 'Format jadwal salah'; end if;
   if (slot->>'volume_ml')::integer not between 50 and 2000 then raise exception 'Volume tidak valid'; end if;
   perform (slot->>'time')::time;
   n := n + 1; sum_ml := sum_ml + (slot->>'volume_ml')::integer;
 end loop;
 if sum_ml > 12000 then raise exception 'Total jadwal terlalu tinggi'; end if;
 if sum_ml <> p_target_ml then
   raise exception 'Total jadwal harus sama dengan target harian';
 end if;
 -- Serialize concurrent plan writes from same account.
 perform 1 from auth.users where id=uid for update;
 update public.hydration_plans set is_active=false where user_id=uid and is_active;
 insert into public.hydration_plans(user_id,mode,target_ml) values(uid,p_mode,p_target_ml) returning id into plan_id;
 for slot in select * from jsonb_array_elements(p_slots) loop
   insert into public.reminder_schedules(plan_id,user_id,scheduled_time,volume_ml)
   values(plan_id,uid,(slot->>'time')::time,(slot->>'volume_ml')::integer);
 end loop;
 return plan_id;
end; $$;

-- Date is interpreted as the calendar date from the user's device.
create or replace function public.ensure_daily_reminders(p_day date)
returns void language plpgsql security definer set search_path = public, pg_temp as $$
declare uid uuid := auth.uid();
begin
 if uid is null then raise exception 'Login diperlukan'; end if;
 if p_day < current_date - 2 or p_day > current_date + 2 then
   raise exception 'Tanggal terlalu jauh'; end if;
 insert into public.daily_reminders(schedule_id,user_id,day,scheduled_time,volume_ml)
 select s.id,uid,p_day,s.scheduled_time,s.volume_ml
 from public.reminder_schedules s join public.hydration_plans p on p.id=s.plan_id
 where p.user_id=uid and p.is_active and s.enabled
 on conflict(schedule_id,day) do nothing;
end; $$;

-- A completed reminder can only be completed once, through this transaction.
create or replace function public.complete_water_intake(p_daily_id uuid,p_path text,p_media_type text)
returns void language plpgsql security definer set search_path = public, pg_temp as $$
declare uid uuid := auth.uid(); rec public.daily_reminders%rowtype; new_intake uuid;
begin
 if uid is null then raise exception 'Login diperlukan'; end if;
 if p_media_type not in ('photo','video') then raise exception 'Jenis bukti tidak valid'; end if;
 if p_path is null or left(p_path,length(uid::text)+1) <> uid::text||'/' then
   raise exception 'Lokasi bukti tidak sesuai akun'; end if;
 select * into rec from public.daily_reminders where id=p_daily_id and user_id=uid for update;
 if not found then raise exception 'Jadwal tidak ditemukan'; end if;
 if rec.status='completed' then raise exception 'Jadwal sudah selesai'; end if;
 if not exists(select 1 from storage.objects where bucket_id='intake-evidence' and name=p_path and owner_id=uid::text)
   then raise exception 'File bukti belum tersimpan pada Storage'; end if;
 update public.daily_reminders set status='completed', evidence_path=p_path,
   evidence_type=p_media_type,completed_at=now() where id=rec.id;
 insert into public.water_intakes(daily_reminder_id,user_id,volume_ml)
 values(rec.id,uid,rec.volume_ml) returning id into new_intake;
 insert into public.intake_evidence(intake_id,user_id,media_type,storage_path)
 values(new_intake,uid,p_media_type,p_path);
end; $$;
revoke all on function public.save_hydration_plan(text,integer,jsonb) from public;
revoke all on function public.ensure_daily_reminders(date) from public;
revoke all on function public.complete_water_intake(uuid,text,text) from public;
grant execute on function public.save_hydration_plan(text,integer,jsonb) to authenticated;
grant execute on function public.ensure_daily_reminders(date) to authenticated;
grant execute on function public.complete_water_intake(uuid,text,text) to authenticated;

insert into storage.buckets(id,name,public,file_size_limit,allowed_mime_types)
values('intake-evidence','intake-evidence',false,20971520,array['image/jpeg','video/mp4'])
on conflict(id) do update set public=false,file_size_limit=20971520,
 allowed_mime_types=array['image/jpeg','video/mp4'];
drop policy if exists "haus_own_media_read" on storage.objects;
create policy "haus_own_media_read" on storage.objects for select to authenticated
 using(bucket_id='intake-evidence' and (storage.foldername(name))[1]=auth.uid()::text);
drop policy if exists "haus_own_media_upload" on storage.objects;
create policy "haus_own_media_upload" on storage.objects for insert to authenticated
 with check(bucket_id='intake-evidence' and (storage.foldername(name))[1]=auth.uid()::text);
drop policy if exists "haus_own_media_delete" on storage.objects;
create policy "haus_own_media_delete" on storage.objects for delete to authenticated
 using(bucket_id='intake-evidence' and (storage.foldername(name))[1]=auth.uid()::text
   and not exists(select 1 from public.intake_evidence where storage_path=name));

-- Enable Realtime for daily checklists. Publication might already contain this table.
do $$ begin
 alter publication supabase_realtime add table public.daily_reminders;
exception when duplicate_object then null; end $$;
