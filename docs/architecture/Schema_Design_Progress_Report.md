# TerraCiv — Schema Design Progress Report
## Phase 2: PostGIS Database Schema Design

> **Session Date:** April 18, 2026
> **Status:** Schema architecture complete and finalized. 23 schemas locked.
> Architecture updated from original 14-schema design. See `db/SCHEMA_NAMES.md`
> for canonical schema registry. Ready for DDL migration writing.
> **Next Phase:** Write DDL migrations (002–024) → begin ETL pipeline (Phase 3)

---

## 1. Project Context

**TerraCiv** is a reusable PostGIS GIS framework for municipal governments, structured as a single
repository with a strict `core/` vs. `deployments/` separation. The first deployment is the
**Town of Greeneville, Tennessee**.

- **Database:** `terraciv_greeneville` (PostgreSQL 16 + PostGIS 3.4)
- **Repository:** `OneDrive - TOWN OF GREENEVILLE\code\repos\terraciv`
- **Notes repo:** `OneDrive - TOWN OF GREENEVILLE\code\repos\terraciv-notes`
- **Phase 1 (inventory):** Complete — documented in `tog_gis_inventory.MD`
- **Phase 2 (schema design):** Architecture complete, DDL not yet written

**Inventory totals:** ~2,100 layers, 87M+ features, 8 departments + external reference data

---

## 2. All Design Decisions — Locked In

The following decisions were confirmed during the schema design session and are final.

| # | Question | Decision |
|---|---|---|
| 1 | Water Commission CRS (EPSG:8778) | **Reproject all GWC data → EPSG:6576** before loading |
| 2 | Parcel primary key strategy | **`gid SERIAL` surrogate PK** + county PARID as `parcel_id CHAR(16) UNIQUE NOT NULL` — fixed-width, spaces preserved |
| 3 | GWC `__ATTACH` binary attachment tables | **Drop entirely** — load location + attributes only, no photos/documents |
| 4 | Geometry storage CRS | **Store native EPSG:6576**, serve EPSG:4326 via web-facing views |
| 5 | Temporal versioning | **Simple `valid_from` / `valid_to`** — NULL `valid_to` = current record |
| 6 | Database isolation | **One database**, separated by PostgreSQL schemas per domain |
| 7 | Student demographics geocoded points | **Excluded entirely** — PII liability, data is out of date |
| 8 | MSPAB layer (OLD folder) | **Include** — confirmed current data, identified as Main Street Protective Area Boundary |
| 9 | Parcel dataset scope | **Full Greene County dataset** (43,134 features, Jan 2025 vintage) |
| 10 | Sewer system ownership | **Water Commission owns ALL sewer** — Public Works `Sanitary_Lines` migrates to `utilities_sewer` schema |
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

## 3. Standard Columns — Every Table

Every table in the database, without exception, carries these 7 audit/provenance columns:

```sql
source_agency   TEXT         NOT NULL,  -- references ref.organizations(org_code)
source_dataset  TEXT         NOT NULL,  -- e.g. 'GWC.gdb' or 'Novo Export GeoJSON'
source_crs      INTEGER,               -- EPSG code before reprojection (e.g. 8778)
source_date     DATE,                  -- vintage date of the source data
valid_from      TIMESTAMPTZ  NOT NULL DEFAULT now(),
valid_to        TIMESTAMPTZ,           -- NULL = current record; set on supersede
updated_at      TIMESTAMPTZ  NOT NULL DEFAULT now()
```

---

## 4. Standard Design Patterns

### Primary Key + Natural Key
```sql
gid          SERIAL PRIMARY KEY,          -- integer surrogate (GIS tool compatibility)
<entity>_id  TEXT UNIQUE NOT NULL,        -- natural key (county PIN, feature ID, etc.)
                                           -- UNIQUE constraint creates B-tree index automatically
```

