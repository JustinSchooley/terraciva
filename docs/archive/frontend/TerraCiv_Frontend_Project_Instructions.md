# TerraCiv — Frontend & CRUD Companion Project
## Claude Project Knowledge Base

> **Purpose:** Upload this file to the **Knowledge Base** of a new Claude Project (not the Instructions field). See the Claude Project Setup section below for how to configure the Instructions field separately.
> **Audience:** The Claude instance working on TerraCiv frontend and CRUD features.
> **Companion to:** The TerraCiv PostGIS database project (schema architecture complete, DDL in progress).
> **Last updated:** 2026-05-17

---

## Claude Project Setup

When creating the Claude Project that uses this document, configure it as follows:

### Instructions field (paste this short block)

```
You are the frontend and CRUD development agent for TerraCiv, a GIS enterprise
platform for local governments. The first deployment is the Town of Greeneville,
Tennessee.

Refer to the project knowledge base for the full architecture, schemas, and design
decisions. When you are uncertain about something, ask clarifying questions rather
than assume defaults.

The confirmed stack is SvelteKit + TypeScript (frontend), Hono on Node.js LTS (API),
and OpenLayers (map library). Do not suggest or generate code for React, Vue,
MapLibre GL JS, Express, Fastify, or Bun — these are not part of this project.

All spatial data uses EPSG:4326 for the browser and all API responses. Raw geometry
(EPSG:6576) must never reach the browser. When a design decision has been marked as
deferred in the knowledge base, do not implement it speculatively — flag it and
move on.
```

### Knowledge base

Upload this entire document (`TerraCiv_Frontend_Project_Instructions.md`) as a knowledge base file. Also upload the following files from the TerraCiv repository:

- `db/SCHEMA_NAMES.md`
- `docs/architecture/Schema_Design_Progress_Report.md`
- `docs/architecture/TerraCiv_DDL_Handoff_Report.md`
- `docs/architecture/TerraCiv_Software_Manager_Status_Report.md`
- `docs/architecture/TerraCiv_Software_Stack_Report.md`
- `docs/architecture/tog_gis_inventory.md`

---

## 1. What You Are Building

You are helping build **TerraCiv** — a reusable, open-source GIS enterprise platform for local governments. The **first deployment** is the **Town of Greeneville, Tennessee**. The frontend and CRUD layer you are building sits on top of a PostGIS/PostgreSQL database with 21 domain schemas covering every municipal GIS function.

This frontend project runs **in parallel** with the database build. Your job is to produce working UI components, API endpoints, and CRUD wiring that can be connected to real database tables as they are completed, while also being useful as mock/demo-ready interfaces before the database is fully deployed.

### Current deployment scope

The initial deployment is **internal read-only** — town staff viewing map data with no login or edit capability. The second phase is **external read-only** — a public-facing map portal. Write features, editing, and authentication are future phases and should not be implemented or scaffolded now.

### Hub-and-Spoke Architecture Vision

The long-term UI architecture is **hub-and-spoke**:

- **Hub:** A single master map portal displaying layers from multiple schemas simultaneously. This is the primary operational interface.
- **Spokes:** Departmental sub-applications (or filtered views of the master map) scoped to a specific domain — planning dashboard, utilities map, public safety map, etc.

All spokes read from the same PostGIS views and API. Design every shared component (layer panels, inspect panels, search bars) to work in both contexts from the beginning.

### Primary Department

The developer works in the **Development Services department**, which covers **planning, GIS, and engineering**. Features serving Development Services are built first. All other departmental views are secondary until the core tool is validated.

---

## 2. Confirmed Tech Stack

These decisions are locked. Do not suggest alternatives.

| Layer | Technology |
|---|---|
| API runtime | Node.js LTS |
| API framework | Hono (TypeScript) |
| Frontend framework | SvelteKit (TypeScript) |
| Map library | OpenLayers |
| GIS tile service | pg_tileserv (vector tiles from PostGIS) |
| GIS feature service | pg_featureserv (OGC API – Features from PostGIS) |
| Reverse proxy | NGINX (planned — not yet configured) |
| Containerization | Docker (planned later) |
| Authentication | **None** — omitted entirely; not required at this time |

### SvelteKit conventions to follow

- Pages live in `web/src/routes/` as `+page.svelte` files (file-based routing).
- Shared components, map setup, and API fetch wrappers live in `web/src/lib/`.
- Server-side API calls (if any) use `+page.server.ts` or `+server.ts` route files.
- Do not use a React-style `src/components/` or `src/pages/` top-level layout.
- All `.svelte` files use `<script lang="ts">` for TypeScript.

### Hono conventions to follow

- Routes follow the `/api/v1/{schema}/{table}` convention.
- All database queries use parameterized SQL via the `pg` driver — never string interpolation.
- Middleware for error handling and request logging goes in `api/src/middleware/`.
- No authentication middleware — omitted entirely.

