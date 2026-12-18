<#
.SYNOPSIS
  Load ref.ordinance from the CSV template (or another CSV with the same columns).
  Safe to re-run: existing ord_no values are left unchanged.

.DESCRIPTION
  Columns: ord_no, instrument, ord_type, title, adopted_date, effective_date,
  code_section, doc_link, notes.
  ord_type is unconstrained text. Use rezoning, annexation, text-amendment,
  data-correction, or other. This script does not invent ordinances.

  The password is never stored here. Set $env:PGPASSWORD for the session, or
  use %APPDATA%\postgresql\pgpass.conf.

.EXAMPLE
  $env:PGPASSWORD = Read-Host 'Postgres password'
  .\load_ordinances.ps1 -PgHost 10.1.1.70
#>
param(
    [string]$Csv        = (Join-Path $PSScriptRoot 'ordinance-register.template.csv'),
    [string]$PgHost     = 'localhost',
    [int]   $PgPort     = 5432,
    [string]$PgDatabase = 'tog_gis',
    [string]$PgUser     = 'postgres'
)

$ErrorActionPreference = 'Continue'
if (-not $env:PGPASSWORD) {
    $env:PGPASSWORD = Read-Host 'Postgres password'
}

$psql = @(
    '-h', $PgHost, '-p', $PgPort, '-U', $PgUser, '-d', $PgDatabase,
    '-X', '-v', 'ON_ERROR_STOP=1'
)
$csvUnix = ($Csv -replace '\\', '/')

$sql = @"
CREATE TEMP TABLE ordinance_load (
    ord_no         text,
    instrument     text,
    ord_type       text,
    title          text,
    adopted_date   date,
    effective_date date,
    code_section   text,
    doc_link       text,
    notes          text
);
\copy ordinance_load FROM '$csvUnix' WITH (FORMAT csv, HEADER true, NULL '')
INSERT INTO ref.ordinance (
    ord_no, instrument, ord_type, title,
    adopted_date, effective_date, code_section, doc_link, notes
)
SELECT
    ord_no, instrument, ord_type, title,
    adopted_date, effective_date, code_section, doc_link, notes
FROM ordinance_load
ON CONFLICT (ord_no) DO NOTHING;
"@

$sql | & psql @psql
if ($LASTEXITCODE -ne 0) { exit $LASTEXITCODE }
Write-Host "Loaded ordinances from $Csv (existing ord_no unchanged)."