### Geometry Storage
```sql
-- All tables use typed geometry, no generic GEOMETRY columns
geom  GEOMETRY(MULTIPOLYGON, 6576)    -- polygonal features
geom  GEOMETRY(MULTILINESTRING, 6576) -- linear features
geom  GEOMETRY(POINT, 6576)           -- point features

-- Every geometry column gets a GiST index
CREATE INDEX ON <schema>.<table> USING GIST (geom);

-- Web-facing views: current records only, single geometry in WGS84
-- Explicitly list columns to avoid exposing two geometry columns
-- (web clients like GeoServer/pg_tileserv auto-detect geometry columns)
CREATE VIEW <schema>.<table>_web AS
SELECT gid, <entity>_id,
       -- list domain-specific columns here, omit audit columns if desired
       source_agency, source_dataset,
       ST_Transform(geom, 4326) AS geom
FROM <schema>.<table>
WHERE valid_to IS NULL;
```

### Lookup Table Pattern (replaces ESRI domains)
```sql
CREATE TABLE ref.<domain>_lkp (
    code        TEXT PRIMARY KEY,
    description TEXT NOT NULL,
    active      BOOLEAN NOT NULL DEFAULT true
);
-- Referenced as: some_column TEXT REFERENCES ref.<domain>_lkp(code)
```

### Geometry Validity Enforcement
```sql
-- Every polygon and linestring table gets a validity constraint.
-- Use NOT VALID during bulk ETL loads for performance, then validate after.
ALTER TABLE <schema>.<table>
    ADD CONSTRAINT chk_<table>_geom_valid
    CHECK (ST_IsValid(geom)) NOT VALID;

-- After ETL load completes:
ALTER TABLE <schema>.<table>
    VALIDATE CONSTRAINT chk_<table>_geom_valid;
```

### Temporal Uniqueness (Current Record Guard)
```sql
-- Prevents duplicate "current" records for the same entity.
-- Applied to backbone tables: parcels, addresses, road_centerlines.
CREATE UNIQUE INDEX uq_<table>_current
    ON <schema>.<table> (<entity>_id)
    WHERE valid_to IS NULL;
```

---

## 5. Schema Namespace Architecture

23 PostgreSQL schemas in `terraciv_greeneville`:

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

## 6. Full Table Inventory by Schema

### `ref` — Shared Lookups
| Table | Purpose |
|---|---|
| `ref.street_types` | St, Ave, Blvd, Dr, Ln, Rd… |
| `ref.street_directions` | N, S, E, W, NE, NW, SE, SW |
| `ref.road_class` | Local, Collector, Arterial, Highway |
| `ref.pipe_materials` | PVC, DI, CI, AC, CL, HDPE… |
| `ref.zoning_codes` | All zone codes + descriptions |
| `ref.flood_zones` | AE, X, AH, AO, VE… |
| `ref.parcel_class` | Residential, Commercial, Industrial, Agricultural, Exempt, ROW |
| `ref.unit_types` | Apt, Ste, Unit, Bldg… |
| `ref.feature_status` | Active, Inactive, Abandoned, Proposed, Retired |
| `ref.organizations` | Canonical org registry — replaces free-text `source_agency` |
| `ref.municipalities` | Registry of municipalities in address/boundary data |
| `ref.coordinate_systems` | CRS registry by alias (STORAGE=6576, WEB=4326, SOURCE_GWC=8778) |

---

### `cadastral` — Backbone Schema
| Table | Geom | Source | Features |
|---|---|---|---|
| `cadastral.parcels` | MULTIPOLYGON | greenecounty_1_29_25.gdb — Parcels | 43,134 |
| `cadastral.parcels_cama` | *(no geom)* | greenecounty_1_29_25.gdb — Parcels_CAMA_A | 43,134 |
| `cadastral.addresses` | POINT | landUseMappingGdb — Addresses_911 (clipped to city limits) | ~city-limit subset |

