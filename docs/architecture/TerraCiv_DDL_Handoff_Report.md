# TerraCiv — DDL Handoff Report
## For: PostGIS / Database Agent
## From: GIS Enterprise Architecture Agent
## Date: April 25, 2026

---

## 1. What Is TerraCiv

TerraCiv is a reusable PostGIS enterprise GIS framework for municipal governments. It uses a single repository with strict separation between reusable core logic (`core/`) and municipality-specific configuration (`deployments/`). The first deployment targets the **Town of Greeneville, Tennessee**.

**Target stack:** PostgreSQL 16 + PostGIS 3.4

---

## 2. Where We Are Right Now

| Phase | Status |
|-------|--------|
| Phase 1 — Data Inventory | **Complete.** ~2,100 layers, 87M+ features, 8 departments cataloged. |
| Phase 2 — Schema Architecture | **Complete.** 23 schemas, ~70+ tables, all design decisions locked. Architecture updated from original 14-schema design. See `db/SCHEMA_NAMES.md` for canonical registry. |
| Phase 2 — DDL Writing | **Not started. This is your task.** |
| Phase 3 — ETL Pipelines | Blocked by DDL completion. |

All design questions have been resolved. Nothing blocks DDL generation.

---

## 3. Key Design Decisions (All Final)

These decisions are locked. Do not revisit them — implement them as stated.

### Database & CRS
- **One database:** `terraciv_greeneville`
- **Working/storage CRS:** EPSG:6576 (NAD83(2011) / Tennessee State Plane)
- **Web-facing views:** Serve EPSG:4326 via `ST_Transform` in `_web` views
- All GWC data reprojected from EPSG:8778 → 6576 during ETL
- GEA poles reprojected from EPSG:3857 → 6576 during ETL

### Primary Key Strategy
- Every table: `gid SERIAL PRIMARY KEY` (surrogate, GIS tool compatibility)
- Every table: `<entity>_id` as natural key with `UNIQUE NOT NULL`
- Parcel backbone key: `parcel_id CHAR(16)` — the county PARID field, stored verbatim with spaces

### Parcel ID Format (PARID)
Fixed-width 16 characters, positional encoding:
```
Positions:  1-4    5   6   7-11    12  13-15
Content:    MAP    GRP SEP PARCEL  SEP SUFFIX
Example 1:  001_   _   _   00200   _   000     (no group)
Example 2:  002N   A   _   02200   _   000     (group A)
```
- Spaces are significant — store exactly as received from county
- `PARCELID` column in source data (25 chars) includes county prefix + tax year — do NOT use as PK
- `PARID` column (16 chars) is the stable key across tax year refreshes

### Geometry Storage
- All typed geometry, no generic GEOMETRY columns
- MULTIPOLYGON, MULTILINESTRING, or POINT as appropriate
- Every geometry column gets a GiST index
- SRID 6576 on all geometry columns

### Temporal Versioning
- `valid_from TIMESTAMPTZ NOT NULL DEFAULT now()`
- `valid_to TIMESTAMPTZ` — NULL means current record, set on supersede

### Standard Audit Columns (Every Table, No Exceptions)
```sql
source_agency   TEXT         NOT NULL,  -- references ref.organizations(org_code)
source_dataset  TEXT         NOT NULL,
source_crs      INTEGER,
source_date     DATE,
valid_from      TIMESTAMPTZ  NOT NULL DEFAULT now(),
valid_to        TIMESTAMPTZ,
updated_at      TIMESTAMPTZ  NOT NULL DEFAULT now()
```

### Lookup Table Pattern (Replaces ESRI Domains)
```sql
CREATE TABLE ref.<domain>_lkp (
    code        TEXT PRIMARY KEY,
    description TEXT NOT NULL,
    active      BOOLEAN NOT NULL DEFAULT true
);
```

### Specific Decisions
- GWC `__ATTACH` binary tables: **Dropped entirely**
- Student demographics: **Excluded** (PII)
- GFD hydrants vs GWC hydrants: **Separate tables, no FK.** GFD is authoritative for fire hydrants.
- Road centerlines: **Full county set** (5,762 lines) with `maintained_by TEXT` column
- Sewer ownership: **GWC owns all sewer.** Public Works `Sanitary_Lines` migrates to `utilities_sewer`
- MSPAB layer from OLD folder: **Include**

### Additional DDL Requirements (From Architecture Review)

