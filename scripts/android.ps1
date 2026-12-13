param(
  [ValidateSet('Check', 'Build', 'Run')]
  [string]$Action = 'Build'
)
$ErrorActionPreference = 'Stop'
$hausRoot = Split-Path $PSScriptRoot -Parent
Set-Location -LiteralPath $hausRoot
$hausTemp = Join-Path $hausRoot 'build/tmp'
$hausGradle = Join-Path $hausRoot 'build/gradle-home'
New-Item -ItemType Directory -Force -Path $hausTemp, $hausGradle | Out-Null
$env:TEMP = $hausTemp
$env:TMP = $hausTemp
$env:GRADLE_USER_HOME = $hausGradle
if ($Action -eq 'Check') {
  flutter analyze
  if ($LASTEXITCODE -ne 0) { exit $LASTEXITCODE }
  flutter test --reporter expanded
  exit $LASTEXITCODE
}
if (!(Test-Path -LiteralPath 'config/supabase.local.json')) {
  throw 'Siapkan config/supabase.local.json dari config/supabase.example.json.'
}
if ($Action -eq 'Build') {
  flutter build apk --debug --dart-define-from-file=config/supabase.local.json
} else {
  flutter run --dart-define-from-file=config/supabase.local.json
}
exit $LASTEXITCODE