**Key columns — `cadastral.parcels`:**
```sql
gid          SERIAL PRIMARY KEY,
parcel_id    CHAR(16) UNIQUE NOT NULL
             CHECK (length(trim(trailing ' ' from parcel_id)) >= 12),
             -- Greene County PARID, fixed-width 16 chars, spaces significant
owner_name1  TEXT,
owner_name2  TEXT,
site_address TEXT,
legal_desc   TEXT,
deed_book    TEXT,
deed_page    TEXT,
acreage      NUMERIC(14,6),
shape_area   NUMERIC(18,4),
shape_length NUMERIC(18,4),
parcel_class TEXT REFERENCES ref.parcel_class(code),
-- + 7 standard audit columns
geom         GEOMETRY(MULTIPOLYGON, 6576) NOT NULL
```

**Key columns — `cadastral.parcels_cama`** *(separate table — different county refresh cycle):*
```sql
gid          SERIAL PRIMARY KEY,
parcel_id    TEXT NOT NULL REFERENCES cadastral.parcels(parcel_id),
tax_year     SMALLINT,
land_val     NUMERIC(14,2),
improv_val   NUMERIC(14,2),
total_val    NUMERIC(14,2),
owner_name1  TEXT,
owner_name2  TEXT,
use_code     TEXT,
zoning_code  TEXT REFERENCES ref.zoning_codes(code),
nbhd_code    TEXT,
year_built   SMALLINT,
bldg_sqft    NUMERIC(14,2),
num_units    SMALLINT
-- + 7 standard audit columns, NO geometry
```

---

### `administrative` — Legally Binding Boundaries & Districts
| Table | Geom | Source | Features |
|---|---|---|---|
| `administrative.boundaries` | MULTIPOLYGON | GreenevilleData.gdb city limits + UGB layers | ~10 |
| `administrative.zoning_districts` | MULTIPOLYGON | GreenevilleData.gdb — Zoning | 131 |
| `administrative.overlay_districts` | MULTIPOLYGON | legally adopted overlays (gateway once passed, flood, historic) | varies |
| `administrative.historic_districts` | POLYGON / LINESTRING | NRHDB, MSPAB (legally designated) | 2 |
| `administrative.voting_districts` | MULTIPOLYGON | Redistricting Jan2024 — wards, precincts, commission districts | varies |

**`administrative.boundaries`** uses a `boundary_type` discriminator column:
- Values: `'city_limits'`, `'ugb'`, `'county'`, `'state'`
- `jurisdiction` column: `'Greeneville'`, `'Baileyton'`, `'Mosheim'`, `'Tusculum'`, `'Greene County'`

**Note:** `administrative.special_districts` from original design is replaced by:
- `administrative.overlay_districts` — all legally binding overlays
- `administrative.historic_districts` — NRHDB, MSPAB (legally designated)

---

### `transportation` — Road Network
| Table | Geom | Source | Features |
|---|---|---|---|
| `transportation.road_centerlines` | MULTILINESTRING | Novo GeoJSON — Greeneville_911Centerlines | 1,758 |
| `transportation.road_maintenance` | MULTILINESTRING | Novo GeoJSON — greeneville_rds_maintenance | 1,758 |
| `transportation.edge_of_pavement` | MULTILINESTRING | Novo GeoJSON — EOP.geojson | 1,148 |
| `transportation.curb_lines` | MULTILINESTRING | Novo GeoJSON — curb.geojson | 1,148 |
| `transportation.sidewalks` | MULTILINESTRING | Novo GeoJSON — Sidewalks.geojson | 204 |
| `transportation.crosswalks` | MULTILINESTRING | Novo GeoJSON — Crosswalks (5 lines) | 5 |
| `transportation.traffic_signals` | POINT | Novo GeoJSON — TrafficLights | 33 |

**Design note:** `road_maintenance` is a **separate table** joined to `road_centerlines` via `road_id`
FK — not merged columns — because they have different operational owners and refresh cycles.

---

### `hydrography`
| Table | Geom | Source | Features |
|---|---|---|---|
| `hydrography.water_areas` | MULTIPOLYGON | Hydrology.gdb — s_wtr_ar | 6,967 |
| `hydrography.water_lines` | MULTILINESTRING | Hydrology.gdb — s_wtr_ln | 3,229 |
| `hydrography.streams` | MULTILINESTRING | Hydrology.gdb — TOG_Streams | 211 |
| `hydrography.water_bodies` | MULTIPOLYGON | Hydrology.gdb — Nolichucky (1) + Richland_Creek (10) | 11 |

