# ============================================================================
# TuneAI — Load real example car images into LocalDB seed rows
# Run AFTER 03_seed_data.sql (LOCAL DEVELOPMENT ONLY)
# ============================================================================
param(
    [string]$ServerInstance = "(localdb)\mssqllocaldb",
    [string]$Database = "TuneAIDb"
)

$ErrorActionPreference = "Stop"
$Root = Split-Path -Parent $PSScriptRoot
$Examples = Join-Path $Root "TuneAI.Backend\Assets\Examples"
$OriginalPath = Join-Path $Examples "sample_car_01.jpg"
$GeneratedPath = Join-Path $Examples "mock_generated.jpg"
if (-not (Test-Path $GeneratedPath)) {
    $GeneratedPath = Join-Path $Examples "sample_car_tuned_mock.jpg"
}

if (-not (Test-Path $OriginalPath)) {
    throw "Missing example image: $OriginalPath"
}
if (-not (Test-Path $GeneratedPath)) {
    throw "Missing example image: $GeneratedPath"
}

$ProjectId = "33333333-3333-3333-3333-333333333333"
$RequestId = "44444444-4444-4444-4444-444444444444"

Add-Type -AssemblyName System.Data
$cs = "Server=$ServerInstance;Database=$Database;Trusted_Connection=True;TrustServerCertificate=True;"
$conn = New-Object System.Data.SqlClient.SqlConnection $cs
$conn.Open()

try {
    $originalBytes = [System.IO.File]::ReadAllBytes($OriginalPath)
    $generatedBytes = [System.IO.File]::ReadAllBytes($GeneratedPath)

    $cmd = $conn.CreateCommand()
    $cmd.CommandText = @"
UPDATE dbo.CarProjects
SET OriginalImageData = @orig,
    OriginalImageContentType = N'image/jpeg',
    OriginalImageSizeBytes = @origLen,
    UpdatedAtUtc = SYSUTCDATETIME()
WHERE Id = @projectId;

UPDATE dbo.GeneratedImages
SET ImageData = @gen,
    ContentType = N'image/jpeg',
    SizeBytes = @genLen,
    Width = 1024,
    Height = 768
WHERE GenerationRequestId = @requestId;
"@
    $null = $cmd.Parameters.Add("@orig", [System.Data.SqlDbType]::VarBinary, -1)
    $cmd.Parameters["@orig"].Value = $originalBytes
    $null = $cmd.Parameters.Add("@origLen", [System.Data.SqlDbType]::BigInt)
    $cmd.Parameters["@origLen"].Value = [int64]$originalBytes.Length
    $null = $cmd.Parameters.Add("@gen", [System.Data.SqlDbType]::VarBinary, -1)
    $cmd.Parameters["@gen"].Value = $generatedBytes
    $null = $cmd.Parameters.Add("@genLen", [System.Data.SqlDbType]::BigInt)
    $cmd.Parameters["@genLen"].Value = [int64]$generatedBytes.Length
    $null = $cmd.Parameters.Add("@projectId", [System.Data.SqlDbType]::UniqueIdentifier)
    $cmd.Parameters["@projectId"].Value = [Guid]$ProjectId
    $null = $cmd.Parameters.Add("@requestId", [System.Data.SqlDbType]::UniqueIdentifier)
    $cmd.Parameters["@requestId"].Value = [Guid]$RequestId

    $rows = $cmd.ExecuteNonQuery()
    Write-Host "Updated seed image binaries ($rows statements affected)."
    Write-Host "  Original: $OriginalPath ($($originalBytes.Length) bytes)"
    Write-Host "  Generated: $GeneratedPath ($($generatedBytes.Length) bytes)"
}
finally {
    $conn.Close()
}
