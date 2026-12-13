# Builds TuneAI Android debug APK using the real user Gradle cache.
# Cursor/agent sandboxes may redirect GRADLE_USER_HOME to a temp path, which can
# break Maven downloads and Kotlin incremental caches. This script forces the
# normal location: %USERPROFILE%\.gradle
#
# Usage (from android folder or project root):
#   powershell -ExecutionPolicy Bypass -File .\android\build_debug.ps1

$ErrorActionPreference = 'Stop'
$androidDir = $PSScriptRoot
Set-Location $androidDir

$env:GRADLE_USER_HOME = Join-Path $env:USERPROFILE '.gradle'
$env:ANDROID_HOME = Join-Path $env:LOCALAPPDATA 'Android\sdk'
$env:ANDROID_SDK_ROOT = $env:ANDROID_HOME
$platformTools = Join-Path $env:ANDROID_HOME 'platform-tools'
if (Test-Path $platformTools) {
    $env:PATH = "$platformTools;$env:PATH"
}

Write-Host "GRADLE_USER_HOME=$env:GRADLE_USER_HOME"
Write-Host "ANDROID_HOME=$env:ANDROID_HOME"
Write-Host "Running :app:assembleDebug ..."
& .\gradlew.bat :app:assembleDebug @args
exit $LASTEXITCODE
