#Requires -RunAsAdministrator
<#
.SYNOPSIS
  Publishes TuneAI.Backend and creates/updates a local IIS site.

.NOTES
  Prerequisites:
  - IIS with AspNetCoreModuleV2 (ASP.NET Core Hosting Bundle)
  - LocalDB TuneAIDb
  - Run this script in elevated PowerShell
#>
param(
    [string]$SiteName = "TuneAI",
    [string]$AppPoolName = "TuneAIAppPool",
    [int]$Port = 8080,
    [string]$PublishPath = "",
    # LocalDB is per-user and breaks under IIS LocalSystem — prefer SQL Express for IIS.
    [string]$SqlInstance = "localhost\SQLEXPRESS01"
)

$ErrorActionPreference = "Stop"
$root = $PSScriptRoot
if (-not $PublishPath) {
    $PublishPath = Join-Path $root "publish\iis"
}

Write-Host "==> Publishing backend to $PublishPath" -ForegroundColor Cyan
dotnet publish (Join-Path $root "TuneAI.Backend\TuneAI.Backend.csproj") `
    -c Release `
    -o $PublishPath `
    --nologo
if ($LASTEXITCODE -ne 0) { throw "dotnet publish failed" }

# Ensure web.config uses Development + local mock-friendly env
$webConfigPath = Join-Path $PublishPath "web.config"
if (-not (Test-Path $webConfigPath)) {
    throw "web.config missing after publish: $webConfigPath"
}

New-Item -ItemType Directory -Force -Path (Join-Path $PublishPath "logs") | Out-Null

Write-Host "==> Ensuring SQL database on $SqlInstance" -ForegroundColor Cyan
sqlcmd -S $SqlInstance -E -Q "IF NOT EXISTS (SELECT 1 FROM sys.databases WHERE name = N'TuneAIDb') CREATE DATABASE TuneAIDb;" | Out-Null
$tableCountRaw = sqlcmd -S $SqlInstance -d TuneAIDb -E -h -1 -W -Q "SET NOCOUNT ON; SELECT COUNT(*) FROM INFORMATION_SCHEMA.TABLES WHERE TABLE_TYPE='BASE TABLE';"
$tableCount = 0
if ($tableCountRaw) { [int]::TryParse(("$tableCountRaw").Trim(), [ref]$tableCount) | Out-Null }
if ($tableCount -lt 8) {
    sqlcmd -S $SqlInstance -d TuneAIDb -E -i "$root\database\01_schema.sql" | Out-Null
    sqlcmd -S $SqlInstance -d TuneAIDb -E -i "$root\database\02_indexes_and_constraints.sql" | Out-Null
    sqlcmd -S $SqlInstance -d TuneAIDb -E -i "$root\database\04_unique_purchase_and_refund_indexes.sql" | Out-Null
    sqlcmd -S $SqlInstance -d TuneAIDb -E -i "$root\database\03_seed_data.sql" | Out-Null
}

Import-Module WebAdministration

Write-Host "==> Configuring app pool $AppPoolName" -ForegroundColor Cyan

if (-not (Test-Path "IIS:\AppPools\$AppPoolName")) {
    New-WebAppPool -Name $AppPoolName | Out-Null
}

Set-ItemProperty "IIS:\AppPools\$AppPoolName" -Name managedRuntimeVersion -Value ""
Set-ItemProperty "IIS:\AppPools\$AppPoolName" -Name startMode -Value "AlwaysRunning"
Set-ItemProperty "IIS:\AppPools\$AppPoolName" -Name processModel.loadUserProfile -Value $true
# LocalSystem works with SQL Express Windows auth on local machines.
Set-ItemProperty "IIS:\AppPools\$AppPoolName" -Name processModel.identityType -Value "LocalSystem"

# Site
if (Get-Website -Name $SiteName -ErrorAction SilentlyContinue) {
    Write-Host "==> Updating existing site $SiteName" -ForegroundColor Yellow
    Set-ItemProperty "IIS:\Sites\$SiteName" -Name physicalPath -Value $PublishPath
    Set-ItemProperty "IIS:\Sites\$SiteName" -Name applicationPool -Value $AppPoolName
} else {
    Write-Host "==> Creating site $SiteName on port $Port" -ForegroundColor Cyan
    New-Website -Name $SiteName `
        -Port $Port `
        -PhysicalPath $PublishPath `
        -ApplicationPool $AppPoolName | Out-Null
}

