<#
.SYNOPSIS
  Full Town GIS migration in one command:
    1. backup (pg_dump -Fc) unless -SkipBackup
    2. apply db\migrations\*.sql in name order (all idempotent)
    3. load_staging.ps1   - every promote/archive/stage row into staging
    4. promote_layers.ps1 - clean and copy into operational/archive
    5. qa_report.sql      - checks written to logs\qa_<RunId>.txt

.EXAMPLE
  $env:PGPASSWORD = Read-Host 'Postgres password'      # for this session only
  .\run_migration.ps1 -PgHost homelab.local -BackupDir D:\pg_backups
  .\run_migration.ps1 -PgHost 10.1.1.70 -BackupDir '\\nas\terraciv-backups'
#>
param(
    [string]$GeoData    = 'C:\Town GIS\GeoData',
    [string]$PgHost     = 'localhost',
    [int]   $PgPort     = 5432,
    [string]$PgDatabase = 'tog_gis',
    [string]$PgUser     = 'postgres',
    [string]$BackupDir  = '',
    [switch]$SkipBackup,
    [ValidateSet('relabel', 'transform')]
    [string]$StatePlaneMode = 'relabel',
    [ValidateSet('promote', 'archive', 'stage')]
    [string[]]$Dispositions = @('promote', 'archive', 'stage'),
    [int]$MaxMigration = 4
)

# 'Continue', not 'Stop': Windows PowerShell 5.1 turns ogr2ogr/psql warnings on stderr into
# terminating errors under 'Stop'. Failures are caught through exit codes instead.
$ErrorActionPreference = 'Continue'
$here   = $PSScriptRoot
$repo   = Split-Path $here -Parent
$runId  = Get-Date -Format 'yyyyMMdd_HHmmss'
$logDir = Join-Path $here 'logs'
New-Item -ItemType Directory -Force -Path $logDir | Out-Null
$common = @{ PgHost = $PgHost; PgPort = $PgPort; PgDatabase = $PgDatabase; PgUser = $PgUser; RunId = $runId; LogDir = $logDir }
$psqlConn = @('-h', $PgHost, '-p', $PgPort, '-U', $PgUser, '-d', $PgDatabase, '-X')

Write-Host "=== Town GIS migration, run $runId, database $PgDatabase on $PgHost"

# 1. backup -----------------------------------------------------------------
if (-not $SkipBackup) {
    if (-not $BackupDir) { throw 'Give -BackupDir (a NAS or disk folder) or use -SkipBackup on a throwaway test database.' }
    $dump = Join-Path $BackupDir ("{0}_{1}_pre-migration.dump" -f $PgDatabase, $runId)
    Write-Host "1. Backup -> $dump"
    & pg_dump -h $PgHost -p $PgPort -U $PgUser -Fc -f $dump $PgDatabase
    if ($LASTEXITCODE -ne 0) { throw 'Backup failed; nothing was changed.' }
} else {
    Write-Host '1. Backup skipped (-SkipBackup)'
}

# 2. migrations ---------------------------------------------------------------
Write-Host '2. Applying migrations'
# Only numbered files (NNN_name.sql); skips _TEMPLATE_schema.sql and other notes.
# 005 to 009 are post-load steps applied separately. -MaxMigration defaults to 4
# so this runner applies only 001 to 004 before the load, as it did before.
Get-ChildItem (Join-Path (Join-Path $repo 'db') 'migrations') -Filter '*.sql' |
    Where-Object { $_.Name -match '^\d{3}_.+\.sql$' -and [int]$_.Name.Substring(0, 3) -le $MaxMigration } | Sort-Object Name | ForEach-Object {
    Write-Host "   $($_.Name)"
    & psql @psqlConn -q -v ON_ERROR_STOP=1 -f $_.FullName
    if ($LASTEXITCODE -ne 0) { throw "Migration $($_.Name) failed; stopping before any data is loaded." }
}

# 3. staging ------------------------------------------------------------------
Write-Host '3. Loading staging'
& (Join-Path $here 'load_staging.ps1') @common -GeoData $GeoData -StatePlaneMode $StatePlaneMode -Dispositions $Dispositions

# 4. promote ------------------------------------------------------------------
Write-Host '4. Cleaning and promoting'
& (Join-Path $here 'promote_layers.ps1') @common

# 5. QA -----------------------------------------------------------------------
$qa = Join-Path $logDir "qa_$runId.txt"
Write-Host "5. QA report -> $qa"
& psql @psqlConn -v run_id=$runId -f (Join-Path $here 'qa_report.sql') *> $qa
Get-Content -LiteralPath $qa | Select-Object -First 40 | Write-Host
Write-Host ''
Write-Host "Done. Read $qa in full before pointing QGIS or ArcGIS Pro at this database."
