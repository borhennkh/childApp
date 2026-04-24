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

$ip = Get-NetIPAddress -AddressFamily IPv4 |
      Where-Object {
          $_.PrefixOrigin -eq 'Dhcp' -and
          $_.IPAddress    -notlike '169.*'
      } |
      Sort-Object {
          (Get-NetIPInterface -InterfaceIndex $_.InterfaceIndex -ErrorAction SilentlyContinue).InterfaceMetric
      } |
      Select-Object -First 1 -ExpandProperty IPAddress

if (-not $ip) {
    $ip = Get-NetIPAddress -AddressFamily IPv4 |
          Where-Object { $_.IPAddress -notlike '127.*' -and $_.IPAddress -notlike '169.*' -and $_.IPAddress -notlike '172.*' } |
          Select-Object -First 1 -ExpandProperty IPAddress
}

if (-not $ip) {
    Write-Host "WARNING: Could not detect LAN IP -- falling back to 10.0.2.2 (emulator)" -ForegroundColor Yellow
    $ip = "10.0.2.2"
}

$apiUrl    = "http://${ip}:3000"
$djangoUrl = "http://${ip}:8000/api"

Write-Host "OK  IP detected  : $ip"         -ForegroundColor Cyan
Write-Host "OK  API URL      : $apiUrl"      -ForegroundColor Green
Write-Host "OK  Django URL   : $djangoUrl"   -ForegroundColor Green
Write-Host ""

$flutterArgs = @(
    "run",
    "--dart-define=API_BASE_URL=$apiUrl",
    "--dart-define=DJANGO_BASE_URL=$djangoUrl"
)

if ($Release) { $flutterArgs += "--release" }

Write-Host "Running: flutter $($flutterArgs -join ' ')" -ForegroundColor DarkGray
Write-Host ""

flutter @flutterArgs
