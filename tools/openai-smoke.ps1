# Controlled OpenAI Images edits smoke test for TuneAI.
# Reads OpenAI:ApiKey from user-secrets (never prints the key).
# Usage: powershell -File tools/openai-smoke.ps1

$ErrorActionPreference = 'Stop'
$root = Split-Path -Parent $PSScriptRoot
$backend = Join-Path $root 'TuneAI.Backend'
$sample = Join-Path $backend 'Assets\Examples\sample_car_01.jpg'
$outDir = Join-Path $root 'tools\smoke-output'
$outJson = Join-Path $outDir 'edit-response.json'
$outImage = Join-Path $outDir 'edit-result.png'
$model = 'gpt-image-2.5-sunburst'

if (-not (Test-Path $sample)) {
    throw "Sample image not found: $sample"
}

Write-Host "Loading OpenAI:ApiKey from user-secrets (value not printed)..."
$secretLines = & dotnet user-secrets list --project $backend 2>&1
if ($LASTEXITCODE -ne 0) {
    throw "dotnet user-secrets list failed: $secretLines"
}

$apiKey = $null
foreach ($line in $secretLines) {
    if ($line -match '^OpenAI:ApiKey\s*=\s*(.+)$') {
        $apiKey = $Matches[1].Trim()
        break
    }
}

if ([string]::IsNullOrWhiteSpace($apiKey)) {
    throw "OpenAI:ApiKey is not set. Run: dotnet user-secrets set `"OpenAI:ApiKey`" `"sk-...`" --project TuneAI.Backend"
}

New-Item -ItemType Directory -Force -Path $outDir | Out-Null
if (Test-Path $outJson) { Remove-Item $outJson -Force }
if (Test-Path $outImage) { Remove-Item $outImage -Force }

Write-Host "POST /v1/images/edits"
Write-Host "  model=$model"
Write-Host "  image=$sample"
Write-Host "  quality=low size=1024x1024"

$prompt = 'Subtle sport body kit, clean alloy wheels, keep the same car identity, camera angle, and lighting.'
$authHeader = "Authorization: Bearer $apiKey"

$curlArgs = @(
    '-sS', '-X', 'POST', 'https://api.openai.com/v1/images/edits',
    '-H', $authHeader,
    '-F', "image=@$sample;type=image/jpeg",
    '-F', "prompt=$prompt",
    '-F', "model=$model",
    '-F', 'size=1024x1024',
    '-F', 'quality=low',
    '--max-time', '180',
    '-o', $outJson,
    '-w', '%{http_code}'
)

$httpCode = & curl.exe @curlArgs
$exit = $LASTEXITCODE
if ($exit -ne 0) {
    Write-Host "SMOKE_FAILED curl_exit=$exit"
    exit 1
}

Write-Host "HTTP $httpCode"
if (-not (Test-Path $outJson)) {
    Write-Host 'SMOKE_FAILED missing response file'
    exit 1
}

$raw = Get-Content -LiteralPath $outJson -Raw -Encoding UTF8
$safe = [regex]::Replace($raw, 'sk-[a-zA-Z0-9_\-]{20,}', '[REDACTED_API_KEY]')

if ($httpCode -ne '200') {
    Write-Host 'SMOKE_FAILED'
    # Truncate large bodies
    if ($safe.Length -gt 2000) { $safe = $safe.Substring(0, 2000) + '...' }
    Write-Host $safe
    exit 1
}

$response = $raw | ConvertFrom-Json
$b64 = $null
if ($response.data -and $response.data.Count -gt 0) {
    $b64 = $response.data[0].b64_json
}

if ([string]::IsNullOrWhiteSpace($b64)) {
    Write-Host 'SMOKE_FAILED EMPTY_PAYLOAD'
    $preview = $safe
    if ($preview.Length -gt 800) { $preview = $preview.Substring(0, 800) + '...' }
    Write-Host $preview
    exit 1
}

$bytes = [Convert]::FromBase64String($b64)
[IO.File]::WriteAllBytes($outImage, $bytes)

# Drop large JSON so secrets/b64 do not linger in the workspace.
Remove-Item -LiteralPath $outJson -Force -ErrorAction SilentlyContinue

Write-Host "SMOKE_OK bytes=$($bytes.Length) out=$outImage"
$revised = $response.data[0].revised_prompt
if ($revised) {
    $clip = $revised.Substring(0, [Math]::Min(160, $revised.Length))
    Write-Host "revised_prompt=$clip"
}
exit 0