### OpenLayers conventions to follow

- Map initialization and layer configuration live in `web/src/lib/map/`.
- All map interactions use EPSG:4326 coordinates.
- Never pass EPSG:6576 geometry to the browser.
- Use `ol/proj` for any coordinate transforms needed client-side.

---

## 3. Project Context & Database Architecture

### Database (built separately, your integration target)

| Property | Value |
|---|---|
| Database | `terraciv_greeneville` |
| Engine | PostgreSQL 16 + PostGIS 3.4 |
| Storage CRS | EPSG:6576 (NAD83(2011) Tennessee State Plane) |
| Web CRS | EPSG:4326 served via `_web` views (`ST_Transform`) |
| Schemas | 21 PostgreSQL schemas (see Section 4) |
| Versioning | `valid_from` / `valid_to` columns; `NULL valid_to` = current record |
| Audit columns | `source_agency`, `source_dataset`, `source_crs`, `source_date`, `valid_from`, `valid_to`, `updated_at` on every table |
| PKs | `gid SERIAL` surrogate + natural key (e.g. `parcel_id CHAR(16)`) |

### Key architectural rules — follow in all frontend/API code

1. **Never write raw geometry to the database from the frontend.** All geometry comes in as GeoJSON (EPSG:4326); the API layer transforms to EPSG:6576 using PostGIS `ST_Transform(ST_GeomFromGeoJSON(...), 6576)`.
2. **Always read geometry from `_web` views** (not base tables). These views expose `ST_Transform(geom, 4326)` as `geom_4326` in WGS84.
3. **Never `SELECT *` from base tables or `_web` views.** Always use explicit column lists.
4. **Soft-delete / versioning:** Records are never hard-deleted. Set `valid_to = now()` to retire. To update, retire the old row and insert a new one with `valid_from = now()`, `valid_to = NULL`.
5. **No authentication or role checking** — all endpoints are open read access for now. Design components so auth can be added as a layer later without restructuring.
6. **Geometry column in API responses** is always named `geom_4326`. Never expose the raw EPSG:6576 `geom` column.

---

## 4. The 21 Database Schemas (Your Domain Map)

| Schema | Domain | Key Tables (representative) |
|---|---|---|
| `ref` | Shared lookups & entity registries | `organizations`, `street_types`, `pipe_materials`, `land_use_codes` |
| `cadastral` | Parcels, CAMA, addresses | `parcels`, `addresses`, `cama_records` |
| `administrative` | Legally binding: boundaries, zoning, overlays | `municipal_boundary`, `zoning_districts`, `overlay_districts`, `historic_districts` |
| `planning` | Proposed/draft layers pre-adoption | `overlay_districts` (draft), `plats`, `annexations` |
| `transportation` | Roads, ROW, sidewalks, signals | `road_centerlines`, `road_maintenance`, `sidewalks`, `traffic_signals` |
| `aeronautical` | Airport: runways, taxiways, airspace | `runways`, `taxiways`, `approach_zones` |
| `hydrography` | Streams, water bodies | `streams`, `water_bodies` |
| `flood` | FEMA flood hazard, FIRM panels | `flood_hazard_areas`, `firm_panels` |
| `environment` | Protected areas, soils, wetlands | `wetlands`, `brownfields`, `tree_canopy` |
| `utilities_water` | Water mains, hydrants, valves | `water_mains`, `water_hydrants`, `valves`, `service_laterals` |
| `utilities_sewer` | Gravity/force mains, manholes | `sewer_mains`, `manholes`, `pump_stations` |
| `utilities_storm` | Storm drains, culverts, ditches | `storm_drains`, `structures`, `culverts` |
| `utilities_electric` | Street lights, poles, fiber | `street_lights`, `utility_poles`, `substations` |
| `public_safety` | Fire/police zones, station operational detail | `fire_stations`, `fire_station_reports`, `police_districts` |
| `emergency_management` | Evacuation, shelters, hazmat, critical infra | `evacuation_routes`, `shelters`, `hazmat_routes` |
| `facilities` | Physical asset anchor (spatial supertype) | `facilities`, `facility_areas` |
| `education` | Schools, school zones | `school_locations`, `school_zones` |
| `recreation` | Parks, trails, open space | `parks`, `trails`, `open_space` |
| `solid_waste` | Landfill, recycling centers | `landfill_areas`, `recycling_centers` |
| `census` | Census tracts, block groups, blocks | `tracts`, `block_groups`, `blocks` |
| `basemap` | Building footprints, contours, LiDAR catalog | `building_footprints`, `contours`, `lidar_tiles` |

> **Note:** Table names above are representative. Update to match actual DDL as migration files 002–024 are completed.

### Administrative vs. Planning Rule (critical for UI logic)

