$ErrorActionPreference = 'Stop'

$root = Split-Path -Parent $PSScriptRoot
$first = Join-Path $root 'supabase/migrations/001_haus.sql'
$second = Join-Path $root 'supabase/migrations/002_flexible_tracking_streak.sql'
$seed = Join-Path $root 'supabase/seed/demo_seed.sql'

foreach ($path in @($first, $second, $seed)) {
  if (!(Test-Path -LiteralPath $path)) { throw "Required backend file is missing: $path" }
}

$sql1 = Get-Content -Raw -LiteralPath $first
$sql2 = Get-Content -Raw -LiteralPath $second
$seedSql = Get-Content -Raw -LiteralPath $seed

$requiredFirst = @(
  'create table if not exists public.profiles',
  'alter table public.profiles enable row level security',
  'create or replace function public.save_hydration_plan',
  'create or replace function public.ensure_daily_reminders',
  'create or replace function public.complete_water_intake',
  'create policy "haus_own_media_upload"',
  'alter publication supabase_realtime add table public.daily_reminders',
  'if sum_ml <> p_target_ml'
)
$requiredSecond = @(
  'alter table public.daily_reminders',
  'create table if not exists public.daily_hydration_targets',
  'create or replace function public.get_hydration_streak',
  'create or replace function public.complete_water_intake'
)
$requiredSeed = @('haus.demo@example.invalid', 'on conflict (user_id) do update', 'current_date')

foreach ($needle in $requiredFirst) { if ($sql1 -notlike "*$needle*") { throw "001_haus.sql missing: $needle" } }
foreach ($needle in $requiredSecond) { if ($sql2 -notlike "*$needle*") { throw "002_flexible_tracking_streak.sql missing: $needle" } }
foreach ($needle in $requiredSeed) { if ($seedSql -notlike "*$needle*") { throw "demo_seed.sql missing: $needle" } }

if ($sql1.IndexOf('create table if not exists public.daily_reminders') -lt 0 -or
    $sql2.IndexOf('alter table public.daily_reminders') -lt 0) {
  throw 'Migration dependency order is invalid.'
}

Write-Output 'Supabase migration/seed static validation passed.'
Write-Output 'Validated order: 001_haus.sql -> 002_flexible_tracking_streak.sql.'
Write-Output 'Validated: RLS, RPCs, Realtime, target-total integrity check, and synthetic seed markers.'