---

### `flood` — FEMA Layers
| Table | Geom | Source | Features |
|---|---|---|---|
| `flood.flood_hazard_areas` | MULTIPOLYGON | Hydrology.gdb — s_fld_haz_ar | 210 |
| `flood.firm_panels` | MULTIPOLYGON | Hydrology.gdb — s_firm_pan | 44 |
| `flood.bfe_lines` | MULTILINESTRING | Hydrology.gdb — s_bfe | 79 |
| `flood.flood_hazard_lines` | MULTILINESTRING | Hydrology.gdb — s_fld_haz_ln | 607 |

**FK chain:** `flood_hazard_areas.firm_panel_id → firm_panels(panel_id)`,
`bfe_lines.firm_panel_id → firm_panels(panel_id)`

---

### `utilities_water` — GWC Water Infrastructure
| Table | Geom | Source | Features |
|---|---|---|---|
| `utilities_water.water_mains` | MULTILINESTRING | GWC.gdb — Water_Mains | 2,408 |
| `utilities_water.water_hydrants` | POINT | GWC.gdb — Water_Hydrants | 1,166 |
| `utilities_water.water_valves` | POINT | GWC.gdb — WaterValves (738 attach records dropped) | 2,216 |
| `utilities_water.water_laterals` | MULTILINESTRING | GWC.gdb — wLateralLine_Merge (14 attach records dropped) | 144 |
| `utilities_water.network_structures` | POINT | GWC.gdb — Water_Network_Structures | 6 |
| `utilities_water.pump_stations` | MULTIPOLYGON | GWC.gdb — Pump_stations | 25 |

**Network connectivity FKs:**
- `water_hydrants.main_id → water_mains(main_id)`
- `water_valves.main_id → water_mains(main_id)`
- `water_laterals.main_id → water_mains(main_id)`
- `water_laterals.parcel_id → cadastral.parcels(parcel_id)`

---

### `utilities_sewer` — GWC Sewer Infrastructure (owns ALL sewer)
| Table | Geom | Source | Features |
|---|---|---|---|
| `utilities_sewer.gravity_mains` | MULTILINESTRING | GWC.gdb — Sewer_Gravity_Mains | 3,459 |
| `utilities_sewer.pressurized_mains` | MULTILINESTRING | GWC.gdb — Sewer_Pressurized_Mains | 24 |
| `utilities_sewer.manholes` | POINT | GWC.gdb — Sanitary_Sewer_Manholes | 3,462 |
| `utilities_sewer.pumps` | POINT | GWC.gdb — Sanitary_Sewer_Pumps | 55 |
| `utilities_sewer.cleanouts` | POINT | GWC.gdb — ssCleanOut | 51 |
| `utilities_sewer.laterals` | MULTILINESTRING | GWC.gdb ssLateralLine + PW Sanitary_Lines | 29 + 184 |

**Network connectivity FKs:**
- `gravity_mains.us_manhole_id → manholes(manhole_id)` (upstream)
- `gravity_mains.ds_manhole_id → manholes(manhole_id)` (downstream)
- `cleanouts.parcel_id → cadastral.parcels(parcel_id)`
- `laterals.parcel_id → cadastral.parcels(parcel_id)`

**Note:** Public Works `Sanitary_Lines` (184 lines) migrates here per ownership decision.

---

### `utilities_storm` — Stormwater (Public Works)
| Table | Geom | Source | Features |
|---|---|---|---|
| `utilities_storm.storm_drains` | MULTILINESTRING | Novo GeoJSON — Storm_Drains | 1,635 |
| `utilities_storm.storm_structures` | POINT | Novo GeoJSON — Storm_Structure | 1,453 |
| `utilities_storm.culverts` | POINT | Novo GeoJSON — Culverts | 103 |
| `utilities_storm.ditches` | MULTILINESTRING | Novo GeoJSON — Ditches | 1,103 |
| `utilities_storm.pump_stations` | POINT | Novo GeoJSON — Pump_Stations | 9 |