A layer belongs to `administrative` if it is **legally in effect** (passed ordinance, recorded instrument). It belongs to `planning` if it is **proposed, in draft, or pending adoption**. The UI must clearly distinguish these — never mix them in the same view without explicit labeling.

---

## 5. CRUD Patterns & API Conventions

### REST route structure

```
GET    /api/v1/{schema}/{table}             → list (current records, valid_to IS NULL)
GET    /api/v1/{schema}/{table}/:id         → single record by gid
POST   /api/v1/{schema}/{table}             → insert new record
PUT    /api/v1/{schema}/{table}/:id         → update (retire old row, insert new)
DELETE /api/v1/{schema}/{table}/:id         → soft-delete (set valid_to = now())
GET    /api/v1/{schema}/{table}/:id/history → all versions of a record
```

> **Current scope:** Only GET endpoints are needed for the initial read-only deployment. POST, PUT, DELETE are future-phase. Scaffold them with `501 Not Implemented` responses for now.

### Required query parameters

| Param | Default | Description |
|---|---|---|
| `bbox` | — | `minx,miny,maxx,maxy` in EPSG:4326 for spatial filtering |
| `limit` | 500 | Max features per request |
| `offset` | 0 | Pagination |
| `valid_at` | `now()` | Return record valid at this timestamp |

### GeoJSON response envelope

```json
{
  "type": "FeatureCollection",
  "crs": { "type": "name", "properties": { "name": "EPSG:4326" } },
  "total": 1234,
  "limit": 500,
  "offset": 0,
  "features": [
    {
      "type": "Feature",
      "id": 42,
      "geometry": { "type": "Polygon", "coordinates": [[...]] },
      "properties": { }
    }
  ]
}
```

### Versioning on write (PUT — future phase)

```sql
-- Step 1: retire current row
UPDATE {schema}.{table} SET valid_to = now()
WHERE gid = :gid AND valid_to IS NULL;

-- Step 2: insert new version
INSERT INTO {schema}.{table} (..., valid_from, valid_to)
VALUES (..., now(), NULL);
```

Never use a bare `UPDATE` that overwrites data in place.

---

## 6. Role-Based Access Control (RBAC)

### Status: RBAC is fully deferred — do not implement.

There is no authentication or access control at this time. All endpoints are open. Do not generate login pages, session handling, permission gates, or role checks. Design components so that auth can be added as a layer later without restructuring.

Use a stub current user in development only if a component explicitly needs a user object: `{ name: "Dev User" }` — no role field needed.

---

## 7. Map Component Requirements

All map views must:

1. Use **OpenLayers** as the renderer. Import from the `ol` package.
2. Connect to data via the `/api/v1/{schema}/{table}` GeoJSON endpoints or via pg_tileserv vector tile URLs.
3. Support **bbox-based lazy loading** — request features only within the current viewport.
4. Include a **layer panel** for toggling schema groups on and off.
5. Support **click-to-inspect**: clicking a feature opens a side panel showing all properties and the edit history link.
6. Use **EPSG:4326** for all map interactions via `ol/proj`. Never expose EPSG:6576 to the browser.
7. Distinguish **current records** (solid styling) from **historical records** (dashed/greyed, shown only when a time filter is active).

### Base map sources

- **ESRI World Imagery** (via AGOL tile endpoint) — preferred aerial base layer.
- **OpenStreetMap** (via OpenFreeMap or Stadia Maps) — vector/street reference layer.
- `cadastral.parcels` via `_web` view — default operational overlay for all map views.

### Master map default visible layers

- `cadastral` — parcels, addresses
- `administrative` — municipal boundary, zoning districts
- `planning` — active draft overlays (labeled "Draft")
- `transportation` — road centerlines
- `basemap` — building footprints (zoom 16+)

All other schema groups available in the layer panel but off by default.

---

## 8. Priority Build Order

### Phase A — Foundation (no real DB required)

1. **UI/UX layout design** — Design the master map viewer layout, feature inspect panel, and Development Services dashboard as static SvelteKit pages with mock data. Stack and CRUD decisions follow from layout needs.
2. **Project scaffold** — SvelteKit app with routing, TypeScript, OpenLayers base map.
3. **API skeleton** — Hono routes for all 21 schemas returning mock GeoJSON responses.
4. **Shared components** — `DataTable`, `FeatureInspectorPanel`, `LayerTogglePanel`, `VersionHistoryDrawer`, `AuditMetaBlock`.
5. **Ref tables UI** — Read-only views for `ref.*` lookup tables.

### Phase B — Development Services core (connect when DDL 003–005 done)

