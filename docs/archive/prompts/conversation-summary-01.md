# TerraCiv — Conversation Summary (March 2026)

## What Is TerraCiv
A reusable PostgreSQL + PostGIS GIS database framework for municipal governments. Being built for Greeneville, TN (Town of Greeneville employee) but architected so the core works for any municipality.

## Key Decisions Made

### Architecture
- **Single repo, clear boundaries**: `core/` is reusable, `deployments/[town]/` is town-specific
- **Everything lives on work OneDrive**: `OneDrive - TOWN OF GREENEVILLE\code\repos\terraciv`
- Git tracks code; OneDrive syncs everything; GitHub is the remote backup
- Raw GIS data stays in its existing location on OneDrive — not copied into the repo

### Naming
- Display: **TerraCiv** | Repo: **terraciv** | Database: **tog_gis** | Python: **terraciv**

### Tech Stack
- PostgreSQL 17 + PostGIS 3.7
- Python 3.12+ (geopandas, fiona, shapely, pyproj)
- GeoPackage (primary), Shapefile (legacy)
- Working CRS: EPSG:6576 (NAD83(2011) / Tennessee State Plane)
- Storage CRS: EPSG:6576 (NAD83(2011) / Tennessee State Plane)
- Schemas: five lifecycle schemas (`staging`, `operational`, `ref`, `archive`, `web`), not the retired 21/23-schema design

### Project Structure (what setup-structure.ps1 creates)
```
terraciv/
  docs/               Documentation, data sources, schema design
  context-kits/       Claude Project upload kits (per phase)
  core/               Reusable framework (schema, ETL, exporters)
  deployments/        Per-town configs (template + greeneville)
  scripts/            CLI tools and discovery script
  tests/              Test suite
  exports/            Generated outputs
```

### What's NOT in the repo
- No pre-built data layer folders (parcels, zoning, etc.) — determined by discovery
- No reference library — books stay in e-book library; curated extracts go in context-kits
- No premade field mapping templates — built after discovery
- No OneDrive-specific structure or references

### Greeneville Config (deployments/greeneville/config.yaml)
- FIPS: State 47, County 059, Place 31280
- Database: tog_gis
- Data sources: empty until discovery script runs

## Files Created and Ready to Use
1. **setup-structure.ps1** — Creates the project skeleton (FIXED, working version)
2. **Discover-GIS-Data.ps1** — Scans a folder tree, inventories all GIS files with CRS, fields, geometry types, sample values. Output goes to `docs/data-inventory/`
3. **PROJECT-CHARTER.md** — Full project charter with phases, success criteria, reference strategy
4. **data-sources-federal.md** — Federal GIS data source registry (TIGER, FEMA, USGS, NHD, NRCS, EPA)
5. **REFERENCE-LIBRARY-GUIDE.md** — How to curate manual excerpts for Claude context
6. **ONEDRIVE-STRUCTURE-GUIDE.md** — (superseded by unified repo approach, kept for reference)

## Phases
1. Data Source Inventory & Documentation
2. Schema Design (PostGIS)
3. First ETL Pipeline (Parcels)
4. Additional Layers
5. Documentation & Packaging

## Current Status / Next Steps
1. Run setup-structure.ps1 to create project skeleton
2. Copy Discover-GIS-Data.ps1 into scripts/
3. Run discovery script against existing GIS data folder
4. Upload inventory report to Claude
5. Use inventory to build deployment config, field mappings, and schema
6. git init, commit, push to GitHub
