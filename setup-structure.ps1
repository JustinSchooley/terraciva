# ============================================
# TerraCiv - Project Structure Setup
# ============================================
param(
    [string]$BasePath = "$env:USERPROFILE\OneDrive - TOWN OF GREENEVILLE\code\repos\terraciv"
)

Write-Host "`n=== TerraCiv - Project Setup ===" -ForegroundColor Cyan
Write-Host "Creating structure at: $BasePath`n"

$folders = "docs\data-sources","docs\data-inventory","docs\schema-design","docs\meeting-notes","context-kits\Phase-1-Data-Sources","context-kits\Phase-2-Schema-Design","context-kits\Phase-3-ETL","context-kits\Phase-4-Additional-Layers","core\schema\migrations","core\schema\seeds","core\etl\pipelines","core\etl\cleaners","core\etl\validators","core\exporters","core\utils","deployments\_template","deployments\greeneville","scripts","tests\fixtures","exports\greeneville"

foreach ($folder in $folders) {
    $fullPath = Join-Path $BasePath $folder
    if (-not (Test-Path $fullPath)) {
        New-Item -ItemType Directory -Path $fullPath -Force | Out-Null
        Write-Host "  Created: $folder" -ForegroundColor Green
    } else {
        Write-Host "  Exists:  $folder" -ForegroundColor DarkGray
    }
}

$initPaths = "core","core\etl","core\etl\pipelines","core\etl\cleaners","core\etl\validators","core\exporters","core\utils"

foreach ($p in $initPaths) {
    $f = Join-Path $BasePath "$p\__init__.py"
    if (-not (Test-Path $f)) {
        "" | Set-Content -Path $f -Encoding UTF8 -NoNewline
        Write-Host "  Created: $p\__init__.py" -ForegroundColor DarkGreen
    }
}

$filePath = Join-Path $BasePath "deployments\_template\config.yaml"
if (-not (Test-Path $filePath)) {
    '# ============================================`n# TerraCiv - Deployment Config Template`n# ============================================`n# Copy deployments/_template/ to deployments/[your-town]/`n# and fill in values after running the discovery script.`n`nmunicipality:`n  name: ""`n  state: ""`n  fips_state: ""`n  fips_county: ""`n  fips_place: ""`n`ncoordinate_reference_system:`n  working_crs: ""`n  storage_crs: "EPSG:6576"`n`ndatabase:`n  host: "localhost"`n  port: 5432`n  name: ""`n  schema: "public"`n`nparcel_id:`n  format_regex: ""`n  description: ""`n  source_column: ""`n`n# Data source paths and field mappings are added after`n# running the discovery script against your existing data.`ndata_sources: {}' | Set-Content -Path $filePath -Encoding UTF8
    Write-Host "  Created: deployments\_template\config.yaml" -ForegroundColor Yellow
}

$filePath = Join-Path $BasePath "deployments\greeneville\config.yaml"
if (-not (Test-Path $filePath)) {
    '# ============================================`n# TerraCiv - Greeneville, TN`n# ============================================`n`nmunicipality:`n  name: "Greeneville"`n  state: "TN"`n  fips_state: "47"`n  fips_county: "059"         # Greene County`n  fips_place: "31280"`n`ncoordinate_reference_system:`n  working_crs: "EPSG:6576"   # NAD83(2011) / Tennessee State Plane`n  storage_crs: "EPSG:6576"   # NAD83(2011) Tennessee State Plane`n`ndatabase:`n  host: "localhost"`n  port: 5432`n  name: "tog_gis"`n  schema: "public"`n`nparcel_id:`n  format_regex: ""            # Fill after discovery`n  description: ""`n  source_column: ""           # Fill after discovery`n`n# Fill after running discovery script`ndata_sources: {}' | Set-Content -Path $filePath -Encoding UTF8
    Write-Host "  Created: deployments\greeneville\config.yaml" -ForegroundColor Yellow
}

$filePath = Join-Path $BasePath "context-kits\README.md"
if (-not (Test-Path $filePath)) {
    '# TerraCiv - Claude Context Kits`n`nPre-assembled sets of files for each project phase.`nUpload all files in a phase folder to your Claude Project as knowledge.`n`nAim for 30-50 pages total per kit. The project charter goes in every kit.`n`nCurated key-sections extracts from reference books live alongside`nthe source books in your e-book library. Copy relevant extracts`ninto the phase folder when assembling a kit.' | Set-Content -Path $filePath -Encoding UTF8
    Write-Host "  Created: context-kits\README.md" -ForegroundColor Yellow
}

