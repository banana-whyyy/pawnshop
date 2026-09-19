# Запуск .\scripts\make_snapshot.ps1 1
# последняя цифра - номер лабораторной
param(
    [Parameter(Mandatory = $true)]
    [int]$LabNumber
)

$DatabaseName = "pawnshop_management"
$DatabaseUser = "postgres"

$ProjectRoot = Split-Path -Parent $PSScriptRoot
$LabName = "lab_{0:D2}" -f $LabNumber
$LabPath = Join-Path $ProjectRoot $LabName
$SnapshotPath = Join-Path $LabPath "snapshot.sql"

if (-not (Test-Path $LabPath)) {
    Write-Error "Lab directory not found: $LabPath"
    exit 1
}

$PostgresRoot = "C:\Program Files\PostgreSQL"

$PostgresVersion = Get-ChildItem $PostgresRoot -Directory |
    Where-Object { $_.Name -match '^\d+$' } |
    Sort-Object { [int]$_.Name } -Descending |
    Select-Object -First 1

if (-not $PostgresVersion) {
    Write-Error "PostgreSQL не найден в $PostgresRoot"
    exit 1
}

$PgDump = Join-Path $PostgresVersion.FullName "bin\pg_dump.exe"

if (-not (Test-Path $PgDump)) {
    Write-Error "pg_dump.exe не найден: $PgDump"
    exit 1
}

Write-Host "Создание snapshot для $LabName..."
Write-Host "База: $DatabaseName"
Write-Host "Файл: $SnapshotPath"

& $PgDump `
    -U $DatabaseUser `
    -d $DatabaseName `
    --clean `
    --if-exists `
    -f $SnapshotPath

if ($LASTEXITCODE -ne 0) {
    Write-Error "Не удалось создать snapshot."
    exit $LASTEXITCODE
}

Write-Host ""
Write-Host "Snapshot успешно создан:"
Write-Host $SnapshotPath