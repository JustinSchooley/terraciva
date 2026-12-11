<#
.SYNOPSIS
  Loads every dataset in manifest.csv marked promote, archive or stage into the
  PostgreSQL "staging" schema, storing all geometry in EPSG:6576.

.DESCRIPTION
  One manifest row = one ogr2ogr call = one staging table (overwritten on rerun).
  Projection handling per row (column crs_action):
    relabel    Source is NAD83 Tennessee State Plane ftUS (EPSG:2274, or 6576).
               Coordinates are kept exactly as they are and labelled EPSG:6576.
               Use -StatePlaneMode transform to run a PROJ transformation instead.
    transform  Source is in another system (4269, 5070, 3857): reprojected to 6576.
    auto       Staging-only rows: the .prj decides at load time. No .prj and
               State Plane-sized coordinates -> relabel with a warning.
  Every result is written to logs\load_<RunId>.csv and to ref.etl_run_log.

  The password is never stored here. Set $env:PGPASSWORD for the session, or
  use %APPDATA%\postgresql\pgpass.conf.

.EXAMPLE
  .\load_staging.ps1 -PgHost 10.1.1.64
  .\load_staging.ps1 -PgHost localhost -Only L001,L022       # just two rows
  .\load_staging.ps1 -Dispositions promote,archive           # skip stage-only rows
#>
param(
    [string]$GeoData      = 'C:\Town GIS\GeoData',
    [string]$Manifest     = (Join-Path $PSScriptRoot 'manifest.csv'),
    [string]$PgHost       = 'localhost',
    [int]   $PgPort       = 5432,
    [string]$PgDatabase   = 'tog_gis',
    [string]$PgUser       = 'postgres',
    [string[]]$Only       = @(),
    [ValidateSet('promote', 'archive', 'stage')]
    [string[]]$Dispositions = @('promote', 'archive', 'stage'),
    [ValidateSet('relabel', 'transform')]
    [string]$StatePlaneMode = 'relabel',
    [string]$RunId        = (Get-Date -Format 'yyyyMMdd_HHmmss'),
    [string]$LogDir       = (Join-Path $PSScriptRoot 'logs')
)

# 'Continue', not 'Stop': Windows PowerShell 5.1 turns ogr2ogr/psql warnings on stderr into
# terminating errors under 'Stop'. Failures are caught through exit codes instead.
$ErrorActionPreference = 'Continue'
foreach ($tool in 'ogr2ogr', 'ogrinfo', 'psql') {
    if (-not (Get-Command $tool -ErrorAction SilentlyContinue)) {
        throw "$tool was not found on PATH. Run from the OSGeo4W Shell or add GDAL/PostgreSQL bin folders to PATH."
    }
}

# Point PROJ and GDAL at the data that ships with this ogr2ogr. The PostGIS installer for
# Windows sets PROJ_LIB and GDAL_DATA machine-wide to its own older copies, and ogr2ogr then
# fails with "proj.db ... DATABASE.LAYOUT.VERSION.MINOR" on every EPSG code.
$gdalRoot = Split-Path (Split-Path (Get-Command ogr2ogr).Source -Parent) -Parent
$projDir  = Join-Path (Join-Path $gdalRoot 'share') 'proj'
$gdalDir  = Join-Path (Join-Path $gdalRoot 'share') 'gdal'
if (Test-Path -LiteralPath (Join-Path $projDir 'proj.db')) {
    $env:PROJ_DATA = $projDir; $env:PROJ_LIB = $projDir
} else {
    Write-Warning "proj.db not found under $projDir; PROJ_LIB is '$env:PROJ_LIB'. Loads may fail."
}
if (Test-Path -LiteralPath $gdalDir) { $env:GDAL_DATA = $gdalDir }
Write-Host "GDAL: $gdalRoot  PROJ data: $env:PROJ_DATA"

# Same result on every machine: PROJ may not download transformation grids mid-run.
$env:PROJ_NETWORK     = 'OFF'
$env:PGCLIENTENCODING = 'UTF8'

$pg      = "PG:host=$PgHost port=$PgPort dbname=$PgDatabase user=$PgUser"
$psqlArg = @('-h', $PgHost, '-p', $PgPort, '-U', $PgUser, '-d', $PgDatabase, '-X', '-q', '-A', '-t')

# Greene County extent in EPSG:2274 feet, measured from the June 2026 County.shp.
# Used only for rows with clip = county (the statewide wetlands file).
$countyBox = @('2802976', '593347', '2979810', '776448')

New-Item -ItemType Directory -Force -Path $LogDir | Out-Null
$logCsv = Join-Path $LogDir "load_$RunId.csv"
$ogrLog = Join-Path $LogDir "load_$RunId.ogr2ogr.txt"

$rows = Import-Csv -LiteralPath $Manifest | Where-Object {
    ($Dispositions -contains $_.disposition) -and ($Only.Count -eq 0 -or $Only -contains $_.id)
}
Write-Host "Run $RunId : $($rows.Count) datasets to load into staging"

