# ============================================================
#  run.ps1 — Auto-detect LAN IP and launch Flutter (child app)
#  Usage:  .\run.ps1
#          .\run.ps1 -Release
# ============================================================
param(
    [switch]$Release
)

Write-Host ""
Write-Host "=== Detecting LAN IP ===" -ForegroundColor DarkGray

$ip = (Get-NetIPConfiguration |
       Where-Object {
           $_.IPv4DefaultGateway -ne $null -and
           $_.NetAdapter.Status -eq 'Up'
       } |
       Select-Object -First 1).IPv4Address.IPAddress

if (-not $ip) {
    Write-Host "WARNING: Could not detect LAN IP -- falling back to 10.0.2.2 (emulator)" -ForegroundColor Yellow
    $ip = "10.0.2.2"
}

# All client traffic goes through the Nginx API gateway over HTTPS (:443).
$apiUrl          = "https://${ip}/api/core"
$djangoUrl       = "https://${ip}/api/monitoring"
$storytellerUrl  = "https://${ip}/api/storyteller"

Write-Host "OK  IP detected      : $ip"              -ForegroundColor Cyan
Write-Host "OK  API URL          : $apiUrl"           -ForegroundColor Green
Write-Host "OK  Django URL       : $djangoUrl"        -ForegroundColor Green
Write-Host "OK  Storyteller URL  : $storytellerUrl"   -ForegroundColor Green
Write-Host ""

# ── Device selection ─────────────────────────────────────────────────────────
$devicesJson = flutter devices --machine 2>$null | ConvertFrom-Json
if (-not $devicesJson -or $devicesJson.Count -eq 0) {
    Write-Host "ERROR: No devices found. Start an emulator or connect a device." -ForegroundColor Red
    exit 1
}

Write-Host "Available devices:" -ForegroundColor Cyan
for ($i = 0; $i -lt $devicesJson.Count; $i++) {
    $d = $devicesJson[$i]
    Write-Host "  [$($i+1)] $($d.name)  ($($d.id))" -ForegroundColor White
}
Write-Host ""

$choice = Read-Host "Pick a device [1-$($devicesJson.Count)]"
$idx = [int]$choice - 1
if ($idx -lt 0 -or $idx -ge $devicesJson.Count) {
    Write-Host "Invalid choice." -ForegroundColor Red
    exit 1
}
$deviceId = $devicesJson[$idx].id
Write-Host "OK  Device       : $($devicesJson[$idx].name)" -ForegroundColor Green
Write-Host ""

$flutterArgs = @(
    "run",
    "-d", $deviceId,
    "--dart-define=API_BASE_URL=$apiUrl",
    "--dart-define=DJANGO_BASE_URL=$djangoUrl",
    "--dart-define=STORYTELLER_BASE_URL=$storytellerUrl"
)

if ($Release) { $flutterArgs += "--release" }

Write-Host "Running: flutter $($flutterArgs -join ' ')" -ForegroundColor DarkGray
Write-Host ""

flutter @flutterArgs
