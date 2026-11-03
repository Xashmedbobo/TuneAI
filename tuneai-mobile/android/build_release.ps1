# Builds a signed Android release APK/AppBundle.
# Requires android/key.properties (see create-upload-keystore.ps1).
#
# Usage:
#   .\android\build_release.ps1 -ApiBaseUrl https://api.your-domain.com/api
#   .\android\build_release.ps1 -ApiBaseUrl https://api.your-domain.com/api -Bundle

param(
    [Parameter(Mandatory = $true)]
    [string]$ApiBaseUrl,

    [switch]$Bundle
)

$ErrorActionPreference = 'Stop'
$androidDir = $PSScriptRoot
$mobileDir = Split-Path -Parent $androidDir
Set-Location $mobileDir

if ($ApiBaseUrl -notmatch '^https://') {
    throw "Release builds require HTTPS API_BASE_URL. Got: $ApiBaseUrl"
}
if ($ApiBaseUrl -notmatch '/api/?$') {
    Write-Host "Warning: API base URL usually ends with /api — got: $ApiBaseUrl" -ForegroundColor Yellow
}

$props = Join-Path $androidDir 'key.properties'
$store = Join-Path $androidDir 'upload-keystore.jks'
if (-not (Test-Path $props) -or -not (Test-Path $store)) {
    throw "Missing release signing files. Run: powershell -File android\create-upload-keystore.ps1"
}

$env:GRADLE_USER_HOME = Join-Path $env:USERPROFILE '.gradle'
$env:ANDROID_HOME = Join-Path $env:LOCALAPPDATA 'Android\sdk'
$env:ANDROID_SDK_ROOT = $env:ANDROID_HOME
$platformTools = Join-Path $env:ANDROID_HOME 'platform-tools'
if (Test-Path $platformTools) {
    $env:PATH = "$platformTools;$env:PATH"
}

$target = if ($Bundle) { 'appbundle' } else { 'apk' }
Write-Host "==> flutter build $target --release" -ForegroundColor Cyan
Write-Host "    API_BASE_URL=$ApiBaseUrl"

flutter pub get
if ($LASTEXITCODE -ne 0) { exit $LASTEXITCODE }

flutter build $target --release --dart-define=API_BASE_URL=$ApiBaseUrl
exit $LASTEXITCODE
