# TerraCiv — Repo Update Instructions
## Schema Architecture Sync: 14 → 21 Schemas

**For:** Claude Code or Cursor  
**Purpose:** Bring every file in the `terraciv` and `terraciv-notes` repos into
alignment with the finalized 21-schema architecture before DDL migration writing begins.  
**Prerequisite:** No production database exists. All changes are file-level only.  
**Execute in the order listed. Do not skip steps.**

---

## Context: What Changed and Why

The schema architecture has been revised from the original 14 schemas to 21. The
changes below are **final and locked**. Every file in the repo must reflect this
before DDL work begins.

### Schema Rename Map

| Old Name      | New Name           | Reason                                              |
|---------------|--------------------|-----------------------------------------------------|
| `energy`      | `utilities_electric` | Joins utilities family; unambiguous; LGIM-aligned  |
| `schools`     | `education`        | Broader domain; absorbs libraries, higher ed        |
| `parks`       | `recreation`       | Broader domain; absorbs trails, open space          |

### New Schemas Added

| New Schema           | Domain                                                       |
|----------------------|--------------------------------------------------------------|
| `planning`           | Proposed/draft regulatory layers before ordinance adoption   |
| `aeronautical`       | Airport operations, runways, taxiways, airspace, NAVAIDs     |
| `environment`        | Protected areas, soils, wetlands, brownfields, tree canopy   |
| `emergency_management` | Evacuation routes, shelters, hazmat routes, critical infra |
| `facilities`         | Physical asset anchor — town-owned facility points + polygons|
| `solid_waste`        | Landfill enterprise, recycling centers, waste infrastructure |
| `basemap`            | Building footprints, contours, LiDAR tile catalog, surfaces  |

### Governing Rule Added (administrative vs. planning)

> **If a layer's legal status derives from a passed ordinance, resolution, or
> recorded instrument → `administrative`.**  
> **If it is proposed, under study, or in draft → `planning`.**  
> When a planning item is adopted, it migrates to `administrative` with
> `valid_from = effective_date`; the `planning` record receives `valid_to`.

### `administrative` Table Inventory Updated

`administrative.special_districts` is replaced by:
- `administrative.overlay_districts` — all legally binding overlays (gateway once
  passed, airport overlay once passed, flood overlay, historic overlay)
- `administrative.historic_districts` — NRHDB, MSPAB (legally designated)

### `solid_waste` Note

`recreation.recycling_centers` moves to `solid_waste.recycling_centers`.
Update both the `recreation` and `solid_waste` table inventories accordingly.

### `ref` Schema Expanded

Three new tables added to `ref`:
- `ref.organizations` — canonical org registry replacing free-text `source_agency`
- `ref.municipalities` — registry of municipalities appearing in address/boundary data
- `ref.coordinate_systems` — CRS registry by alias (`STORAGE`, `WEB`, `SOURCE_GWC`)

### `facilities` Schema Structure

Two tables:
- `facilities.facilities` — POINT anchor for all town-managed physical assets
- `facilities.facility_areas` — MULTIPOLYGON property boundaries and building footprints

Domain schemas extend `facilities.facilities` via `facility_id` FK:
- `public_safety.fire_stations` — operational attributes
- `public_safety.fire_station_reports` — immutable periodic snapshots (temporal reporting)

Pump stations remain in `utilities_water` and `utilities_storm` (external org ownership).

---

## Step 0 — Grep Baseline (Run Before Editing Anything)

From the repo root, run these and save the output. This gives you a before-count
to verify completeness after edits.

```bash
grep -rn "\benergy\b"    --include="*.sql" --include="*.md" --include="*.MD" --include="*.yaml" . > /tmp/grep_energy.txt
grep -rn "\bschools\b"   --include="*.sql" --include="*.md" --include="*.MD" --include="*.yaml" . > /tmp/grep_schools.txt
grep -rn "\bparks\b"     --include="*.sql" --include="*.md" --include="*.MD" --include="*.yaml" . > /tmp/grep_parks.txt
grep -rn "14 schema"     --include="*.sql" --include="*.md" --include="*.MD" --include="*.yaml" . > /tmp/grep_14schema.txt

echo "Grep baseline saved to /tmp/"
```

---

## Step 1 — Create `SCHEMA_NAMES.md` (Canonical Source of Truth)

**File to create:** `core/SCHEMA_NAMES.md`

This is the single source of truth for schema names. All other files derive from it.
Create it with the following content exactly:

