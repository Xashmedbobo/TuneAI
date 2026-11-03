# End-to-end API smoke: health → login → project → image → generate.
# Does not print tokens or API keys.
# Usage: powershell -File tools\e2e-api-smoke.ps1 [-BaseUrl http://127.0.0.1:5000]

param(
    [string]$BaseUrl = 'http://127.0.0.1:5000',
    [string]$Email = 'dev@tuneai.local',
    [string]$Password = 'Admin123!'
)

$ErrorActionPreference = 'Stop'
$root = Split-Path -Parent $PSScriptRoot
$sample = Join-Path $root 'TuneAI.Backend\Assets\Examples\sample_car_01.jpg'
$api = "$BaseUrl/api"

function Invoke-Json {
    param(
        [string]$Method,
        [string]$Url,
        [object]$Body = $null,
        [hashtable]$Headers = @{},
        [int]$TimeoutSec = 30
    )
    $params = @{
        Method      = $Method
        Uri         = $Url
        Headers     = $Headers
        TimeoutSec  = $TimeoutSec
        ContentType = 'application/json'
    }
    if ($null -ne $Body) {
        $params.Body = ($Body | ConvertTo-Json -Depth 6 -Compress)
    }
    return Invoke-RestMethod @params
}

Write-Host "==> Health $api/health"
$health = Invoke-Json -Method GET -Url "$api/health"
Write-Host "    status=$($health.status)"

Write-Host "==> Login $Email"
$login = Invoke-Json -Method POST -Url "$api/auth/login" -Body @{
    email    = $Email
    password = $Password
}
if (-not $login.accessToken) { throw 'Login failed: no accessToken' }
$token = $login.accessToken
$auth = @{ Authorization = "Bearer $token" }
Write-Host "    login=OK credits=$($login.user.availableCredits)"

Write-Host "==> Projects"
$projects = Invoke-Json -Method GET -Url "$api/carprojects?page=1&pageSize=5&includeArchived=true" -Headers $auth
$projectId = $null
if ($projects.items -and $projects.items.Count -gt 0) {
    $projectId = $projects.items[0].id
    Write-Host "    reuse project=$projectId"
} else {
    $created = Invoke-Json -Method POST -Url "$api/carprojects" -Headers $auth -Body @{
        title = "E2E Smoke Car"
        make  = "TuneAI"
        model = "Smoke"
        year  = 2024
    }
    $projectId = $created.id
    Write-Host "    created project=$projectId"
}

if (-not (Test-Path $sample)) { throw "Sample missing: $sample" }

Write-Host "==> Upload image"
$uploadUrl = "$api/carprojects/$projectId/image"
$curlOut = Join-Path $env:TEMP "tuneai-e2e-upload.json"
$httpCode = & curl.exe -sS -X POST $uploadUrl `
    -H "Authorization: Bearer $token" `
    -F "file=@$sample;type=image/jpeg" `
    -o $curlOut `
    -w "%{http_code}" `
    --max-time 90
if ($httpCode -notin @('200', '204')) {
    $body = if (Test-Path $curlOut) { Get-Content $curlOut -Raw } else { '' }
    throw "Upload failed HTTP $httpCode $body"
}
Write-Host "    upload=OK http=$httpCode"

$balance = Invoke-Json -Method GET -Url "$api/credits/balance" -Headers $auth
Write-Host "==> Credits balance=$($balance.availableCredits)"
if ([int]$balance.availableCredits -lt 1) {
    Write-Host "==> Simulated purchase (Development)"
    $purchase = Invoke-Json -Method POST -Url "$api/credits/purchase" -Headers $auth -Body @{
        packageId            = 'pack_starter'
        paymentProvider      = 'Simulated'
        idempotencyKey       = "E2E-SIM-$([guid]::NewGuid())"
    }
    Write-Host "    purchase=OK newBalance=$($purchase.newBalance)"
}

Write-Host "==> Generate (may take up to ~150s; uses real OpenAI if key configured)"
try {
    $gen = Invoke-Json -Method POST -Url "$api/tuning/generate" -Headers $auth -TimeoutSec 180 -Body @{
        carProjectId = $projectId
        prompt       = 'Subtle sport body kit, keep car identity and camera angle.'
        style        = 'sport'
        targetParts  = 'Widebody, Custom Forged Wheels'
    }
} catch {
    $resp = $_.Exception.Response
    if ($resp) {
        $reader = [System.IO.StreamReader]::new($resp.GetResponseStream())
        $errBody = $reader.ReadToEnd()
        $reader.Dispose()
        Write-Host "E2E_FAILED generate_http=$([int]$resp.StatusCode)"
        Write-Host $errBody
    } else {
        Write-Host "E2E_FAILED $($_.Exception.Message)"
    }
    exit 1
}
$status = $gen.status
$imageCount = 0
if ($gen.generatedImageIds) { $imageCount = @($gen.generatedImageIds).Count }
Write-Host "    generate status=$status images=$imageCount requestId=$($gen.id)"

if ($status -ne 'Completed' -or $imageCount -lt 1) {
    Write-Host "E2E_FAILED generate_incomplete"
    if ($gen.errorCode) { Write-Host "    errorCode=$($gen.errorCode)" }
    if ($gen.errorMessage) { Write-Host "    errorMessage=$($gen.errorMessage)" }
    exit 1
}

Write-Host "E2E_OK"
exit 0