$filePath = Join-Path $BasePath "requirements.txt"
if (-not (Test-Path $filePath)) {
    '# TerraCiv - Python Dependencies`n`n# Spatial data handling`ngeopandas>=0.14.0`nfiona>=1.9.0`nshapely>=2.0.0`npyproj>=3.6.0`n`n# Database`npsycopg2-binary>=2.9.0`nsqlalchemy>=2.0.0`ngeoalchemy2>=0.14.0`n`n# Data processing`npandas>=2.1.0`nnumpy>=1.25.0`n`n# Configuration`npyyaml>=6.0`npython-dotenv>=1.0.0`n`n# CLI`nclick>=8.1.0`n`n# Testing`npytest>=7.4.0`npytest-cov>=4.1.0' | Set-Content -Path $filePath -Encoding UTF8
    Write-Host "  Created: requirements.txt" -ForegroundColor Yellow
}

$filePath = Join-Path $BasePath ".env.example"
if (-not (Test-Path $filePath)) {
    '# TerraCiv - Environment Variables`n`n# Database connection`nDB_HOST=localhost`nDB_PORT=5432`nDB_NAME=tog_gis`nDB_USER=gis_admin`nDB_PASSWORD=changeme`n`n# Path to existing GIS data`nGIS_DATA_PATH=' | Set-Content -Path $filePath -Encoding UTF8
    Write-Host "  Created: .env.example" -ForegroundColor Yellow
}

$filePath = Join-Path $BasePath ".gitignore"
if (-not (Test-Path $filePath)) {
    '# ============================================`n# TerraCiv - .gitignore`n# ============================================`n`n# GIS Data Files`n*.shp`n*.shx`n*.dbf`n*.prj`n*.sbn`n*.sbx`n*.cpg`n*.qpj`n*.gpkg`n*.geojson`n!tests/fixtures/*.geojson`n*.gdb/`n*.mdb`n*.kml`n*.kmz`n*.tif`n*.tiff`n*.img`n*.dem`n*.las`n*.laz`n*.e00`n`n# Data inventory snapshots`ndocs/data-inventory/*.md`ndocs/data-inventory/*.json`n!docs/data-inventory/README.md`n`n# Exports`nexports/`n`n# Context kits`ncontext-kits/`n!context-kits/README.md`n`n# Database`n*.sql.bak`n*.dump`n*.pgdump`n`n# Python`n__pycache__/`n*.py[cod]`n*.so`n.Python`nenv/`nvenv/`n.venv/`n*.egg-info/`ndist/`nbuild/`n*.egg`n.pytest_cache/`n.mypy_cache/`n`n# IDE`n.vscode/`n.idea/`n*.swp`n*.swo`n*~`n`n# OS`n.DS_Store`nThumbs.db`ndesktop.ini`n`n# Logs`n*.log`nlogs/`n`n# Secrets`n.env`n.env.*`n!.env.example`nsecrets/`ncredentials/`n`n# Temp`ntmp/`ntemp/`nscratch/' | Set-Content -Path $filePath -Encoding UTF8
    Write-Host "  Created: .gitignore" -ForegroundColor Yellow
}

Write-Host "`nInitializing Git repository..." -ForegroundColor Cyan
Push-Location $BasePath
try {
    if (-not (Test-Path ".git")) {
        git init 2>$null
        if ($LASTEXITCODE -eq 0) { Write-Host "  Git initialized." -ForegroundColor Green }
    } else {
        Write-Host "  Git already initialized." -ForegroundColor DarkGray
    }
} catch {
    Write-Host "  Git not found - initialize manually" -ForegroundColor Yellow
}
Pop-Location

Write-Host "`n=== TerraCiv Setup Complete ===" -ForegroundColor Cyan
Write-Host ""
Write-Host "Project created at:"
Write-Host "  $BasePath" -ForegroundColor White
Write-Host ""
Write-Host "Structure:"
Write-Host "  docs\             Documentation, data sources, schema design"
Write-Host "  context-kits\     Claude Project upload kits (per phase)"
Write-Host "  core\             Reusable framework (schema, ETL, exporters)"
Write-Host "  deployments\      Per-town configs (template + greeneville)"
Write-Host "  scripts\          CLI tools and discovery script"
Write-Host "  tests\            Test suite"
Write-Host "  exports\          Generated outputs"
Write-Host ""
Write-Host "Next steps:"
Write-Host "  1. Copy PROJECT-CHARTER.md into docs\"
Write-Host "  2. Copy Discover-GIS-Data.ps1 into scripts\"
Write-Host "  3. Run discovery: .\scripts\Discover-GIS-Data.ps1 -DataPath <your-gis-folder>"
Write-Host "  4. Upload the inventory to Claude"
Write-Host "  5. git add -A && git commit -m Initial-TerraCiv-structure"
Write-Host ""