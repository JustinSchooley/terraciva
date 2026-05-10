# TerraCiv — Status Report
**Date:** 2026-05-09 | **Branch:** `claude/lucid-kalam-05ff0b` | **Tag:** `schema-names-v1`

---

## What Changed (this session)

Executed `TERRACIV_REPO_UPDATE_INSTRUCTIONS.md` in full — schema architecture synced from 14 → 21 schemas.

**Renames:** `energy` → `utilities_electric` · `schools` → `education` · `parks` → `recreation`

**7 new schemas added:** `planning`, `aeronautical`, `environment`, `emergency_management`, `facilities`, `solid_waste`, `basemap`

**Files committed (9, 3,828 insertions):**

| File | What happened |
|---|---|
| `core/SCHEMA_NAMES.md` | **Created** — canonical registry, single source of truth for all 21 schema names |
| `core/schema/migrations/001_create_schemas.sql` | **Created** — 21 `CREATE SCHEMA IF NOT EXISTS` + PostGIS extensions + SRID 6576 guard |
| `notes/Schema_Design_Progress_Report.md` | **Updated** — 21-schema list, renamed schema sections, 7 new inventory tables, updated FK map, open questions resolved |
| `notes/TerraCiv_DDL_Handoff_Report.md` | **Renamed + updated** — was `# TerraCiv — DDL Handoff Report.MD`; 21-schema list, 001–024 migration file list, decisions 11–20 added |
| `notes/TerraCiv_Architecture_Update_Instructions.md` | **Updated** — Prompt 6 SQL → 21 schemas; RULE 4 & RULE 5 updated |
| `notes/TerraCiv_Software_Manager_Status_Report.md` | **Updated** — "21 schemas", added `core/SCHEMA_NAMES.md` reference, living-doc header |
| `notes/tog_gis_inventory.MD` | **Updated** — section 8.3 schema domain map rewritten for 21 schemas |
| `notes/LGIM_Design_Infrastructure.md` | Committed as-is |
| `notes/TERRACIV_REPO_UPDATE_INSTRUCTIONS.md` | Committed as-is |

---

## Where the Project Is Now

| Phase | Status |
|---|---|
| Phase 1 — Data Inventory | ✅ Complete |
| Phase 2 — Schema Architecture | ✅ Complete and locked (21 schemas) |
| Phase 2 — DDL Migrations | 🔶 **In progress (early)** — `001_create_schemas.sql` done; `000_shared_functions.sql` + `_TEMPLATE_schema.sql` exist in main repo (untracked); `002`–`024` not written |
| Phase 3 — ETL | ⛔ Blocked on DDL |

**Key locked decisions:** `CHAR(16)` parcel PK · EPSG:6576 storage / 4326 web views · `facilities` supertype/subtype FK pattern · `ref.organizations` replaces free-text `source_agency` · LiDAR = catalog table only · `administrative` vs `planning` split rule

---

## Next Steps for Claude Code

**Immediate — write DDL migrations in this order:**

```
002_ref_lookups.sql        ← START HERE: ref.organizations seed data first, then all lookup tables
003_cadastral.sql          ← parcels (CHAR(16) + CHECK), parcels_cama, addresses
004_administrative.sql     ← boundaries, zoning_districts, overlay_districts, historic_districts, voting
005_planning.sql           ← land_use_classifications, overlay_districts (proposed), historic_zoning
006_transportation.sql     ← road_centerlines, road_maintenance (1:1 UNIQUE FK), EOP, curb, sidewalks, signals
007_aeronautical.sql       ← airport_boundary, runways, taxiways (future tables stub OK)
008_hydrography.sql        ← water_areas, water_lines, streams, water_bodies
009_flood.sql              ← flood_hazard_areas, firm_panels, bfe_lines, flood_hazard_lines
010_environment.sql        ← protected_areas (Cherokee NF), soils/wetlands/brownfields (stub OK)
011_utilities_water.sql    ← water_mains, hydrants, valves, laterals, pump_stations
012_utilities_sewer.sql    ← gravity_mains, pressurized_mains, manholes, pumps, cleanouts, laterals
013_utilities_storm.sql    ← storm_drains, storm_structures, culverts, ditches, pump_stations
014_utilities_electric.sql ← street_lights, utility_poles, substations, substation_areas, fiber_cable, led_index
017_facilities.sql         ← facilities (POINT anchor), facility_areas (MULTIPOLYGON) — write BEFORE public_safety
015_public_safety.sql      ← fire_hydrants, fire_zones, fire_stations (FK→facilities), fire_station_reports, dispatch, LE, police
016_emergency_management.sql ← evacuation_routes, shelter_locations (FK→facilities), hazmat_routes
018_education.sql          ← school_locations, school_zones
019_recreation.sql         ← parks, trails, open_space
020_solid_waste.sql        ← landfill_boundary, disposal_cells, monitoring_wells, recycling_centers
021_census.sql             ← census_tracts, census_block_groups, census_blocks, redistricting_layers
022_basemap.sql            ← building_footprints, contours, lidar_tiles (catalog — file paths only!), elevation_surfaces
023_web_views.sql          ← all _web views (WHERE valid_to IS NULL + ST_Transform(geom, 4326))
024_triggers.sql           ← BEFORE UPDATE triggers on all tables using ref.set_updated_at()
```

**Also needed before DDL runs:**
- Copy `000_shared_functions.sql` and `_TEMPLATE_schema.sql` from main repo untracked dir into this branch
- Fix `deployments/greeneville/config.yaml`: `storage_crs` should be `EPSG:6576`, not `EPSG:4326`

**Key references to read first:**
- `notes/Schema_Design_Progress_Report.md` § 6 — full table inventory per schema
- `core/SCHEMA_NAMES.md` — canonical schema names and migration order
- `notes/TerraCiv_DDL_Handoff_Report.md` — locked decisions and "What NOT to Do"
- `core/schema/migrations/_TEMPLATE_schema.sql` — required DDL patterns (8 patterns, all mandatory)
