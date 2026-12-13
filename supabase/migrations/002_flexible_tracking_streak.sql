-- HAUS: flexible intake logging and server-calculated daily target streaks.
-- Apply once, after 001_haus.sql, in the Supabase SQL Editor.

alter table public.daily_reminders
  add column if not exists daily_target_ml integer;

create table if not exists public.daily_hydration_targets (
  user_id uuid not null references auth.users(id) on delete cascade,
  day date not null,
  target_ml integer not null check (target_ml between 500 and 6000),
  created_at timestamptz not null default now(),
  primary key (user_id, day)
);
alter table public.daily_hydration_targets enable row level security;
drop policy if exists "haus_own_daily_targets_read" on public.daily_hydration_targets;
create policy "haus_own_daily_targets_read" on public.daily_hydration_targets
  for select to authenticated using (auth.uid()=user_id);

-- Backfill one target snapshot per date, preferring the most recently created plan
-- represented in that day's schedule rows.
insert into public.daily_hydration_targets(user_id,day,target_ml)
select distinct on (d.user_id,d.day) d.user_id,d.day,p.target_ml
from public.daily_reminders d
join public.reminder_schedules s on s.id=d.schedule_id
join public.hydration_plans p on p.id=s.plan_id
order by d.user_id,d.day,p.created_at desc
on conflict(user_id,day) do nothing;

-- Preserve each historical reminder's plan target where the source plan exists.
update public.daily_reminders d
set daily_target_ml = p.target_ml
from public.reminder_schedules s
join public.hydration_plans p on p.id = s.plan_id
where d.schedule_id = s.id and d.daily_target_ml is null;

-- Keep the original RPC signature available for any older installed client.
create or replace function public.complete_water_intake(
  p_daily_id uuid,
  p_path text,
  p_media_type text,
  p_actual_volume_ml integer,
  p_consumed_at timestamptz
)
returns void language plpgsql security definer
set search_path = public, pg_temp as $$
declare
  uid uuid := auth.uid();
  rec public.daily_reminders%rowtype;
  new_intake uuid;
begin
  if uid is null then raise exception 'Login diperlukan'; end if;
  if p_media_type not in ('photo','video') then raise exception 'Jenis bukti tidak valid'; end if;
  if p_actual_volume_ml not between 50 and 2000 then raise exception 'Jumlah air tidak valid'; end if;
  if p_consumed_at is null or p_consumed_at > now() + interval '5 minutes' then
    raise exception 'Waktu konsumsi tidak valid';
  end if;
  if p_path is null or left(p_path,length(uid::text)+1) <> uid::text||'/' then
    raise exception 'Lokasi bukti tidak sesuai akun';
  end if;
  select * into rec from public.daily_reminders
    where id=p_daily_id and user_id=uid for update;
  if not found then raise exception 'Jadwal tidak ditemukan'; end if;
  if rec.status='completed' then raise exception 'Jadwal sudah selesai'; end if;
  if not exists(select 1 from storage.objects
    where bucket_id='intake-evidence' and name=p_path and owner_id=uid::text) then
    raise exception 'File bukti belum tersimpan pada Storage';
  end if;
  update public.daily_reminders set status='completed', evidence_path=p_path,
    evidence_type=p_media_type, completed_at=now() where id=rec.id;
  insert into public.water_intakes(daily_reminder_id,user_id,volume_ml,consumed_at)
    values(rec.id,uid,p_actual_volume_ml,p_consumed_at) returning id into new_intake;
  insert into public.intake_evidence(intake_id,user_id,media_type,storage_path)
    values(new_intake,uid,p_media_type,p_path);
end; $$;

revoke all on function public.complete_water_intake(uuid,text,text,integer,timestamptz) from public;
grant execute on function public.complete_water_intake(uuid,text,text,integer,timestamptz) to authenticated;

-- Snapshot the target when today's reminders are first created. Existing
-- snapshots are never rewritten when users later change their target.
create or replace function public.ensure_daily_reminders(p_day date)
returns void language plpgsql security definer
set search_path = public, pg_temp as $$
declare uid uuid := auth.uid();
begin
  if uid is null then raise exception 'Login diperlukan'; end if;
  if p_day < current_date - 2 or p_day > current_date + 2 then
    raise exception 'Tanggal terlalu jauh';
  end if;
  insert into public.daily_hydration_targets(user_id,day,target_ml)
  select uid,p_day,p.target_ml from public.hydration_plans p
  where p.user_id=uid and p.is_active
  on conflict(user_id,day) do nothing;
  insert into public.daily_reminders(
    schedule_id,user_id,day,scheduled_time,volume_ml,daily_target_ml
  )
  select s.id,uid,p_day,s.scheduled_time,s.volume_ml,p.target_ml
  from public.reminder_schedules s
  join public.hydration_plans p on p.id=s.plan_id
  where p.user_id=uid and p.is_active and s.enabled
  on conflict(schedule_id,day) do nothing;
end; $$;

revoke all on function public.ensure_daily_reminders(date) from public;
grant execute on function public.ensure_daily_reminders(date) to authenticated;

-- Current streak is anchored at today when today's target is already met,
-- otherwise at the most recent consecutive successful calendar day.
create or replace function public.get_hydration_streak()
returns table(current_streak integer,longest_streak integer,today_ml integer,today_target_ml integer)
language sql stable security definer set search_path = public, pg_temp as $$
with daily as (
  select d.day,
    max(dt.target_ml)::integer as target_ml,
    coalesce(sum(i.volume_ml),0)::integer as consumed_ml
  from public.daily_reminders d
  left join public.water_intakes i on i.daily_reminder_id=d.id and i.user_id=d.user_id
  left join public.daily_hydration_targets dt on dt.user_id=d.user_id and dt.day=d.day
  where d.user_id=auth.uid()
  group by d.day
), success as (
  select day from daily where target_ml is not null and consumed_ml >= target_ml
), streak_rows as (
  select day,
    row_number() over (order by day desc) as rn,
    day + (row_number() over (order by day desc))::integer as grp
  from success
), runs as (
  select count(*)::integer as run_length, max(day) as end_day
  from streak_rows group by grp
), stats as (
  select coalesce(max(run_length),0)::integer as longest,
    coalesce(max(run_length) filter (where end_day=current_date),0)::integer as today_run,
    coalesce(max(run_length) filter (where end_day=current_date-1),0)::integer as yesterday_run
  from runs
), today as (
  select coalesce(consumed_ml,0)::integer as consumed,
    coalesce(target_ml,0)::integer as target from daily where day=current_date
)
select case when coalesce(t.consumed,0) >= coalesce(t.target,0) and coalesce(t.target,0)>0
  then st.today_run else st.yesterday_run end,
  st.longest,
  coalesce(t.consumed,0),
  coalesce(t.target,0)
from stats st left join today t on true;
$$;

revoke all on function public.get_hydration_streak() from public;
grant execute on function public.get_hydration_streak() to authenticated;
