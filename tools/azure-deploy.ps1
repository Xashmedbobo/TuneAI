# TuneAI Azure deploy: Resource Group + SQL + App Service + publish
# Requires: az login, .NET 8 SDK
$ErrorActionPreference = "Stop"

$az = "$env:ProgramFiles\Microsoft SDKs\Azure\CLI2\wbin\az.cmd"
if (-not (Test-Path $az)) { throw "Azure CLI not found at $az" }

$SubscriptionId = "02b23990-9dc9-476e-9585-919f3d8b6b11"
$Rg             = "rg-tuneai"
$Location       = "eastus"
$SqlServer      = "tuneai-sql-$(Get-Random -Maximum 99999)"
$SqlDb          = "TuneAIDb"
$SqlAdmin       = "tuneaiadmin"
# Strong password (Azure SQL complexity rules)
$SqlPassword    = -join ((48..57 + 65..90 + 97..122) | Get-Random -Count 20 | ForEach-Object { [char]$_ }) + "Aa1!"
$AppPlan        = "plan-tuneai"
$WebApp         = "tuneai-api-$(Get-Random -Maximum 99999)"
$JwtSecret      = -join ((48..57 + 65..90 + 97..122) | Get-Random -Count 48 | ForEach-Object { [char]$_ })
$RepoRoot       = Split-Path $PSScriptRoot -Parent
$PublishDir     = Join-Path $RepoRoot "publish\azure"
$ZipPath        = Join-Path $RepoRoot "publish\tuneai-api.zip"

Write-Host "==> Set subscription $SubscriptionId"
& $az account set --subscription $SubscriptionId

Write-Host "==> Create resource group $Rg ($Location)"
& $az group create --name $Rg --location $Location | Out-Null

Write-Host "==> Create SQL server $SqlServer"
& $az sql server create `
  --name $SqlServer `
  --resource-group $Rg `
  --location $Location `
  --admin-user $SqlAdmin `
  --admin-password $SqlPassword | Out-Null

Write-Host "==> Allow Azure services + current public IP on SQL firewall"
& $az sql server firewall-rule create `
  --resource-group $Rg `
  --server $SqlServer `
  --name AllowAzureServices `
  --start-ip-address 0.0.0.0 `
  --end-ip-address 0.0.0.0 | Out-Null

try {
  $myIp = (Invoke-RestMethod -Uri "https://api.ipify.org" -TimeoutSec 15).Trim()
  if ($myIp) {
    & $az sql server firewall-rule create `
      --resource-group $Rg `
      --server $SqlServer `
      --name AllowDeployClient `
      --start-ip-address $myIp `
      --end-ip-address $myIp | Out-Null
    Write-Host "    Client IP allowed: $myIp"
  }
} catch {
  Write-Warning "Could not detect public IP for SQL firewall: $_"
}

Write-Host "==> Create SQL database $SqlDb (Basic)"
& $az sql db create `
  --resource-group $Rg `
  --server $SqlServer `
  --name $SqlDb `
  --service-objective Basic `
  --backup-storage-redundancy Local | Out-Null

$SqlFqdn = "$SqlServer.database.windows.net"
$Conn = "Server=tcp:$SqlFqdn,1433;Initial Catalog=$SqlDb;User ID=$SqlAdmin;Password=$SqlPassword;Encrypt=True;TrustServerCertificate=False;Connection Timeout=30;"

Write-Host "==> Apply schema scripts"
$dbDir = Join-Path $RepoRoot "database"
$sqlcmd = Get-Command sqlcmd -ErrorAction SilentlyContinue
if ($sqlcmd) {
  foreach ($script in @("01_schema.sql", "02_indexes_and_constraints.sql", "04_unique_purchase_and_refund_indexes.sql")) {
    $path = Join-Path $dbDir $script
    if (Test-Path $path) {
      Write-Host "    Running $script"
      & sqlcmd -S $SqlFqdn -d $SqlDb -U $SqlAdmin -P $SqlPassword -i $path
    }
  }
} else {
  Write-Warning "sqlcmd not found. Schema must be applied manually later."
}

Write-Host "==> Create App Service plan + Web App ($WebApp)"
& $az appservice plan create `
  --name $AppPlan `
  --resource-group $Rg `
  --sku B1 `
  --is-linux | Out-Null

& $az webapp create `
  --resource-group $Rg `
  --plan $AppPlan `
  --name $WebApp `
  --runtime "DOTNETCORE:8.0" | Out-Null

Write-Host "==> Configure app settings"
& $az webapp config appsettings set `
  --resource-group $Rg `
  --name $WebApp `
  --settings `
    ASPNETCORE_ENVIRONMENT=Production `
    ConnectionStrings__DefaultConnection=$Conn `
    Jwt__Secret=$JwtSecret `
    Jwt__Issuer=TuneAI `
    Jwt__Audience=TuneAI-App `
    CreditPricing__AllowSimulatedPurchases=false `
    OpenAI__UseLocalMockWhenApiKeyMissing=false | Out-Null

Write-Host "==> Publish .NET API"
if (Test-Path $PublishDir) { Remove-Item $PublishDir -Recurse -Force }
dotnet publish (Join-Path $RepoRoot "TuneAI.Backend\TuneAI.Backend.csproj") -c Release -o $PublishDir
if (Test-Path $ZipPath) { Remove-Item $ZipPath -Force }
Compress-Archive -Path (Join-Path $PublishDir "*") -DestinationPath $ZipPath -Force

Write-Host "==> Deploy zip to App Service"
& $az webapp deploy `
  --resource-group $Rg `
  --name $WebApp `
  --src-path $ZipPath `
  --type zip | Out-Null

$ApiUrl = "https://$WebApp.azurewebsites.net"
Write-Host ""
Write-Host "===== DEPLOY COMPLETE ====="
Write-Host "Resource group : $Rg"
Write-Host "SQL server     : $SqlFqdn"
Write-Host "SQL database   : $SqlDb"
Write-Host "SQL admin      : $SqlAdmin"
Write-Host "Web App        : $WebApp"
Write-Host "API URL        : $ApiUrl"
Write-Host "Swagger        : $ApiUrl/swagger"
Write-Host "Mobile API     : $ApiUrl/api"
Write-Host ""
Write-Host "IMPORTANT: Save SQL password securely (shown once):"
Write-Host $SqlPassword
Write-Host ""
Write-Host "Set OpenAI key when ready:"
Write-Host "  az webapp config appsettings set -g $Rg -n $WebApp --settings OpenAI__ApiKey=sk-..."
Write-Host "Set AdminSetup secret when ready:"
Write-Host "  az webapp config appsettings set -g $Rg -n $WebApp --settings AdminSetup__SetupSecret=..."

# Persist non-secret summary for follow-up
$summary = @{
  resourceGroup = $Rg
  location      = $Location
  sqlServer     = $SqlFqdn
  sqlDatabase   = $SqlDb
  sqlAdmin      = $SqlAdmin
  webApp        = $WebApp
  apiUrl        = $ApiUrl
  swaggerUrl    = "$ApiUrl/swagger"
  mobileApiBase = "$ApiUrl/api"
  subscriptionId = $SubscriptionId
}
$summaryPath = Join-Path $RepoRoot "publish\azure-deploy-summary.json"
$summary | ConvertTo-Json | Set-Content -Path $summaryPath -Encoding UTF8
Write-Host "Summary written to $summaryPath"
