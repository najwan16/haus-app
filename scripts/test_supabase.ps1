[CmdletBinding()]
param(
  [ValidateSet('static', 'live')]
  [string]$Mode = 'static',
  [string]$ConfigPath = 'config/supabase.local.json',
  [string]$EmailA,
  [string]$PasswordA,
  [string]$EmailB,
  [string]$PasswordB
)

$ErrorActionPreference = 'Stop'
$repoRoot = Split-Path -Parent $PSScriptRoot
Set-Location $repoRoot

function Fail([string]$Message) {
  throw "Supabase test gagal: $Message"
}

function Read-LocalConfig {
  $path = Join-Path $repoRoot $ConfigPath
  if (-not (Test-Path -LiteralPath $path)) {
    Fail "config tidak ditemukan: $ConfigPath. Salin config/supabase.example.json ke config/supabase.local.json."
  }

  $config = Get-Content -Raw -LiteralPath $path | ConvertFrom-Json
  if ([string]::IsNullOrWhiteSpace($config.SUPABASE_URL) -or
      [string]::IsNullOrWhiteSpace($config.SUPABASE_ANON_KEY) -or
      $config.SUPABASE_URL -match 'YOUR_PROJECT' -or
      $config.SUPABASE_ANON_KEY -match 'YOUR_PUBLISHABLE_KEY') {
    Fail "config masih kosong atau berisi placeholder."
  }

  if ($config.SUPABASE_ANON_KEY -match 'service_role|secret') {
    Fail "config menggunakan key privat/service-role; gunakan publishable/anon key demo."
  }

  [pscustomobject]@{
    Url = $config.SUPABASE_URL.TrimEnd('/')
    Key = $config.SUPABASE_ANON_KEY
  }
}

function Invoke-SupabaseJson {
  param(
    [string]$Uri,
    [hashtable]$Headers,
    [string]$Method = 'Get',
    [object]$Body,
    [int[]]$AllowedStatusCodes = @(200)
  )

  try {
    $request = @{
      Uri = $Uri
      Method = $Method
      Headers = $Headers
      ContentType = 'application/json'
      ErrorAction = 'Stop'
    }
    if ($null -ne $Body) { $request.Body = ($Body | ConvertTo-Json -Compress) }
    $response = Invoke-WebRequest @request
    if ($AllowedStatusCodes -notcontains [int]$response.StatusCode) {
      Fail "$Method $Uri mengembalikan HTTP $($response.StatusCode)."
    }
    return [pscustomobject]@{ StatusCode = [int]$response.StatusCode; Body = $response.Content }
  } catch {
    $status = $_.Exception.Response.StatusCode.value__
    if ($null -ne $status -and ($AllowedStatusCodes -contains [int]$status)) {
      return [pscustomobject]@{ StatusCode = [int]$status; Body = '' }
    }
    throw
  }
}

Write-Host "HAUS Supabase test mode: $Mode"
& (Join-Path $repoRoot 'scripts/validate_supabase.ps1')
Write-Host 'PASS: validasi migration dan seed statis.'

if ($Mode -eq 'static') {
  Write-Host 'PASS: mode static selesai tanpa akses Supabase remote.'
  exit 0
}

if ([string]::IsNullOrWhiteSpace($EmailA)) { $EmailA = $env:HAUS_TEST_EMAIL_A }
if ([string]::IsNullOrWhiteSpace($PasswordA)) { $PasswordA = $env:HAUS_TEST_PASSWORD_A }
if ([string]::IsNullOrWhiteSpace($EmailB)) { $EmailB = $env:HAUS_TEST_EMAIL_B }
if ([string]::IsNullOrWhiteSpace($PasswordB)) { $PasswordB = $env:HAUS_TEST_PASSWORD_B }
if ([string]::IsNullOrWhiteSpace($EmailA) -or [string]::IsNullOrWhiteSpace($PasswordA) -or
    [string]::IsNullOrWhiteSpace($EmailB) -or [string]::IsNullOrWhiteSpace($PasswordB)) {
  Fail 'live mode membutuhkan dua akun sintetis melalui parameter atau HAUS_TEST_EMAIL/PASSWORD_[A|B].'
}

$config = Read-LocalConfig
$headers = @{ apikey = $config.Key }

function SignIn([string]$Email, [string]$Password) {
  $result = Invoke-SupabaseJson -Uri "$($config.Url)/auth/v1/token?grant_type=password" `
    -Headers $headers -Method Post -Body @{ email = $Email; password = $Password }
  $token = ($result.Body | ConvertFrom-Json).access_token
  if ([string]::IsNullOrWhiteSpace($token)) { Fail 'login tidak menghasilkan access token.' }
  return $token
}

$tokenA = SignIn $EmailA $PasswordA
$tokenB = SignIn $EmailB $PasswordB
$authA = @{ apikey = $config.Key; Authorization = "Bearer $tokenA" }
$authB = @{ apikey = $config.Key; Authorization = "Bearer $tokenB" }

$userA = (Invoke-SupabaseJson -Uri "$($config.Url)/auth/v1/user" -Headers $authA).Body | ConvertFrom-Json
$userB = (Invoke-SupabaseJson -Uri "$($config.Url)/auth/v1/user" -Headers $authB).Body | ConvertFrom-Json
$profilesA = (Invoke-SupabaseJson -Uri "$($config.Url)/rest/v1/profiles?select=user_id" -Headers $authA).Body | ConvertFrom-Json
$profilesB = (Invoke-SupabaseJson -Uri "$($config.Url)/rest/v1/profiles?select=user_id" -Headers $authB).Body | ConvertFrom-Json
if (($profilesA | Where-Object user_id -eq $userA.id).Count -ne 1) { Fail 'akun A tidak dapat membaca profil miliknya.' }
if (($profilesB | Where-Object user_id -eq $userB.id).Count -ne 1) { Fail 'akun B tidak dapat membaca profil miliknya.' }

$crossRead = Invoke-SupabaseJson -Uri "$($config.Url)/rest/v1/profiles?select=user_id&user_id=eq.$($userB.id)" -Headers $authA
if (($crossRead.Body | ConvertFrom-Json).Count -ne 0) { Fail 'RLS gagal: akun A dapat membaca profil akun B.' }

$crossWrite = Invoke-SupabaseJson -Uri "$($config.Url)/rest/v1/profiles" -Headers $authA -Method Post `
  -Body @{ user_id = $userB.id; name = 'Unauthorized'; weight_kg = 70; activity_hours = 1 } `
  -AllowedStatusCodes @(401, 403)
if ($crossWrite.StatusCode -notin @(401, 403)) { Fail 'RLS gagal: penulisan lintas akun tidak ditolak.' }

Write-Host 'PASS: login dua akun sintetis.'
Write-Host 'PASS: akun hanya dapat membaca profil miliknya.'
Write-Host 'PASS: penulisan lintas akun ditolak oleh RLS.'
Write-Host 'Live smoke test selesai. Token dan credential tidak ditampilkan.'
