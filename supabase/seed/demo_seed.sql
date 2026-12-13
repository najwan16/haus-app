-- HAUS synthetic demo seed. Run only in an isolated demo/development project.
--
-- This script does not create an Auth user and never reads production data.
-- First create a synthetic Auth user with this exact email in the demo project:
--   haus.demo@example.invalid
-- Then run this file as a privileged database operator in that demo project.
-- It is repeatable for the same synthetic account and deterministic record IDs.

begin;

do $$
declare
  demo_user_id uuid;
  demo_plan_id constant uuid := '00000000-0000-0000-0000-000000000201';
  morning_id constant uuid := '00000000-0000-0000-0000-000000000211';
  midday_id constant uuid := '00000000-0000-0000-0000-000000000212';
  evening_id constant uuid := '00000000-0000-0000-0000-000000000213';
begin
  select id into demo_user_id
  from auth.users
  where email = 'haus.demo@example.invalid'
  limit 1;

  if demo_user_id is null then
    raise exception 'Create synthetic Auth user haus.demo@example.invalid first';
  end if;

  insert into public.profiles(user_id,name,weight_kg,activity_hours)
  values (demo_user_id,'Demo Haus',65,2)
  on conflict (user_id) do update set
    name = excluded.name,
    weight_kg = excluded.weight_kg,
    activity_hours = excluded.activity_hours;

  update public.hydration_plans
  set is_active = false
  where user_id = demo_user_id and id <> demo_plan_id;

  insert into public.hydration_plans(id,user_id,mode,target_ml,is_active)
  values (demo_plan_id,demo_user_id,'manual',1500,true)
  on conflict (id) do update set
    user_id = excluded.user_id,
    mode = excluded.mode,
    target_ml = excluded.target_ml,
    is_active = true;

  insert into public.reminder_schedules(id,plan_id,user_id,scheduled_time,volume_ml,enabled)
  values
    (morning_id,demo_plan_id,demo_user_id,'08:00',500,true),
    (midday_id,demo_plan_id,demo_user_id,'13:00',500,true),
    (evening_id,demo_plan_id,demo_user_id,'19:00',500,true)
  on conflict (id) do update set
    plan_id = excluded.plan_id,
    user_id = excluded.user_id,
    scheduled_time = excluded.scheduled_time,
    volume_ml = excluded.volume_ml,
    enabled = excluded.enabled;

  insert into public.daily_hydration_targets(user_id,day,target_ml)
  values (demo_user_id,current_date,1500)
  on conflict (user_id,day) do update set target_ml = excluded.target_ml;

  insert into public.daily_reminders(
    schedule_id,user_id,day,scheduled_time,volume_ml,daily_target_ml
  )
  values
    (morning_id,demo_user_id,current_date,'08:00',500,1500),
    (midday_id,demo_user_id,current_date,'13:00',500,1500),
    (evening_id,demo_user_id,current_date,'19:00',500,1500)
  on conflict (schedule_id,day) do update set
    user_id = excluded.user_id,
    scheduled_time = excluded.scheduled_time,
    volume_ml = excluded.volume_ml,
    daily_target_ml = excluded.daily_target_ml;
end $$;

commit;