These are implementation details that support the locked design decisions above.

- **Geometry validity constraints:** Every polygon and linestring table gets
  `CHECK (ST_IsValid(geom))`. Create as `NOT VALID` during DDL, validate after ETL.
- **Temporal uniqueness guards:** Backbone tables (`parcels`, `addresses`,
  `road_centerlines`) get a partial unique index:
  `CREATE UNIQUE INDEX ... ON (entity_id) WHERE valid_to IS NULL;`
- **`updated_at` trigger:** Create a shared trigger function `ref.set_updated_at()`
  that sets `NEW.updated_at = now()` on every UPDATE. Apply as a BEFORE UPDATE trigger
  to every table. Define the function in `000_shared_functions.sql` and apply triggers in
  `024_triggers.sql` (or append per-schema DDL files).
- **FK column indexes:** Every foreign key column gets an explicit B-tree index.
  PostgreSQL does NOT auto-create indexes on the referencing side of a FK.
- **`_web` views:** Must explicitly list columns (no `SELECT *`) to avoid exposing
  two geometry columns. The transformed column is aliased as `geom`.
- **1:1 FK enforcement:** `transportation.road_maintenance.road_id` must have a
  UNIQUE constraint to enforce the 1:1 cardinality with `road_centerlines`.
- **`ref.organizations` FK:** `source_agency TEXT` in every table references
  `ref.organizations(org_code)`. Seed `ref.organizations` before all other tables.

### Schema Architecture Decisions (Finalized May 2026)

| # | Question | Decision |
|---|---|---|
| 11 | Schema `energy` rename | Renamed to `utilities_electric`. A peer `utilities_gas` schema handles gas data if acquired. |
| 12 | Schema `schools` rename | Renamed to `education`. Expandable to libraries, higher ed. |
| 13 | Schema `parks` rename | Renamed to `recreation`. Recycling centers moved to `solid_waste`. |
| 14 | `administrative` vs `planning` split | Legally binding ordinance layers → `administrative`. Proposed/draft → `planning`. Migration at adoption: set `valid_to` on planning record, insert into `administrative` with `valid_from = effective_date`. |
| 15 | Pump station schema | Pump stations stay in `utilities_water` and `utilities_storm`. External org ownership (GWC) justifies keeping network context. |
| 16 | `recycling_centers` home | Moved from `recreation` to `solid_waste`. Waste infrastructure, not park/recreation infrastructure. |
| 17 | LiDAR storage | Raw `.las`/`.laz` files NOT stored in PostGIS. `basemap.lidar_tiles` is a spatial catalog with file paths. |
| 18 | `ref.organizations` | Replaces free-text `source_agency`. All tables FK to `ref.organizations(org_code)`. |
| 19 | `facilities` pattern | Supertype/subtype: `facilities.facilities` is the spatial anchor point. Domain schemas extend via `facility_id` FK. No geometry in extension tables. |
| 20 | Fire station reporting | Two tables: `public_safety.fire_stations` (current state, updatable) + `public_safety.fire_station_reports` (immutable periodic snapshots). |

---

## 4. Schema Architecture — 23 PostgreSQL Schemas

```
terraciv_greeneville — 23 PostgreSQL Schemas

Schema                  Domain
----------------------  ------------------------------------------------------------------
ref                     Shared lookup tables and entity registries (loads first)
cadastral               Parcels, CAMA, addresses (FK backbone)
administrative          Legally binding: boundaries, zoning, overlays, historic districts
planning                Proposed/draft: land use, overlays in progress, plats, annexations
transportation          Roads, ROW, EOP, curb, sidewalks, signals
aeronautical            Airport: runways, taxiways, approach zones, airspace, NAVAIDs
hydrography             Streams, water bodies, NHD features
flood                   FEMA flood hazard areas, FIRM panels, BFE
environment             Protected areas, soils, wetlands, brownfields, tree canopy
utilities_water         Water mains, hydrants, valves, laterals, pump stations
utilities_sewer         Gravity/pressurized mains, manholes, pumps, laterals
utilities_storm         Storm drains, structures, culverts, ditches
utilities_electric      Street lights, poles, substations, fiber, LED index
public_safety           Fire/police zones, station operational detail + periodic reports
emergency_management    Evacuation routes, shelters, hazmat routes, critical infra
facilities              Physical asset anchor: facility points + area polygons
finance                 Fiscal geography: tax districts, TIF zones, special assessment
                        areas, CIP project locations, billing service areas
education               Schools, school zones (expandable to libraries, higher ed)
economic                Economic development: business locations, corridors, enterprise
                        zones, opportunity zones, downtown districts, tourism districts
recreation              Parks (polygons), trails, open space
solid_waste             Landfill enterprise, recycling centers, waste infrastructure
census                  Tracts, block groups, blocks, redistricting
basemap                 Building footprints, contours, LiDAR tile catalog, surfaces
```