function Get-SourceSrsKind([string]$src, [string]$layer) {
    # Returns 'stateplane', 'none' or 'other' from ogrinfo's layer summary.
    $info = if ($layer) { & ogrinfo -ro -so $src $layer 2>&1 } else { & ogrinfo -ro -so -al $src 2>&1 }
    $text = ($info | Out-String)
    if ($text -match 'Layer SRS WKT:\s*\r?\n\s*\(unknown\)') { return 'none' }
    if ($text -match 'Tennessee \(ftUS\)' -or $text -match 'Tennessee_FIPS_4100_Feet' -or
        $text -match 'ID\["EPSG",(2274|6576)\]') { return 'stateplane' }
    if ($text -match 'Lambert_Conformal_Conic' -and $text -match '1968500' -and $text -match '-86') { return 'stateplane' }
    return 'other'
}

$results = New-Object System.Collections.Generic.List[object]
$i = 0
foreach ($row in $rows) {
    $i++
    $src   = Join-Path $GeoData $row.source_path   # forward slashes work on Windows too
    $label = if ($row.layer) { "$($row.source_path) :: $($row.layer)" } else { $row.source_path }
    $res   = [ordered]@{ run_id = $RunId; manifest_id = $row.id; step = 'load'; source = $label;
                         target = "staging.$($row.staging_table)"; status = ''; rows_in = ''; message = '' }

    if (-not (Test-Path -LiteralPath $src)) {
        $res.status = 'error'; $res.message = 'source not found'
        $results.Add([pscustomobject]$res); Write-Warning "[$i] $($row.id) missing: $src"; continue
    }

    $ogrArgs = @('-f', 'PostgreSQL', $pg, $src)
    if ($row.layer) { $ogrArgs += $row.layer }
    $ogrArgs += @('-nln', "staging.$($row.staging_table)", '-overwrite',
               '-lco', 'GEOMETRY_NAME=geom', '-lco', 'FID=gid', '-lco', 'SPATIAL_INDEX=GIST',
               '-lco', 'LAUNDER=YES', '-unsetFieldWidth', '-gt', '65536',
               '--config', 'PG_USE_COPY', 'YES')
    if ($row.geom_type -like 'Multi*' -or $row.disposition -eq 'stage') { $ogrArgs += @('-nlt', 'PROMOTE_TO_MULTI') }
    $ogrArgs += @('-nlt', 'CONVERT_TO_LINEAR')
    # Shapefile dates such as 0000/00/00 break the PostgreSQL load; keep them as text in
    # staging. ref.promote_layer turns date-shaped text back into real dates.
    if ($row.source_type -eq 'shp') { $ogrArgs += @('-mapFieldType', 'Date=String') }

    $action = $row.crs_action
    $note   = ''
    if ($action -eq 'auto') {
        switch (Get-SourceSrsKind $src $row.layer) {
            'stateplane' { $action = 'relabel' }
            'other'      { $action = 'transform-from-prj' }
            'none'       { $action = 'relabel'; $note = 'no projection defined; assumed TN State Plane ftUS - verify location' }
        }
    }
    switch ($action) {
        'relabel' {
            if ($StatePlaneMode -eq 'transform' -and "$($row.source_epsg)" -eq '2274') {
                $ogrArgs += @('-s_srs', 'EPSG:2274', '-t_srs', 'EPSG:6576')
            } else {
                $ogrArgs += @('-a_srs', 'EPSG:6576')
            }
        }
        'transform'          { $ogrArgs += @('-s_srs', "EPSG:$($row.source_epsg)", '-t_srs', 'EPSG:6576') }
        'transform-from-prj' { $ogrArgs += @('-t_srs', 'EPSG:6576') }
        default              { $res.status = 'error'; $res.message = "unknown crs_action '$action'" }
    }
    if ($res.status -eq 'error') { $results.Add([pscustomobject]$res); continue }
    if ($row.clip -eq 'county') { $ogrArgs += @('-spat') + $countyBox + @('-spat_srs', 'EPSG:2274') }

    Write-Host ("[{0}/{1}] {2} -> staging.{3} ({4})" -f $i, $rows.Count, $row.id, $row.staging_table, $action)
    "=== $($row.id) $label" | Add-Content -LiteralPath $ogrLog
    & ogr2ogr @ogrArgs 2>&1 | Add-Content -LiteralPath $ogrLog
    $code = $LASTEXITCODE

    if ($code -ne 0) {
        $res.status = 'error'; $res.message = "ogr2ogr exit code $code (see $(Split-Path $ogrLog -Leaf))"
    } else {
        $n = & psql @psqlArg -c "SELECT count(*) FROM staging.`"$($row.staging_table)`""
        $res.rows_in = "$n".Trim()
        $res.status  = if ($note) { 'warn' } else { 'ok' }
        $res.message = (@("crs: $action", $note) | Where-Object { $_ }) -join '; '
    }
    $results.Add([pscustomobject]$res)
}

$results | Export-Csv -LiteralPath $logCsv -NoTypeInformation -Encoding UTF8
$copy = "\copy ref.etl_run_log (run_id, manifest_id, step, source, target, status, rows_in, message) FROM '$($logCsv -replace '\\', '/')' WITH (FORMAT csv, HEADER true, FORCE_NULL (rows_in, message))"
& psql @psqlArg -c $copy | Out-Null

$bad = @($results | Where-Object { $_.status -eq 'error' })
Write-Host ""
Write-Host "Loaded: $(@($results | Where-Object status -eq 'ok').Count) ok, $(@($results | Where-Object status -eq 'warn').Count) warnings, $($bad.Count) errors"
Write-Host "Log: $logCsv"
if ($bad.Count -gt 0) { $bad | Format-Table manifest_id, source, message -AutoSize | Out-String | Write-Host }
