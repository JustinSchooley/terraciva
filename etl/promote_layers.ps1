<#
.SYNOPSIS
  Cleans and promotes staging tables into operational (and archive snapshots),
  one call to ref.promote_layer() per manifest row marked promote or archive.

.DESCRIPTION
  Writes the exact SQL it runs to logs\promote_<RunId>.sql (reviewable, re-runnable)
  and psql's output to logs\promote_<RunId>.txt. Each layer runs in its own
  transaction, so one failure does not undo the others.
  Existing tables with recorded edits, and existing archive snapshots, are refused
  rather than overwritten; rerun a single row with -Force after reviewing it.

.EXAMPLE
  .\promote_layers.ps1 -PgHost 10.1.1.64
  .\promote_layers.ps1 -Only L001 -Force
#>
param(
    [string]$Manifest   = (Join-Path $PSScriptRoot 'manifest.csv'),
    [string]$PgHost     = 'localhost',
    [int]   $PgPort     = 5432,
    [string]$PgDatabase = 'tog_gis',
    [string]$PgUser     = 'postgres',
    [string[]]$Only     = @(),
    [switch]$Force,
    [string]$RunId      = (Get-Date -Format 'yyyyMMdd_HHmmss'),
    [string]$LogDir     = (Join-Path $PSScriptRoot 'logs')
)

# 'Continue', not 'Stop': Windows PowerShell 5.1 turns ogr2ogr/psql warnings on stderr into
# terminating errors under 'Stop'. Failures are caught through exit codes instead.
$ErrorActionPreference = 'Continue'
New-Item -ItemType Directory -Force -Path $LogDir | Out-Null
$sqlFile = Join-Path $LogDir "promote_$RunId.sql"
$outFile = Join-Path $LogDir "promote_$RunId.txt"

function Q([string]$s) { "'" + ($s -replace "'", "''") + "'" }   # SQL string literal

$rows = Import-Csv -LiteralPath $Manifest | Where-Object {
    ($_.disposition -in @('promote', 'archive')) -and ($Only.Count -eq 0 -or $Only -contains $_.id)
}

$lines = New-Object System.Collections.Generic.List[string]
$lines.Add('\set ON_ERROR_STOP off')
$lines.Add("SET client_min_messages = warning;")
foreach ($r in $rows) {
    $file    = if ($r.layer) { "$($r.source_path)#$($r.layer)" } else { $r.source_path }
    $history = if ($r.track_history -eq 'yes') { 'true' } else { 'false' }
    $forceSql = if ($Force) { 'true' } else { 'false' }
    $lines.Add(("SELECT {0} AS manifest_id, ref.try_promote_layer({1}, {0}, {2}, {3}, {4}, {5}, {6}, {7}, {8}, {9}, {10}, {11}, {12}, {13}, {14});" -f
        (Q $r.id), (Q $RunId), (Q $r.staging_table), (Q $r.target_schema), (Q $r.target_table),
        (Q $r.geom_type), (Q $r.source_authority), (Q $file), (Q ("EPSG:" + $r.source_epsg)),
        (Q $r.crs_action), (Q $r.domain), (Q $r.rename), $history, $forceSql, (Q $r.notes)))
}
# UTF-8 without a byte-order mark: Windows PowerShell 5.1 adds one by default and psql would choke on it.
[System.IO.File]::WriteAllLines($sqlFile, $lines, (New-Object System.Text.UTF8Encoding $false))

Write-Host "Promoting $($rows.Count) layers (SQL: $sqlFile)"
& psql -h $PgHost -p $PgPort -U $PgUser -d $PgDatabase -X -A -t -F ' | ' -f $sqlFile 2>&1 |
    Tee-Object -FilePath $outFile | Write-Host

$summary = & psql -h $PgHost -p $PgPort -U $PgUser -d $PgDatabase -X -A -t -c `
    "SELECT status || ': ' || count(*) FROM ref.etl_run_log WHERE run_id = '$RunId' AND step = 'promote' GROUP BY status ORDER BY status"
Write-Host ""
Write-Host "Promotion results for run $RunId :"
$summary | ForEach-Object { Write-Host "  $_" }
Write-Host "Details: SELECT * FROM ref.etl_run_log WHERE run_id = '$RunId' ORDER BY log_id;"