```markdown
# TerraCiv — Canonical Schema Name Registry
**Status: LOCKED — do not rename schemas without updating this file first.**  
**Last updated:** [INSERT DATE]  
**Schema count:** 21  

Any schema rename must be coordinated across:
`001_create_schemas.sql` → all DDL files → `deployments/*/config.yaml` →
all `notes/*.md` documentation → this file (last, as confirmation).

---

## Schema Registry

| Schema                 | Domain                                | Governing Rule / Notes                                                    |
|------------------------|---------------------------------------|---------------------------------------------------------------------------|
| `ref`                  | Shared lookups, org registry, CRS     | Loads first. All other schemas depend on it. Never remove or rename.      |
| `cadastral`            | Parcels, CAMA, addresses              | FK backbone. `parcel_id CHAR(16)` is the primary cross-schema join key.   |
| `administrative`       | Legally binding boundaries & districts| Contains only layers whose status derives from a passed ordinance.        |
| `planning`             | Proposed/draft regulatory layers      | Layers migrate to `administrative` when adopted. `valid_to` set at adoption. |
| `transportation`       | Roads, ROW, EOP, curb, sidewalks, signals, airport surface refs | NSDI standard theme.    |
| `aeronautical`         | Airport operations, runways, taxiways, airspace, NAVAIDs | Town operates Greeneville-Greene County Municipal Airport. Airport overlay district → `administrative.overlay_districts` once passed as ordinance. |
| `hydrography`          | Streams, water bodies, NHD features   | NSDI standard theme.                                                      |
| `flood`                | FEMA flood hazard, FIRM panels, BFE   | Standalone — distinct regulatory character from `hydrography`.            |
| `environment`          | Protected areas, soils, wetlands, brownfields, tree canopy | Read-only regulatory reference data. Cherokee NF boundary lives here. |
| `utilities_water`      | Water mains, hydrants, valves, laterals, pump stations | GWC is authoritative. Pump stations stay here (external org). |
| `utilities_sewer`      | Gravity/pressurized mains, manholes, pumps, laterals | GWC owns all sewer.                                              |
| `utilities_storm`      | Storm drains, structures, culverts, ditches | Public Works source data.                                           |
| `utilities_electric`   | Street lights, poles, substations, fiber, LED index | GEA is authoritative. Renamed from `energy`. `utilities_gas` would be a peer schema if gas data arrives. |
| `public_safety`        | Fire/police zones, operational station detail + periodic reports | `fire_stations` extends `facilities.facilities` via FK. |
| `emergency_management` | Evacuation routes, shelters, hazmat routes, critical infrastructure | Distinct from `public_safety` — preparedness not operations. |
| `facilities`           | Physical asset anchor: points + area polygons | All town-managed facilities anchor here. Domain schemas extend via `facility_id` FK. No geometry in extension tables. |
| `education`            | Schools, school zones                 | Renamed from `schools`. Expandable to libraries, higher ed.               |
| `recreation`           | Parks (polygons), trails, open space  | Renamed from `parks`. Recycling centers → `solid_waste`.                  |
| `solid_waste`          | Landfill enterprise, recycling centers, waste infrastructure | Greene County enterprise landfill. `recycling_centers` moved here from `recreation`. |
| `census`               | Census tracts, block groups, blocks, redistricting | USCB authoritative. Clip to AOI before load.                |
| `basemap`              | Building footprints, contours, LiDAR tile catalog, elevation surfaces | Derived reference layers. Struct_Poly_FEMA loads here. Raw LiDAR files are NOT stored in PostGIS — `basemap.lidar_tiles` is a catalog table with file paths. |

---

## Administrative vs. Planning Decision Rule

**`administrative`** = legally in effect now (passed ordinance, recorded instrument, certified election result)  
**`planning`** = proposed, under study, in draft, or pending adoption  

Examples:
- Zoning district (passed ordinance) → `administrative.zoning_districts`  
- Historic district (NRHDB designation) → `administrative.historic_districts`  
- Gateway overlay (passed ordinance) → `administrative.overlay_districts`  
- Proposed gateway overlay (not yet adopted) → `planning.overlay_districts`  
- Airport overlay (not yet adopted) → `planning.overlay_districts`  
- Airport overlay (adopted by ordinance) → `administrative.overlay_districts`  

---

## ref Schema — Table Registry

### Lookup Tables (Coded Value Lists)
| Table | Purpose |
|---|---|
| `ref.street_types` | St, Ave, Blvd, Dr, Ln, Rd, Ct, Pl, Hwy, Pkwy… |
| `ref.street_directions` | N, S, E, W, NE, NW, SE, SW |
| `ref.road_class` | LOCAL, COLLECTOR, ARTERIAL, HIGHWAY, INTERSTATE |
| `ref.pipe_materials` | PVC, DI, CI, AC, CL, HDPE, VCP, CONC, UNKNOWN |
| `ref.zoning_codes` | All Greeneville zone codes + descriptions |
| `ref.overlay_types` | GATEWAY, AIRPORT, HISTORIC, FLOOD, CORRIDOR… |
| `ref.flood_zones` | AE, X, AH, AO, VE, X500, FLOODWAY |
| `ref.parcel_class` | RES_SF, RES_MF, COMMERCIAL, INDUSTRIAL, AGRICULTURAL, EXEMPT, ROW, VACANT |
| `ref.unit_types` | APT, STE, UNIT, BLDG, FL, RM, LOT, SPC |
| `ref.feature_status` | ACTIVE, INACTIVE, ABANDONED, PROPOSED, RETIRED, DEMOLISHED |
| `ref.boundary_types` | CITY_LIMITS, UGB, COUNTY, STATE, FEDERAL |
| `ref.district_types` | VOTING_WARD, PRECINCT, COMMISSION, SCHOOL, FIRE, POLICE |
| `ref.facility_types` | FIRE_STATION, POLICE_STATION, TOWN_HALL, MAINTENANCE_YARD, PARK_STRUCTURE, PUBLIC_RESTROOM, MONUMENT, STREET_FURNITURE |
| `ref.facility_area_types` | PROPERTY_BOUNDARY, BUILDING_FOOTPRINT, PARKING_LOT, FENCED_PERIMETER |
| `ref.staffing_types` | CAREER, VOLUNTEER, COMBINATION |
| `ref.pipe_conditions` | GOOD, FAIR, POOR, FAILED, UNKNOWN |
| `ref.ownership_types` | TOWN, COUNTY, STATE, FEDERAL, PRIVATE, UTILITY, UNKNOWN |
| `ref.land_use_codes` | Greene County land use classification codes |
| `ref.school_types` | ELEMENTARY, MIDDLE, HIGH, VOCATIONAL, PRIVATE, UNIVERSITY |
| `ref.airport_surface_types` | RUNWAY, TAXIWAY, APRON, HELIPAD |
| `ref.waste_cell_status` | ACTIVE, CLOSED, FUTURE, CAPPED |
| `ref.hydrant_types` | WET_BARREL, DRY_BARREL, WALL |
| `ref.valve_types` | GATE, BUTTERFLY, CHECK, BALL, PRV, AIR_RELEASE |
| `ref.structure_types` | INLET, MANHOLE, JUNCTION, OUTFALL, HEADWALL |
| `ref.signal_types` | TRAFFIC_SIGNAL, PEDESTRIAN_SIGNAL, SCHOOL_FLASHER, RAILROAD |
| `ref.material_types` | Shared valve body and hydrant materials |

### Entity Registries (Non-spatial, Cross-schema Reference)
| Table | Purpose |
|---|---|
| `ref.organizations` | Canonical org registry — replaces free-text `source_agency` in all tables |
| `ref.municipalities` | Registry of municipalities in address/boundary data |
| `ref.coordinate_systems` | CRS registry by alias (STORAGE=6576, WEB=4326, SOURCE_GWC=8778, SOURCE_OLD=2274) |

### FK Rule
`source_agency TEXT` columns across all tables reference `ref.organizations(org_code)`.
Addresses and parcel IDs are NOT in `ref` — they are spatial features in `cadastral`.

---

## Migration File Order (Dependency)

```
001_create_schemas.sql          — 21 schemas + PostGIS extensions
000_shared_functions.sql        — ref.set_updated_at(), ref.check_geom_valid()  [run after 001]
002_ref_lookups.sql             — all ref.* tables with seed data
003_cadastral.sql               — parcels, parcels_cama, addresses
004_administrative.sql          — boundaries, zoning, overlay_districts, historic_districts, voting
005_planning.sql                — land_use, overlay_districts (proposed), historic_zoning archive, plats
006_transportation.sql          — centerlines, maintenance, EOP, curb, sidewalks, signals
007_aeronautical.sql            — runways, taxiways, approach zones, airspace, NAVAIDs
008_hydrography.sql             — water areas, water lines, streams, water bodies
009_flood.sql                   — flood hazard areas, FIRM panels, BFE lines
010_environment.sql             — protected areas, soils, wetlands, brownfields
011_utilities_water.sql         — mains, hydrants, valves, laterals, pumps
012_utilities_sewer.sql         — gravity/pressurized mains, manholes, pumps, cleanouts, laterals
013_utilities_storm.sql         — drains, structures, culverts, ditches, pump stations
014_utilities_electric.sql      — street lights, poles, substations, fiber, LED index
015_public_safety.sql           — fire/police zones, fire_stations, fire_station_reports, dispatch, LE sectors
016_emergency_management.sql    — evacuation routes, shelters, hazmat routes, critical infra
017_facilities.sql              — facilities (point anchor), facility_areas (polygon)
018_education.sql               — school locations, school zones
019_recreation.sql              — parks, trails, open space
020_solid_waste.sql             — landfill boundary, cells, leachate, gas, monitoring wells, recycling centers
021_census.sql                  — tracts, block groups, blocks, redistricting
022_basemap.sql                 — building footprints, contours, lidar_tiles catalog, elevation surfaces
023_web_views.sql               — all _web views (valid_to IS NULL + ST_Transform 4326)
024_triggers.sql                — BEFORE UPDATE triggers on all tables
```
```

---

## Step 2 — Update `core/schema/migrations/001_create_schemas.sql`

Replace the existing file content. The schema list must match `SCHEMA_NAMES.md` exactly.

**Find:** every `CREATE SCHEMA IF NOT EXISTS` block  
**Replace the entire schema + comment block section** with the following 21-schema set:

```sql
-- =============================================================================
-- TerraCiv — 001_create_schemas.sql
-- Creates all 21 database schemas and enables required extensions
-- Idempotent: safe to run multiple times
-- Schema count: 21 — see core/SCHEMA_NAMES.md for canonical registry
-- =============================================================================

CREATE EXTENSION IF NOT EXISTS postgis;
CREATE EXTENSION IF NOT EXISTS postgis_topology;

-- Verify SRID 6576 is present (required storage CRS)
DO $$
BEGIN
    IF NOT EXISTS (SELECT 1 FROM spatial_ref_sys WHERE srid = 6576) THEN
        RAISE EXCEPTION 'SRID 6576 (NAD83(2011) Tennessee State Plane) not found in spatial_ref_sys';
    END IF;
END $$;

-- -------------------------------------------------
-- Schema creation — dependency order
-- ref must be first; cadastral second; all others follow
-- -------------------------------------------------

CREATE SCHEMA IF NOT EXISTS ref;
COMMENT ON SCHEMA ref IS
    'Shared lookup/domain tables and entity registries used across all schemas. '
    'Replaces ESRI coded value domains. Loads first — all schemas depend on it.';

CREATE SCHEMA IF NOT EXISTS cadastral;
COMMENT ON SCHEMA cadastral IS
    'Parcels, CAMA assessment data, and addresses. '
    'FK backbone: parcel_id CHAR(16) is the primary cross-schema join key.';

CREATE SCHEMA IF NOT EXISTS administrative;
COMMENT ON SCHEMA administrative IS
    'Legally binding boundaries and districts: city limits, UGB, zoning districts, '
    'overlay districts (post-ordinance), historic districts, special districts, voting districts. '
    'Rule: contains only layers whose status derives from a passed ordinance or recorded instrument.';

CREATE SCHEMA IF NOT EXISTS planning;
COMMENT ON SCHEMA planning IS
    'Proposed and draft regulatory layers: land use classifications, overlay districts '
    'under study, planning area boundaries, historic zoning archive, annexation history, plats. '
    'Rule: layers migrate to administrative when adopted; valid_to is set on the planning record.';

CREATE SCHEMA IF NOT EXISTS transportation;
COMMENT ON SCHEMA transportation IS
    'Road centerlines, maintenance overlay, edge of pavement, curb lines, '
    'sidewalks, crosswalks, traffic signals, and airport surface references.';

CREATE SCHEMA IF NOT EXISTS aeronautical;
COMMENT ON SCHEMA aeronautical IS
    'Airport operations: runways, taxiways, aprons, approach/departure zones, '
    'obstruction surfaces, noise contours, NAVAIDs, FAA airspace boundaries. '
    'Town operates Greeneville-Greene County Municipal Airport. '
    'Airport overlay district → administrative.overlay_districts once adopted by ordinance.';

CREATE SCHEMA IF NOT EXISTS hydrography;
COMMENT ON SCHEMA hydrography IS
    'Streams, water bodies, NHD water areas and water lines. NSDI standard theme.';

CREATE SCHEMA IF NOT EXISTS flood;
COMMENT ON SCHEMA flood IS
    'FEMA flood hazard areas, FIRM panels, BFE lines, and flood hazard lines. '
    'Standalone schema — distinct regulatory character from hydrography.';

CREATE SCHEMA IF NOT EXISTS environment;
COMMENT ON SCHEMA environment IS
    'Protected areas (Cherokee National Forest, conservation easements), soils (SSURGO), '
    'wetlands (NWI), brownfields, and tree canopy. Read-only regulatory reference data.';

CREATE SCHEMA IF NOT EXISTS utilities_water;
COMMENT ON SCHEMA utilities_water IS
    'GWC water distribution infrastructure: mains, hydrants, valves, laterals, pump stations. '
    'Greeneville Water Commission is authoritative. Pump stations remain here (external org).';

CREATE SCHEMA IF NOT EXISTS utilities_sewer;
COMMENT ON SCHEMA utilities_sewer IS
    'GWC wastewater collection: gravity and pressurized mains, manholes, pumps, '
    'cleanouts, and laterals. GWC owns all sewer infrastructure.';

CREATE SCHEMA IF NOT EXISTS utilities_storm;
COMMENT ON SCHEMA utilities_storm IS
    'Stormwater infrastructure: storm drains, structures, culverts, ditches, '
    'and stormwater pump stations. Public Works source data.';

CREATE SCHEMA IF NOT EXISTS utilities_electric;
COMMENT ON SCHEMA utilities_electric IS
    'GEA electrical infrastructure: street lights, utility poles, substations, '
    'substation fenced areas, fiber cable, and LED upgrade index. '
    'Renamed from energy. A peer utilities_gas schema would hold gas data if acquired.';

CREATE SCHEMA IF NOT EXISTS public_safety;
COMMENT ON SCHEMA public_safety IS
    'Fire and police operational data: response zones, station locations (FK to facilities), '
    'fire station attributes, fire station periodic reports, dispatch zones, '
    'law enforcement sectors, police facilities.';

CREATE SCHEMA IF NOT EXISTS emergency_management;
COMMENT ON SCHEMA emergency_management IS
    'Emergency preparedness layers: evacuation routes, public shelter locations '
    '(FK to facilities), hazmat transport routes, and critical infrastructure sites. '
    'Distinct from public_safety — preparedness and planning, not day-to-day operations.';

CREATE SCHEMA IF NOT EXISTS facilities;
COMMENT ON SCHEMA facilities IS
    'Physical asset anchor for all town-managed facilities. '
    'facilities.facilities: POINT — location anchor, FK target for all domain extension tables. '
    'facilities.facility_areas: MULTIPOLYGON — property boundaries and building footprints. '
    'No geometry in extension tables — they FK to facilities.facilities for location.';

CREATE SCHEMA IF NOT EXISTS education;
COMMENT ON SCHEMA education IS
    'Schools, school zones, and future educational facilities. '
    'Renamed from schools. Expandable to libraries, vocational campuses, higher education.';

CREATE SCHEMA IF NOT EXISTS recreation;
COMMENT ON SCHEMA recreation IS
    'Parks (polygon boundaries), trails, greenways, and open space. '
    'Renamed from parks. Recycling centers moved to solid_waste schema.';

CREATE SCHEMA IF NOT EXISTS solid_waste;
COMMENT ON SCHEMA solid_waste IS
    'Landfill enterprise and waste infrastructure: landfill boundary, disposal cells, '
    'leachate collection, gas collection, groundwater monitoring wells, buffer zones, '
    'TDEC permit areas, and recycling centers (moved from recreation).';

CREATE SCHEMA IF NOT EXISTS census;
COMMENT ON SCHEMA census IS
    'US Census Bureau geographies: tracts, block groups, blocks, redistricting layers. '
    'Clipped to Greene County AOI before load. USCB is authoritative.';

CREATE SCHEMA IF NOT EXISTS basemap;
COMMENT ON SCHEMA basemap IS
    'Derived spatial reference layers: building footprints (Struct_Poly_FEMA and local LiDAR), '
    'elevation contours, LiDAR tile catalog (file paths — raw point clouds NOT stored in PostGIS), '
    'and elevation surfaces. Reference data, not operational municipal data.';
```

**Also update the migration file list comment** at the top or in a header section to
reference files `001` through `024` (replacing the old `001`–`017` list).

---

## Step 3 — Update `notes/Schema_Design_Progress_Report.md`

### 3a — Update the header status block

Find:
```
> **Status:** Schema architecture complete — 4 open questions remain before DDL can be written
```
Replace with:
```
> **Status:** Schema architecture complete and finalized. 21 schemas locked.
> Architecture updated from original 14-schema design. See `core/SCHEMA_NAMES.md`
> for canonical schema registry. Ready for DDL migration writing.
```

### 3b — Update Section 5 "Schema Namespace Architecture"

Replace the entire 14-schema list with the 21-schema table below:

```
terraciv_greeneville — 21 PostgreSQL Schemas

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
education               Schools, school zones (expandable to libraries, higher ed)
recreation              Parks (polygons), trails, open space
solid_waste             Landfill enterprise, recycling centers, waste infrastructure
census                  Tracts, block groups, blocks, redistricting
basemap                 Building footprints, contours, LiDAR tile catalog, surfaces
```

### 3c — Update the `schools` table inventory section

Rename heading from `### \`schools\`` to `### \`education\``  
Rename table references from `schools.school_locations` to `education.school_locations`  
Rename table references from `schools.school_zones` to `education.school_zones`

### 3d — Update the `parks` table inventory section

Rename heading from `### \`parks\`` to `### \`recreation\``  
Rename table reference `parks.parks` to `recreation.parks`  
Remove `parks.recycling_centers` from this section entirely.  
Add note: `recycling_centers moved to solid_waste.recycling_centers`

### 3e — Replace `energy` with `utilities_electric`

Find all occurrences of `energy` used as a schema name (not the word "energy" in prose).  
Replace schema-qualified references:  
- `energy.` → `utilities_electric.`  
- Heading `### \`energy\`` → `### \`utilities_electric\``

### 3f — Add new schema sections (append after `census`)

Add the following new schema inventory sections:

```markdown
### `planning`
| Table | Geom | Source | Features |
|---|---|---|---|
| `planning.land_use_classifications` | MULTIPOLYGON | landUseMappingGdb — GreeneCo_LandUse_08_2023 | 43,253 |
| `planning.overlay_districts` | MULTIPOLYGON / LINESTRING | landUseMappingGdb — Gateway_Overlay_Districts (proposed) | varies |
| `planning.historic_districts` | POLYGON / LINESTRING | GreenevilleData.gdb OLD — NRHDB, MSPAB | 2 |
| `planning.historic_zoning` | MULTIPOLYGON | GreenevilleData.gdb OLD — HistoricZoning | 1 |
| `planning.annexations` | MULTIPOLYGON | future | — |

**Note:** `planning.historic_districts` and `planning.overlay_districts` are the
pre-adoption home. Once adopted by ordinance, records migrate to
`administrative.historic_districts` or `administrative.overlay_districts`.

---

### `aeronautical`
| Table | Geom | Source | Features |
|---|---|---|---|
| `aeronautical.airport_boundary` | MULTIPOLYGON | landUseMappingGdb — airport area | 2 |
| `aeronautical.runways` | MULTIPOLYGON | USGS Shapefiles — Trans_AirportRunway (clip to AOI) | TBD |
| `aeronautical.taxiways` | MULTIPOLYGON | future | — |
| `aeronautical.approach_zones` | MULTIPOLYGON | FAA / future | — |
| `aeronautical.airspace_boundaries` | MULTIPOLYGON | FAA / future | — |
| `aeronautical.navaids` | POINT | FAA / future | — |

---

### `environment`
| Table | Geom | Source | Features |
|---|---|---|---|
| `environment.protected_areas` | MULTIPOLYGON | USFS — Cherokee_National_Forest.shp (reproject 3857→6576) | 2 |
| `environment.soils` | MULTIPOLYGON | USDA SSURGO (future) | — |
| `environment.wetlands` | MULTIPOLYGON | USFWS NWI (future) | — |
| `environment.brownfields` | POINT | EPA (future) | — |
| `environment.tree_canopy` | MULTIPOLYGON | future LiDAR-derived | — |

---

### `emergency_management`
| Table | Geom | Source | Features |
|---|---|---|---|
| `emergency_management.evacuation_routes` | MULTILINESTRING | future | — |
| `emergency_management.shelter_locations` | POINT | future (FK to facilities.facilities) | — |
| `emergency_management.hazmat_routes` | MULTILINESTRING | future | — |
| `emergency_management.critical_infrastructure` | POINT | future | — |

---

### `facilities`
| Table | Geom | Source | Features |
|---|---|---|---|
| `facilities.facilities` | POINT | manual / GFD.gdb stations, GPD.gdb locations, town records | TBD |
| `facilities.facility_areas` | MULTIPOLYGON | LiDAR-derived footprints, manual survey | TBD |

**Key design:** `facilities.facilities` is the FK target for domain extension tables:
- `public_safety.fire_stations` → `facility_id` FK (operational attributes)
- `public_safety.fire_station_reports` → `facility_id` FK (immutable periodic snapshots)
- `public_safety.police_stations` → `facility_id` FK

---

### `solid_waste`
| Table | Geom | Source | Features |
|---|---|---|---|
| `solid_waste.landfill_boundary` | MULTIPOLYGON | TDEC permit / local data | TBD |
| `solid_waste.disposal_cells` | MULTIPOLYGON | operational records | TBD |
| `solid_waste.leachate_collection` | MULTILINESTRING + POINT | operational records | TBD |
| `solid_waste.gas_collection` | POINT | operational records | TBD |
| `solid_waste.monitoring_wells` | POINT | operational records | TBD |
| `solid_waste.buffer_zones` | MULTIPOLYGON | TDEC permit | TBD |
| `solid_waste.permit_areas` | MULTIPOLYGON | TDEC — temporal | TBD |
| `solid_waste.recycling_centers` | POINT | Novo GeoJSON — Recycling_Centers (moved from recreation) | 7 |

---

### `basemap`
| Table | Geom | Source | Features |
|---|---|---|---|
| `basemap.building_footprints` | MULTIPOLYGON | USGS Struct_Poly_FEMA (clip to AOI) | subset of ~550K |
| `basemap.contours` | MULTILINESTRING | hardin_park.gdb — hardin_2ft_cont (EPSG:6576 ✓) | 440 |
| `basemap.lidar_tiles` | POLYGON | future LiDAR acquisition — catalog table, file paths only | — |
| `basemap.elevation_surfaces` | rast | future GeoTIFF-sourced DEM/DSM | — |

**Critical:** Raw LiDAR `.las`/`.laz` files are NOT stored in PostGIS.
`basemap.lidar_tiles` is a spatial catalog — one row per tile, with the tile footprint
polygon and a `file_path` column pointing to the file on disk or object storage.
```

### 3g — Update Section 6 "DDL Migration Files to Write"

Replace the existing file list (001–017) with the updated 001–024 list from
`SCHEMA_NAMES.md` Step 1.

### 3h — Update Section 7 "Cross-Schema Relationship Map"

Add these new FK relationships to the existing map:

```
facilities.facilities (facility_id)
    ← public_safety.fire_stations       (facility_id FK, 1:1)
    ← public_safety.fire_station_reports (facility_id FK, many per facility)
    ← public_safety.police_stations     (facility_id FK, 1:1)
    ← emergency_management.shelter_locations (facility_id FK)
    ← facilities.facility_areas         (facility_id FK, many per facility)

ref.organizations (org_code)
    ← source_agency column in EVERY table (TEXT FK)
```

---

## Step 4 — Update `notes/# TerraCiv — DDL Handoff Report.MD`

### 4a — Update Section 4 "Schema Namespace" or equivalent schema list

Replace the 14-schema list with the 21-schema list from SCHEMA_NAMES.md.

### 4b — Update Section 6 "DDL Migration Files to Write"

Replace the old `001`–`017` file list with the updated `001`–`024` list.
Key additions:
- `005_planning.sql` — new schema
- `007_aeronautical.sql` — new schema
- `010_environment.sql` — new schema
- `016_emergency_management.sql` — new schema
- `017_facilities.sql` — new schema
- `020_solid_waste.sql` — new schema
- `022_basemap.sql` — new schema
- Renumbered: `energy.sql` → `014_utilities_electric.sql`
- Renumbered: `schools.sql` → `018_education.sql`
- Renumbered: `parks.sql` → `019_recreation.sql`
- Web views: `023_web_views.sql`
- Triggers: `024_triggers.sql`

### 4c — Update Section 3 "Key Design Decisions" locked decisions table

Add these rows:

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

### 4d — Update the cross-schema FK map

Add the new FK relationships from Step 3h above.

---

## Step 5 — Update `notes/TerraCiv_Architecture_Update_Instructions.md`

### 5a — Update Prompt 6 ("Write `001_create_schemas.sql`")

Replace the inline SQL in this prompt with the 21-schema SQL from Step 2 above.
The prompt must instruct the developer to create 21 schemas, not 14.

### 5b — Update consistency check rules (Prompt 7)

Find `RULE 4 — SCHEMA COUNT` and update:
```
RULE 4 — SCHEMA COUNT
- All documents must agree on 21 schemas (updated from 14)
- 001_create_schemas.sql must create exactly 21 schemas
- Schema names must match SCHEMA_NAMES.md exactly
- Renamed schemas: energy→utilities_electric, schools→education, parks→recreation
- New schemas: planning, aeronautical, environment, emergency_management,
  facilities, solid_waste, basemap
```

Find `RULE 5 — MIGRATION FILE LIST` and update:
```
RULE 5 — MIGRATION FILE LIST
- DDL Handoff Section 6 should list 001 through 024 (updated from 017)
- 023_web_views.sql replaces 016_web_views.sql
- 024_triggers.sql replaces 017_triggers.sql
- New schema files: 005, 007, 010, 016, 017, 020, 022
```

---

## Step 6 — Update `notes/TerraCiv_Software_Manager_Status_Report.md`

### 6a — Update the "What is being built" table

Find:
```
| **Structure** | **14 PostgreSQL schemas** ...
```
Replace with:
```
| **Structure** | **21 PostgreSQL schemas** separating domains — see `core/SCHEMA_NAMES.md` for full registry |
```

### 6b — Update the Phase status table

Find the DDL row:
```
| **2 — DDL (SQL migrations)** | **In progress (early)** | `001_create_schemas.sql` ...
```
Update the Notes column:
```
Architecture updated to 21 schemas. `001_create_schemas.sql` must be regenerated.
`002`–`024` and `024_triggers.sql` are not yet written.
```

### 6c — Update "Key reference files" table

Add a row:
```
| `core/SCHEMA_NAMES.md` | Canonical schema name registry — single source of truth for all 21 schema names |
```

---

## Step 7 — Verify No Stale References Remain

Run the following grep patterns. Each should return zero hits inside SQL and YAML
files. Markdown hits in documentation that you have not yet updated indicate missed
edits.

```bash
# These old schema names should not appear in any .sql or .yaml file
grep -rn "\benergy\b"  --include="*.sql" --include="*.yaml" .
grep -rn "\bschools\b" --include="*.sql" --include="*.yaml" .
grep -rn "\bparks\b"   --include="*.sql" --include="*.yaml" .

# These counts should now read 21 everywhere
grep -rn "14 schema\|14 PostgreSQL schema" --include="*.md" --include="*.MD" .

# Confirm new schemas appear in 001_create_schemas.sql
grep "solid_waste\|aeronautical\|facilities\|basemap\|planning\|environment\|emergency_management" \
  core/schema/migrations/001_create_schemas.sql
```

Expected results:
- `energy`, `schools`, `parks` in `.sql`/`.yaml` → **0 hits**
- `14 schema` in docs → **0 hits** (all replaced with 21)
- New schema names in `001_create_schemas.sql` → **7 hits** (one per new schema)

---

## Step 8 — Commit

Commit all changes in a single atomic commit:

```bash
git add core/SCHEMA_NAMES.md
git add core/schema/migrations/001_create_schemas.sql
git add notes/Schema_Design_Progress_Report.md
git add notes/TerraCiv_Architecture_Update_Instructions.md
git add "notes/# TerraCiv — DDL Handoff Report.MD"
git add notes/TerraCiv_Software_Manager_Status_Report.md

git commit -m "arch: finalize 21-schema architecture — rename and add schemas

Renames:
  energy → utilities_electric
  schools → education
  parks → recreation

New schemas (7):
  planning, aeronautical, environment, emergency_management,
  facilities, solid_waste, basemap

Key decisions locked:
  - administrative vs planning split rule
  - facilities supertype/subtype pattern
  - fire_station_reports temporal reporting table
  - LiDAR tile catalog pattern (no raw point clouds in PostGIS)
  - ref.organizations replaces free-text source_agency
  - recycling_centers moved to solid_waste

Created core/SCHEMA_NAMES.md as canonical schema registry.
Updated 001_create_schemas.sql to 21 schemas.
Updated all notes/*.md to reflect final architecture.

DDL migration files 002-024 not yet written — next phase."

git tag schema-names-v1
```

---

## Step 9 — Documentation File Audit (Notes Repo)

### Files to KEEP as-is (authoritative, still accurate after above edits)

| File | Status | Reason |
|---|---|---|
| `notes/tog_gis_inventory.MD` | **Keep — update section 8 schema domain map only** | Phase 1 inventory is authoritative. Only the schema name table in §8 needs updating to 21 schemas. |
| `notes/Schema_Design_Progress_Report.md` | **Keep — updated in Steps 3a–3h above** | Core design reference. |
| `notes/# TerraCiv — DDL Handoff Report.MD` | **Keep — updated in Steps 4a–4d above** | Locked decisions are the DDL contract. |
| `notes/LGIM_Design_Infrastructure.md` | **Keep — no changes needed** | Reference-only document describing LGIM pattern. Not a source of schema names. No stale references. |
| `framework-training-guidance-document.pdf` | **Keep — no changes needed** | NSDI/FGDC reference. Static standard document. |

### Files to RETIRE / CONSOLIDATE

| File | Recommendation | Reason |
|---|---|---|
| `notes/TerraCiv_Architecture_Update_Instructions.md` | **Retire after DDL phase begins** | This file was a one-time runbook for aligning cursor prompts during schema design. Once `001_create_schemas.sql` is written and verified, this file's job is done. Archive to `notes/archive/` or delete. Do not delete before Step 8 is complete — it is still referenced in Step 5 of this document. |
| `notes/TerraCiv_Software_Manager_Status_Report.md` | **Keep but mark as living document** | Add a header note: `> Last updated: [date]. Regenerate before each project milestone review.` It goes stale quickly as phases advance. |

### Suggested Rename

| Current Filename | Suggested Rename | Reason |
|---|---|---|
| `notes/# TerraCiv — DDL Handoff Report.MD` | `notes/TerraCiv_DDL_Handoff_Report.md` | The `#` prefix and `.MD` extension are non-standard. `#` at the start of a filename causes problems with bash glob patterns and some git clients. Lowercase `.md` is the repo convention. |

To rename safely:
```bash
git mv "notes/# TerraCiv — DDL Handoff Report.MD" notes/TerraCiv_DDL_Handoff_Report.md
```
Then update any `SCHEMA_NAMES.md` or README references to use the new filename.

---

## Acceptance Criteria

Before proceeding to DDL writing, verify all of the following:

- [ ] `core/SCHEMA_NAMES.md` exists and lists all 21 schemas
- [ ] `core/schema/migrations/001_create_schemas.sql` creates exactly 21 schemas
- [ ] `grep -c "CREATE SCHEMA" core/schema/migrations/001_create_schemas.sql` returns `21`
- [ ] `grep -rn "\benergy\b" --include="*.sql" --include="*.yaml" .` returns 0 hits
- [ ] `grep -rn "\bschools\b" --include="*.sql" --include="*.yaml" .` returns 0 hits
- [ ] `grep -rn "\bparks\b" --include="*.sql" --include="*.yaml" .` returns 0 hits
- [ ] `grep -rn "14 schema" --include="*.md" --include="*.MD" .` returns 0 hits
- [ ] All 7 new schema names appear in `001_create_schemas.sql`
- [ ] All 5 notes files have been updated (or confirmed unchanged)
- [ ] Git commit tagged `schema-names-v1`
- [ ] DDL Handoff Report filename starts with `TerraCiv_` (no `#` prefix)

---

*Generated from TerraCiv architecture session — May 2026*  
*Next step after acceptance: write `002_ref_lookups.sql` starting with `ref.organizations` seed data*