---

### `utilities_electric` — GEA Electrical Infrastructure
| Table | Geom | Source | Features | Notes |
|---|---|---|---|---|
| `utilities_electric.street_lights` | POINT | GEA.gdb — Lights | 11,190 | Primary authoritative layer |
| `utilities_electric.utility_poles` | POINT | GEA.gdb — poles_tog | 7,732 | Source EPSG:3857 → reproject |
| `utilities_electric.substations` | POINT | GEA.gdb — GLPSsubstations | 25 | |
| `utilities_electric.substation_areas` | MULTIPOLYGON | GEA.gdb — Substation_Fenced | 25 | |
| `utilities_electric.fiber_cable` | MULTILINESTRING | GEA.gdb — Fiber_Cable | 45 | |
| `utilities_electric.led_index` | MULTIPOLYGON | GEA.gdb — LEDindex | 133 | LED upgrade tracking areas |

**Excluded as redundant:** `G_Lights` (2,942 pts) and `Lights_Clip` (4,769 pts) — derivative
of primary `Lights` layer.

---

### `public_safety` — Fire & Police
| Table | Geom | Source | Features |
|---|---|---|---|
| `public_safety.fire_hydrants` | POINT | GFD.gdb — fire_hyrdants_2023 (typo corrected) | 1,086 |
| `public_safety.fire_zones` | MULTIPOLYGON | GFD.gdb — GFD_Zones | 51 |
| `public_safety.fire_stations` | *(no geom — FK to facilities)* | GFD.gdb — gfd_facilities | 5 |
| `public_safety.fire_station_reports` | *(no geom — FK to facilities)* | operational periodic snapshots | — |
| `public_safety.volunteer_stations` | POINT | GFD.gdb — volunteer_stations | 15 |
| `public_safety.dispatch_zones` | MULTIPOLYGON | GPD.gdb — GPD_Dispatch_Zones | 3 |
| `public_safety.law_enforcement_sectors` | MULTIPOLYGON | GPD.gdb — LawEnforcementSectors (current) | 11 |
| `public_safety.police_facilities` | *(no geom — FK to facilities)* | GPD.gdb — PoliceDepartment_Locations | 2 |

**Note:** `fire_stations` and `police_facilities` extend `facilities.facilities` via `facility_id` FK.
`fire_station_reports` stores immutable periodic snapshots (temporal reporting pattern).

---

### `education`
| Table | Geom | Source | Features |
|---|---|---|---|
| `education.school_locations` | POINT | Schools.gdb (City_Schools, County_Schools, High_Schools, Other_schools merged — single table with `school_type` column) | 46 |
| `education.school_zones` | MULTIPOLYGON | Schools.gdb — SchoolZones | 4 |

**Excluded:** Student demographics geocoded point data (~2,923 pts in p12, p20, Schools 2016
GDBs) — PII-sensitive, out of date, excluded entirely.

---

### `recreation`
| Table | Geom | Source | Features |
|---|---|---|---|
| `recreation.parks` | MULTIPOLYGON | landUseMappingGdb — park_facilities | 3 |

**Note:** `recycling_centers` moved to `solid_waste.recycling_centers` (waste infrastructure,
not park/recreation infrastructure).

---

### `census`
| Table | Geom | Source | Features |
|---|---|---|---|
| `census.census_tracts` | MULTIPOLYGON | Partnership Shapefiles Greene 2023 (clipped to AOI) | subset |
| `census.census_block_groups` | MULTIPOLYGON | Partnership Shapefiles Greene 2023 (clipped to AOI) | subset |
| `census.census_blocks` | MULTIPOLYGON | Partnership Shapefiles Greene 2023 (clipped to AOI) | subset |
| `census.redistricting_layers` | MULTIPOLYGON | Redistricting Jan2024 — Greene.gdb | varies |