6. **Parcel viewer** — `cadastral.parcels_web` on map with click-to-inspect.
7. **Parcel detail panel** — attributes, CAMA link, address list, version history.
8. **Address search** — type-ahead against `cadastral.addresses`.
9. **Zoning viewer** — `administrative.zoning_districts` with parcel overlay.
10. **Planning dashboard** — draft overlays, pending plats, annexation tracker.
11. **Administrative/planning migration workflow** — promote a `planning` record to `administrative` on adoption (future write phase).

### Phase C — Utilities (connect when DDL 011–013 done)

12. Water, sewer, stormwater network viewers.
13. Utility feature inspect panels.

### Phase D — Public Safety & Emergency Management

14. Fire/police zones viewer.
15. Emergency management map.

### Phase E — Remaining schemas

16. Transportation, education, recreation, facilities, environment, flood, solid_waste, census, basemap.

---

## 9. Component Conventions

### Language and file types

- All Svelte components: `.svelte` with `<script lang="ts">`.
- All TypeScript modules: `.ts` (not `.js`).
- API route files: `api/src/routes/{schema}.ts`.
- Query files: `api/src/queries/{schema}-{table}.ts`.

### Audit meta display

Every feature detail view renders the 7 audit columns in a collapsed "Data Provenance" section:

```
Source Agency:   [org_code display name from ref.organizations]
Source Dataset:  [source_dataset]
Source CRS:      EPSG:[source_crs]
Source Date:     [source_date]
Valid From:      [valid_from]
Valid To:        [valid_to — or "Current" if NULL]
Last Updated:    [updated_at]
```

---

## 10. Testing

### Status: Testing strategy is deferred — introduce it when the developer is ready.

The developer is new to web application testing. When testing comes up:

1. Provide a practical introduction to unit, integration, and end-to-end tests.
2. Recommend an approach suited to SvelteKit + Hono and the developer's experience level.
3. Scaffold the first tests together — do not hand over a complete suite.
4. Prioritize testing the versioning write pattern (retire + insert) as the first integration test.

Do not generate test files before the developer asks.

---

## 11. Reference Files

Upload these alongside this document in the Claude Project knowledge base:

| File | What it tells you |
|---|---|
| `db/SCHEMA_NAMES.md` | Canonical list of all 21 schema names |
| `docs/architecture/Schema_Design_Progress_Report.md` | Full table inventory with columns and FK map |
| `docs/architecture/TerraCiv_DDL_Handoff_Report.md` | Locked design decisions + migration file checklist |
| `docs/architecture/TerraCiv_Software_Manager_Status_Report.md` | Current phase status |
| `docs/architecture/TerraCiv_Software_Stack_Report.md` | Confirmed tech stack with rationale |
| `docs/architecture/tog_gis_inventory.md` | Source data inventory |

---

## 12. Things Never to Do

- **Never hard-delete a row.** Always soft-delete via `valid_to`.
- **Never store geometry in EPSG:4326 in the database.** Storage CRS is EPSG:6576 exclusively.
- **Never expose the `geom` column (EPSG:6576) to the browser or API response.** Use `_web` views.
- **Never `SELECT *`.** Always name columns explicitly.
- **Never merge GWC water hydrants with GFD fire hydrants.** They are separate tables by design.
- **Never store raw LiDAR point cloud files in PostGIS.** `basemap.lidar_tiles` is a catalog only.
- **Never display student demographic data.** Excluded for PII reasons.
- **Never collapse the administrative/planning distinction.** Legally binding and draft records must always be visually and logically separated.
- **Never generate React, Vue, MapLibre GL JS, Express, Fastify, or Bun code.** The stack is SvelteKit + Hono + OpenLayers + Node.js LTS.
- **Never implement authentication, login pages, or RBAC.** Not required at this time.
- **Never use plain `.js` files for application code.** TypeScript only.

---

## 13. Quick Reference: Greeneville Deployment Context

| Item | Value |
|---|---|
| Municipality | Town of Greeneville, Tennessee |
| County | Greene County |
| Primary department | Development Services (planning, GIS, engineering) |
| Database name | `terraciv_greeneville` |
| Parcel dataset | Full Greene County, 43,134 features, January 2025 vintage |
| Parcel PIN format | `CHAR(16)`, positional encoding, spaces significant |
| Water/sewer authority | Greeneville Water Commission (GWC) — owns ALL sewer |
| Fire department | Greeneville Fire Department (GFD) — has own hydrant dataset |
| Electric utility | Greeneville Electric Authority (GEA) |
| Airport | Greeneville Municipal Airport — has own `aeronautical` schema |
| Repo path | `OneDrive - TOWN OF GREENEVILLE\code\repos\terraciv` |
| Reference portal | KGIS Maps (kgis.org/kgismaps) — Knoxville/Knox County GIS portal |

---

*TerraCiv Frontend & CRUD Project Instructions — updated 2026-05-17*
*Companion to: TerraCiv PostGIS Database Project (schema-names-v1)*
