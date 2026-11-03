# Creates a local Android upload keystore + key.properties (both gitignored).
# Back up android/upload-keystore.jks and android/key.properties securely.
#
# Usage (from repo or android folder):
#   powershell -ExecutionPolicy Bypass -File .\android\create-upload-keystore.ps1

$ErrorActionPreference = 'Stop'
$androidDir = $PSScriptRoot
Set-Location $androidDir

$keystorePath = Join-Path $androidDir 'upload-keystore.jks'
$propsPath = Join-Path $androidDir 'key.properties'

if (Test-Path $keystorePath) {
    throw "Keystore already exists: $keystorePath — delete/rename it first if you intend to recreate."
}
if (Test-Path $propsPath) {
    throw "key.properties already exists: $propsPath — delete/rename it first if you intend to recreate."
}

function Find-Keytool {
    $candidates = @()
    if ($env:JAVA_HOME) {
        $candidates += (Join-Path $env:JAVA_HOME 'bin\keytool.exe')
    }
    $candidates += @(
        "$env:ProgramFiles\Android\Android Studio\jbr\bin\keytool.exe",
        "${env:ProgramFiles(x86)}\Android\Android Studio\jbr\bin\keytool.exe",
        "$env:LOCALAPPDATA\Programs\Android\Android Studio\jbr\bin\keytool.exe"
    )
    foreach ($c in $candidates) {
        if ($c -and (Test-Path $c)) { return $c }
    }
    $fromPath = Get-Command keytool -ErrorAction SilentlyContinue
    if ($fromPath) { return $fromPath.Source }
    return $null
}

$keytool = Find-Keytool
if (-not $keytool) {
    throw 'keytool.exe not found. Install Android Studio JBR or set JAVA_HOME.'
}

# Random passwords — stored only in gitignored key.properties
$rng = [System.Security.Cryptography.RandomNumberGenerator]::Create()
function New-Secret([int]$bytes = 24) {
    $buf = New-Object byte[] $bytes
    $rng.GetBytes($buf)
    return [Convert]::ToBase64String($buf).TrimEnd('=').Replace('+','x').Replace('/','y')
}

$storePassword = New-Secret 24
$keyPassword = $storePassword
$alias = 'upload'

Write-Host "==> Creating upload keystore (alias=$alias)..." -ForegroundColor Cyan
& $keytool -genkey -v `
    -keystore $keystorePath `
    -keyalg RSA `
    -keysize 2048 `
    -validity 10000 `
    -alias $alias `
    -storepass $storePassword `
    -keypass $keyPassword `
    -dname "CN=TuneAI Upload, OU=Mobile, O=TuneAI, L=Tashkent, ST=Tashkent, C=UZ"

if ($LASTEXITCODE -ne 0 -or -not (Test-Path $keystorePath)) {
    throw 'keytool failed to create keystore.'
}

@"
storePassword=$storePassword
keyPassword=$keyPassword
keyAlias=$alias
storeFile=upload-keystore.jks
"@ | Set-Content -Path $propsPath -Encoding ASCII

Write-Host "==> Created:" -ForegroundColor Green
Write-Host "    $keystorePath"
Write-Host "    $propsPath"
Write-Host "==> Back these two files up offline. They are gitignored and required for Play updates." -ForegroundColor Yellow
Write-Host "==> Passwords are only inside key.properties (not printed here)." -ForegroundColor Yellow