---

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
- `emergency_management.shelter_locations` → `facility_id` FK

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

---

### `economic`

**Status:** Schema added — DDL not yet written.  
**Owning department:** Planning / Economic Development  
**Migration file:** `db/migrations/025_economic.sql` (not yet written)

**Planned tables (preliminary):**
- `economic.business_locations` — geocoded business points, NAICS code, license status
- `economic.commercial_corridors` — named commercial corridor polygons
- `economic.enterprise_zones` — state/federal enterprise zone boundaries
- `economic.opportunity_zones` — federal opportunity zone census tract polygons
- `economic.downtown_districts` — downtown development authority district boundaries
- `economic.tourism_districts` — tourism promotion zone boundaries

**Key FKs:** `cadastral.parcels` (parcel_pin), `administrative.boundaries` (boundary_id)  
**Notes:** Geometry stored in EPSG:6576. `_web` views expose EPSG:4326. Distinct from
`planning` schema (draft/proposed) and `administrative` schema (adopted regulatory).
Business point data is operationally sensitive — RBAC tier 2 minimum for write access.

---

### `finance`

**Status:** Schema added — DDL not yet written.  
**Owning department:** Finance Department  
**Migration file:** `db/migrations/026_finance.sql` (not yet written)

**Planned tables (preliminary):**
- `finance.tax_districts` — tax district polygons with mill rate and effective date
- `finance.special_assessment_districts` — SAD boundaries with assessment type
- `finance.tif_zones` — Tax Increment Financing zone polygons with TIF plan reference
- `finance.cip_projects` — Capital Improvement Program project point/polygon locations
- `finance.billing_service_areas` — utility billing service area polygons

**Key FKs:** `cadastral.parcels` (parcel_pin), `administrative.boundaries` (boundary_id)  
**Notes:** Geometry stored in EPSG:6576. `_web` views expose EPSG:4326. No individual
tax bill or payment records — those remain in the accounting system. No PII.
Finance Dept is the authoritative data owner; GIS role is spatial representation only.

---

## 7. Cross-Schema Relationship Map

```
cadastral.parcels (parcel_id)
    ← cadastral.parcels_cama           (parcel_id FK)
    ← cadastral.addresses              (parcel_id FK)
    ← utilities_water.water_laterals   (parcel_id FK)
    ← utilities_sewer.cleanouts        (parcel_id FK)
    ← utilities_sewer.laterals         (parcel_id FK)

transportation.road_centerlines (road_id)
    ← transportation.road_maintenance  (road_id FK, 1:1 operational overlay)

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

-- Spatial relationships (no FK — joined via ST_Intersects / ST_Contains):
administrative.zoning_districts   ↔  cadastral.parcels
flood.flood_hazard_areas           ↔  cadastral.parcels
census.*                           ↔  cadastral.parcels
public_safety.fire_zones           ↔  cadastral.parcels
```

---

## 8. Source Data Excluded from Migration

| Layer / Dataset | Reason |
|---|---|
| Student demographics (~2,923 pts in p12, p20, Schools 2016 GDBs) | PII — out of date, liability |
| GFD Network Analyst scratch layers (30+ layers) | Solver outputs, no operational value |
| `sanlines_ImportCAD.gdb` | Raw DWG-to-GDB conversion, no CRS, generic layer names |
| `911_Centerlines_2024.shp` (566,951 features) | Statewide — clip to AOI only if needed |
| National Roads GDB (17.9M features) | Do not load — reference only |
| `Text_General` / `Text_Parcel` layers | Cartographic annotation — not data |
| `LawEnforcementSectors_Original` | Prior version — archive |
| `G_Lights` (2,942) / `Lights_Clip` (4,769) | Redundant/derivative of primary Lights layer |
| `GreenevilleData.gdb` + `GreenevilleData_1.gdb` duplicates | Identical copies — archive |
| Greene Shapefiles (OLD) Aug 2023 | Superseded by Jan 2025 GDB |
| NHD duplicate (Census Data folder copy) | Use USGS Data folder copy only |
| `USA_Detailed_Streams` (1,067,918 lines) | National dataset — clip to HUC before any consideration |

