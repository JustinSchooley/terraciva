# TerraCiv — Canonical Schema Name Registry

> **Canonical location:** `db/SCHEMA_NAMES.md`
> This copy in `docs/architecture/` is for human reference. If these two files diverge,
> `db/SCHEMA_NAMES.md` is authoritative.
**Status: LOCKED — do not rename schemas without updating this file first.**  
**Last updated:** 2026-05-09  
**Schema count:** 23  

Any schema rename must be coordinated across:
`001_create_schemas.sql` → all DDL files → `deployments/*/config.yaml` →
all `docs/architecture/*.md` documentation → this file (last, as confirmation).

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
| `finance`              | Finance / Fiscal Geography            | Tax districts, special assessment districts, TIF zones, CIP project locations, utility billing service areas. Owner: Finance Dept. Spatial representation only — no individual tax bills or accounting records. |
| `education`            | Schools, school zones                 | Renamed from `schools`. Expandable to libraries, higher ed.               |
| `economic`             | Economic Development                  | Business locations, commercial corridors, enterprise zones, opportunity zones, downtown development districts, tourism districts. Owner: Planning / Economic Development Dept. Distinct from `planning` (draft layers) and `administrative` (adopted boundaries). |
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
001_create_schemas.sql          — 23 schemas + PostGIS extensions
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
025_economic.sql                — economic schema DDL (not yet written)
026_finance.sql                 — finance schema DDL (not yet written)
023_web_views.sql               — all _web views (valid_to IS NULL + ST_Transform 4326)
024_triggers.sql                — BEFORE UPDATE triggers on all tables
```
