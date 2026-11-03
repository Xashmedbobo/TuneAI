# TuneAI local stack helper
# Usage:
#   .\run-local.ps1            # ensure DB + start backend
#   .\run-local.ps1 -App       # also launch Flutter (windows if available)
#   .\run-local.ps1 -App -FlutterDevice android   # USB/emulator + adb reverse

param(
    [switch]$App,
    [string]$FlutterDevice = "windows"
)

function Get-AdbPath {
    $candidates = @(
        "$env:LOCALAPPDATA\Android\Sdk\platform-tools\adb.exe",
        "$env:ANDROID_HOME\platform-tools\adb.exe",
        "$env:ANDROID_SDK_ROOT\platform-tools\adb.exe"
    )
    foreach ($c in $candidates) {
        if ($c -and (Test-Path $c)) { return $c }
    }
    $fromPath = Get-Command adb -ErrorAction SilentlyContinue
    if ($fromPath) { return $fromPath.Source }
    return $null
}

function Ensure-AdbReverse {
    $adb = Get-AdbPath
    if (-not $adb) {
        Write-Host "==> adb not found — skip USB port reverse (install Android platform-tools)." -ForegroundColor Yellow
        return
    }
    Write-Host "==> adb reverse tcp:5000 tcp:5000 (USB Android -> host API)..." -ForegroundColor Cyan
    & $adb reverse tcp:5000 tcp:5000 | Out-Null
    & $adb reverse --list
}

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

Ensure-AdbReverse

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
    Ensure-AdbReverse
    Write-Host "==> Launching Flutter ($FlutterDevice)..." -ForegroundColor Cyan
    Write-Host "==> Android USB API URL: http://127.0.0.1:5000/api (via adb reverse)" -ForegroundColor Yellow
    Push-Location "$root\tuneai-mobile"
    flutter pub get
    flutter run -d $FlutterDevice
    Pop-Location
} else {
    Write-Host ""
    Write-Host "Backend PID: $($backend.Id)" -ForegroundColor Green
    Write-Host "Mobile: cd tuneai-mobile; flutter run -d windows"
    Write-Host "Android USB/emulator: API default is http://127.0.0.1:5000/api (requires adb reverse)"
    Write-Host "Press Ctrl+C in backend window to stop, or: Stop-Process -Id $($backend.Id)"
}
