# TuneAI local stack helper
# Usage:
#   .\run-local.ps1            # ensure DB + start backend
#   .\run-local.ps1 -App       # also launch Flutter (windows if available)

param(
    [switch]$App,
    [string]$FlutterDevice = "windows"
)

$ErrorActionPreference = "Stop"
$root = $PSScriptRoot

Write-Host "==> Starting LocalDB..." -ForegroundColor Cyan
sqllocaldb start MSSQLLocalDB | Out-Null

Write-Host "==> Ensuring TuneAIDb exists..." -ForegroundColor Cyan
sqlcmd -S "(localdb)\mssqllocaldb" -d master -Q "IF NOT EXISTS (SELECT 1 FROM sys.databases WHERE name = 'TuneAIDb') CREATE DATABASE TuneAIDb;" | Out-Null

$tableCount = sqlcmd -S "(localdb)\mssqllocaldb" -d TuneAIDb -h -1 -W -Q "SET NOCOUNT ON; SELECT COUNT(*) FROM INFORMATION_SCHEMA.TABLES WHERE TABLE_TYPE='BASE TABLE';"
if ([int]($tableCount.Trim()) -lt 8) {
    Write-Host "==> Applying schema scripts..." -ForegroundColor Cyan
    sqlcmd -S "(localdb)\mssqllocaldb" -d TuneAIDb -i "$root\database\01_schema.sql" | Out-Null
    sqlcmd -S "(localdb)\mssqllocaldb" -d TuneAIDb -i "$root\database\02_indexes_and_constraints.sql" | Out-Null
    sqlcmd -S "(localdb)\mssqllocaldb" -d TuneAIDb -i "$root\database\03_seed_data.sql" | Out-Null
    sqlcmd -S "(localdb)\mssqllocaldb" -d TuneAIDb -i "$root\database\04_unique_purchase_and_refund_indexes.sql" | Out-Null
}

Write-Host "==> Dev login: dev@tuneai.local / Admin123!" -ForegroundColor Yellow
Write-Host "==> API: http://127.0.0.1:5000/swagger" -ForegroundColor Yellow
Write-Host "==> Starting backend (Development, local AI mock if no OpenAI key)..." -ForegroundColor Cyan

$backend = Start-Process -FilePath "dotnet" -ArgumentList @(
    "run",
    "--project", "$root\TuneAI.Backend\TuneAI.Backend.csproj",
    "--launch-profile", "http"
) -PassThru -WorkingDirectory "$root\TuneAI.Backend" -NoNewWindow

Start-Sleep -Seconds 4
try {
    $health = Invoke-RestMethod -Uri "http://127.0.0.1:5000/api/health" -TimeoutSec 15
    Write-Host "==> Health: $($health.status)" -ForegroundColor Green
} catch {
    Write-Host "==> Backend still starting... open http://127.0.0.1:5000/swagger when ready." -ForegroundColor Yellow
}

if ($App) {
    Write-Host "==> Launching Flutter ($FlutterDevice)..." -ForegroundColor Cyan
    Push-Location "$root\tuneai-mobile"
    flutter pub get
    flutter run -d $FlutterDevice
    Pop-Location
} else {
    Write-Host ""
    Write-Host "Backend PID: $($backend.Id)" -ForegroundColor Green
    Write-Host "Mobile: cd tuneai-mobile; flutter run -d windows"
    Write-Host "Android emulator: API default is http://10.0.2.2:5000/api"
    Write-Host "Press Ctrl+C in backend window to stop, or: Stop-Process -Id $($backend.Id)"
}