---

## 5. Cross-Schema Foreign Key Map

```
cadastral.parcels (parcel_id CHAR(16))
    ← cadastral.parcels_cama           (parcel_id FK)
    ← cadastral.addresses              (parcel_id FK)
    ← utilities_water.water_laterals   (parcel_id FK)
    ← utilities_sewer.cleanouts        (parcel_id FK)
    ← utilities_sewer.laterals         (parcel_id FK)

transportation.road_centerlines (road_id)
    ← transportation.road_maintenance  (road_id FK, 1:1 overlay)

utilities_water.water_mains (main_id)
    ← utilities_water.water_hydrants   (main_id FK)
    ← utilities_water.water_valves     (main_id FK)
    ← utilities_water.water_laterals   (main_id FK)

utilities_sewer.manholes (manhole_id)
    ← utilities_sewer.gravity_mains    (us_manhole_id FK + ds_manhole_id FK)

flood.firm_panels (panel_id)
    ← flood.flood_hazard_areas         (firm_panel_id FK)
    ← flood.bfe_lines                  (firm_panel_id FK)

facilities.facilities (facility_id)
    ← public_safety.fire_stations       (facility_id FK, 1:1)
    ← public_safety.fire_station_reports (facility_id FK, many per facility)
    ← public_safety.police_stations     (facility_id FK, 1:1)
    ← emergency_management.shelter_locations (facility_id FK)
    ← facilities.facility_areas         (facility_id FK, many per facility)

ref.organizations (org_code)
    ← source_agency column in EVERY table (TEXT FK)

Spatial-only joins (no FK — use ST_Intersects/ST_Contains):
    administrative.zoning_districts  ↔  cadastral.parcels
    flood.flood_hazard_areas         ↔  cadastral.parcels
    census.*                         ↔  cadastral.parcels
    public_safety.fire_zones         ↔  cadastral.parcels
```

---

## 6. DDL Migration Files to Write

Write these in dependency order. Each file should be idempotent where practical.

```
db/migrations/
├── 001_create_schemas.sql       — CREATE SCHEMA IF NOT EXISTS for all 21  ✓ COMPLETE
├── 000_shared_functions.sql     — ref.set_updated_at(), ref.check_geom_valid()
├── 002_ref_lookups.sql          — All ref.* tables with seed data (start here)
├── 003_cadastral.sql            — parcels, parcels_cama, addresses
├── 004_administrative.sql       — boundaries, zoning, overlay_districts, historic_districts, voting
├── 005_planning.sql             — land_use, overlay_districts (proposed), historic_zoning, plats
├── 006_transportation.sql       — centerlines, maintenance, EOP, curb, sidewalks, signals
├── 007_aeronautical.sql         — runways, taxiways, approach zones, airspace, NAVAIDs
├── 008_hydrography.sql          — water areas, water lines, streams, water bodies
├── 009_flood.sql                — flood hazard areas, FIRM panels, BFE lines, hazard lines
├── 010_environment.sql          — protected areas, soils, wetlands, brownfields
├── 011_utilities_water.sql      — mains, hydrants, valves, laterals, network structures, pumps
├── 012_utilities_sewer.sql      — gravity/pressurized mains, manholes, pumps, cleanouts, laterals
├── 013_utilities_storm.sql      — drains, structures, culverts, ditches, pump stations
├── 014_utilities_electric.sql   — street lights, poles, substations, substation areas, fiber, LED
├── 015_public_safety.sql        — fire hydrants/zones/stations, fire_station_reports, dispatch, LE, police
├── 016_emergency_management.sql — evacuation routes, shelters, hazmat routes, critical infra
├── 017_facilities.sql           — facilities (point anchor), facility_areas (polygon)
├── 018_education.sql            — school locations, school zones
├── 019_recreation.sql           — parks, trails, open space
├── 020_solid_waste.sql          — landfill boundary, cells, leachate, gas, monitoring, recycling_centers
├── 021_census.sql               — tracts, block groups, blocks, redistricting
├── 022_basemap.sql              — building footprints, contours, lidar_tiles catalog, elevation surfaces
├── 025_economic.sql             — economic schema — business locations, corridors, enterprise/opportunity zones (not yet written)
├── 026_finance.sql              — finance schema — tax districts, TIF zones, special assessment districts, CIP projects (not yet written)
├── 023_web_views.sql            — All _web views (WHERE valid_to IS NULL + ST_Transform 4326)
└── 024_triggers.sql             — BEFORE UPDATE triggers on all tables (function in 000_shared_functions.sql)
```