# ACL for IIS identities
Write-Host "==> Granting IIS_IUSRS modify on publish folder" -ForegroundColor Cyan
icacls $PublishPath /grant "IIS_IUSRS:(OI)(CI)M" /T | Out-Null
icacls $PublishPath /grant "IIS AppPool\${AppPoolName}:(OI)(CI)M" /T | Out-Null

$conn = "Server=$SqlInstance;Database=TuneAIDb;Trusted_Connection=True;MultipleActiveResultSets=true;TrustServerCertificate=True"

# Inject connection into web.config environment variables (idempotent rewrite of aspNetCore section via .NET publish web.config merge is fragile;
# write companion appsettings.Production.json override for IIS folder)
$iisSettings = @{
    ConnectionStrings = @{
        DefaultConnection = $conn
    }
    OpenAI = @{
        UseLocalMockWhenApiKeyMissing = $true
    }
    CreditPricing = @{
        AllowSimulatedPurchases = $true
    }
    Logging = @{
        LogLevel = @{
            Default = "Information"
            "Microsoft.AspNetCore" = "Warning"
        }
    }
} | ConvertTo-Json -Depth 6
Set-Content -Path (Join-Path $PublishPath "appsettings.Production.json") -Value $iisSettings -Encoding UTF8

# Force Development so Swagger + mock AI remain available on local IIS
$web = Get-Content $webConfigPath -Raw
if ($web -notmatch 'ASPNETCORE_ENVIRONMENT') {
    $web = $web -replace '</aspNetCore>', "  <environmentVariables>`r`n          <environmentVariable name=`"ASPNETCORE_ENVIRONMENT`" value=`"Development`" />`r`n          <environmentVariable name=`"ConnectionStrings__DefaultConnection`" value=`"$conn`" />`r`n        </environmentVariables>`r`n      </aspNetCore>"
    Set-Content -Path $webConfigPath -Value $web -Encoding UTF8
} else {
    # Ensure connection string env is present
    if ($web -notmatch 'ConnectionStrings__DefaultConnection') {
        $web = $web -replace '</environmentVariables>', "          <environmentVariable name=`"ConnectionStrings__DefaultConnection`" value=`"$conn`" />`r`n        </environmentVariables>"
        Set-Content -Path $webConfigPath -Value $web -Encoding UTF8
    }
}

Write-Host "==> Restarting app pool / site" -ForegroundColor Cyan
Restart-WebAppPool -Name $AppPoolName
Start-Website -Name $SiteName

Start-Sleep -Seconds 2
$url = "http://localhost:$Port/api/health"
try {
    $health = Invoke-RestMethod -Uri $url -TimeoutSec 20
    Write-Host "==> IIS Health: $($health.status) @ $url" -ForegroundColor Green
} catch {
    Write-Host "==> Site created but health check failed: $($_.Exception.Message)" -ForegroundColor Yellow
    Write-Host "    Check: $PublishPath\logs\stdout_*.log" -ForegroundColor Yellow
    Write-Host "    Tip: set App Pool identity to your Windows user if LocalDB access fails." -ForegroundColor Yellow
}

Write-Host ""
Write-Host "TuneAI IIS ready:" -ForegroundColor Green
Write-Host "  Site:     $SiteName"
Write-Host "  URL:      http://localhost:$Port"
Write-Host "  Swagger:  http://localhost:$Port/swagger"
Write-Host "  Health:   http://localhost:$Port/api/health"
Write-Host "  Path:     $PublishPath"
Write-Host "  Login:    dev@tuneai.local / Admin123!"
Write-Host ""
Write-Host "Mobile API base URL example: http://127.0.0.1:$Port/api"
