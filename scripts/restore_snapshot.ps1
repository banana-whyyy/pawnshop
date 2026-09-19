# Запуск .\scripts\restore_snapshot.ps1 1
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

$Psql = Join-Path $PostgresVersion.FullName "bin\psql.exe"
$Createdb = Join-Path $PostgresVersion.FullName "bin\createdb.exe"

if (-not (Test-Path $Psql)) {
    Write-Error "psql.exe не найден: $Psql"
    exit 1
}

Write-Host "Восстановление состояния $LabName..."
Write-Host "База: $DatabaseName"
Write-Host "Snapshot: $SnapshotPath"

# Проверяем существование базы
& $Psql `
    -U $DatabaseUser `
    -d postgres `
    -tAc "SELECT 1 FROM pg_database WHERE datname='$DatabaseName'" |
    Out-Null

$DatabaseExists = & $Psql `
    -U $DatabaseUser `
    -d postgres `
    -tAc "SELECT 1 FROM pg_database WHERE datname='$DatabaseName'"

if (-not $DatabaseExists) {
    Write-Host "База $DatabaseName не существует. Создаём..."

    & $Createdb `
        -U $DatabaseUser `
        $DatabaseName

    if ($LASTEXITCODE -ne 0) {
        Write-Error "Не удалось создать базу данных."
        exit $LASTEXITCODE
    }
}

& $Psql `
    -U $DatabaseUser `
    -d $DatabaseName `
    -f $SnapshotPath

if ($LASTEXITCODE -ne 0) {
    Write-Error "Не удалось восстановить snapshot."
    exit $LASTEXITCODE
}

Write-Host ""
Write-Host "Лабораторная $LabNumber успешно восстановлена."