---

## 7. Documents You Must Review Before Writing DDL

Read these in this order. They are all available as project knowledge files.

| Priority | Document | What It Contains | Why You Need It |
|----------|----------|-----------------|-----------------|
| **1 — REQUIRED** | `Schema_Design_Progress_Report.md` | Complete table inventory by schema, column definitions for backbone tables, all design decisions, FK map, excluded layers | **This is your primary specification.** Every table, column, geometry type, and FK is defined here. |
| **2 — REQUIRED** | `tog_gis_inventory.MD` | Full Phase 1 inventory — all source layers, CRS landscape, authoritative source per department, proposed schema domain map, special handling items | Needed to understand source data formats, feature counts, CRS transformations, and which layers map to which tables. |
| **3 — REQUIRED** | `db/SCHEMA_NAMES.md` | Canonical schema name registry — all 23 schemas, governing rules, migration file order | Single source of truth for schema names. Check before writing any DDL. |
| **4 — REFERENCE** | `LGIM_Design_Infrastructure.md` | ESRI Local Government Information Model reference — schema patterns, PostGIS DDL examples, lookup table patterns, spatial reference strategy | Design pattern reference. Our schema deviates from LGIM (different schema names, EPSG:6576 not 4326 for storage) but shares the same philosophy. |
| **5 — REFERENCE** | `docs/DIRECTORY_STRUCTURE.md` | Repository layout, core vs deployment rules, file locations | Tells you where to put the DDL files (`db/migrations/`) and the rules for what belongs in core vs deployments. |
| **6 — REFERENCE** | `framework-training-guidance-document.pdf` | FGDC/ANSI NSDI Framework Data Content Standards guidance | National standards context. Reference only — do not redesign the schema to match NSDI; our schema is already finalized. |

---

## 8. What NOT to Do

- **Do not redesign the schema.** All architecture decisions are final.
- **Do not change the CRS strategy.** Store in 6576, serve 4326 via views.
- **Do not merge GFD and GWC hydrants.** They are separate tables by design.
- **Do not use VARCHAR for parcel_id.** It is `CHAR(16)`, fixed-width, spaces preserved.
- **Do not add columns not specified in the progress report** unless they are standard audit columns.
- **Do not skip GiST indexes.** Every geometry column gets one.
- **Do not skip the `_web` views.** Every spatial table gets a `_web` view with `WHERE valid_to IS NULL` and `ST_Transform(geom, 4326)`.
- **Do not use `SELECT *` in `_web` views.** Explicitly list columns.
- **Do not skip `ST_IsValid` constraints** on polygon/linestring geometry columns.
- **Do not forget FK column indexes.** PostgreSQL auto-indexes the referenced (PK)
  side, NOT the referencing (FK) side.
- **Do not create schemas not in `db/SCHEMA_NAMES.md`.** That file is locked.
- **`finance` schema does NOT store** individual tax bills, payment records, GL codes, fund balances, or any data that belongs in the accounting/ERP system. It holds spatial representations of fiscal geography only.
- **`economic` schema does NOT duplicate** `planning` (draft/proposed layers) or `administrative` (adopted regulatory boundaries). It holds economic development program geography managed by the ED/Planning department.

---

## 9. After DDL Is Written

The DDL files will be used by Cursor (IDE) to execute against the `terraciv_greeneville` database. After DDL:

1. Update `deployments/greeneville/config.yaml` with confirmed parcel ID format and source-per-layer
2. Begin Phase 3 — ETL pipelines, starting with `cadastral.parcels` as the anchor table
3. ETL must handle: CRS reprojection, AOI clipping (addresses, census), sewer consolidation merge, parcel ID normalization across departments

---

*Generated by TerraCiv GIS Architecture Agent — April 25, 2026*
*Schema count updated to 21 — May 9, 2026*