---

## 9. Items Still Requiring Pre-Migration Action

| Action | Owner |
|---|---|
| Delete Network Analyst scratch layers from GFD.gdb | Pre-ETL cleanup |
| Confirm MSPAB geometry and attributes before extracting from OLD folder | GIS staff |
| Confirm NRHDB (National Register Historic District Boundary) is current | GIS staff |
| Formal reprojection of all GWC data: EPSG:8778 → EPSG:6576 | ETL pipeline |
| Reproject poles_tog from EPSG:3857 → EPSG:6576 | ETL pipeline |
| Clip Addresses_911 (1,027,012 pts) to city limits boundary before load | ETL pipeline |
| Clip Census Partnership Shapefiles to Greene County AOI before load | ETL pipeline |

---

## 10. Open Questions — Resolved

All open questions from the original schema design session are now resolved:

| Q# | Question | Resolution |
|---|---|---|
| 11 | GFD Hydrants vs. GWC Hydrants | **Separate tables, no FK.** GFD is authoritative for fire hydrants. GFD fire_hydrants FK to facilities; GWC water_hydrants remain in utilities_water. |
| 12 | County Road Centerlines | **Full county set** (5,762 lines) with `maintained_by TEXT` column. |
| 13 | Greene County Parcel PIN Format | **CHAR(16)** — positional encoding, spaces significant, stored verbatim. |
| 14 | Road Maintenance Join Key | Resolved per ETL discovery. `road_id` FK links road_maintenance → road_centerlines. |

---

## 11. Recommended Next Steps

1. **Write DDL** — in dependency order per `db/SCHEMA_NAMES.md` migration file list
2. **Write `db/migrations/`** — versioned SQL files:
   - `000_shared_functions.sql` — shared functions (`ref.set_updated_at()`, `ref.check_geom_valid()`)
   - `001_create_schemas.sql` — 23 schemas (complete ✓)
   - `002_ref_lookups.sql` — start here for next DDL session
   - `003_cadastral.sql`
   - `004_administrative.sql`
   - `005_planning.sql`
   - `006_transportation.sql`
   - `007_aeronautical.sql`
   - `008_hydrography.sql`
   - `009_flood.sql`
   - `010_environment.sql`
   - `011_utilities_water.sql`
   - `012_utilities_sewer.sql`
   - `013_utilities_storm.sql`
   - `014_utilities_electric.sql`
   - `015_public_safety.sql`
   - `016_emergency_management.sql`
   - `017_facilities.sql`
   - `018_education.sql`
   - `019_recreation.sql`
   - `020_solid_waste.sql`
   - `021_census.sql`
   - `022_basemap.sql`
   - `023_web_views.sql` — all `_web` 4326 views
   - `024_triggers.sql` — `updated_at` BEFORE UPDATE triggers on all tables
3. **Update `deployments/greeneville/config.yaml`** with confirmed CRS, parcel ID format, and authoritative source per layer
4. **Begin Phase 3** — ETL pipeline starting with `cadastral.parcels`

---

## 12. Reference Documents

All reference material is in `terraciv/docs/architecture/`:

| File | Contents |
|---|---|
| `tog_gis_inventory.MD` | Full Phase 1 inventory — all source layers, CRS landscape, authoritative source table, proposed schema domain map, special handling items |
| `LGIM_Design_Infrastructure.md` | ESRI Local Government Information Model reference — schema patterns, PostGIS DDL examples, spatial reference strategy, migration checklist |
| `Schema_Design_Progress_Report.md` | This document |
| `db/SCHEMA_NAMES.md` | Canonical schema name registry — single source of truth for all 23 schema names |

---

*Generated from TerraCiv schema design session — April 18, 2026*
*Architecture finalized May 9, 2026 — 23 schemas locked (finance + economic added May 2026)*
*Repository: `OneDrive - TOWN OF GREENEVILLE\code\repos\terraciv`*
