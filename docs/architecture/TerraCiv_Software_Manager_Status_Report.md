# TerraCiv — Project & Architecture Status Report

> **Last updated:** 2026-05-19. Regenerate before each project milestone review.

**Audience:** Software / IT management  
**Purpose:** One-page view of where the TerraCiv GIS platform stands and what comes next  
**Report date:** May 9, 2026  
**Primary codebase:** `terraciv` (`db/`, `etl/`, `api/`, `web/`, `deployments/greeneville`)  
**Supporting documentation:** `terraciv/docs/architecture/`

---

## Executive summary

**TerraCiv** is a reusable **PostgreSQL / PostGIS** framework for municipal GIS, with the **Town of Greeneville** as the first deployment. **Phase 1 (data inventory)** and **Phase 2 (schema architecture)** are complete: the team has cataloged a large multi-department GIS estate and locked database design (23 schemas, on the order of 70+ tables). **Implementation of the database (DDL migrations 002–024) has not started** beyond foundational files (extensions/schemas, shared functions, DDL template). **Phase 3 (ETL)** is intentionally **blocked** until core DDL exists and can be applied to `terraciv_greeneville`.

**Bottom line for planning:** The project is **design-complete and implementation-early**. Near-term work is **database build-out** (SQL migrations), then **configuration and ETL**, not further architecture discovery.

---

## What is being built

| Aspect | Choice |
|--------|--------|
| **Database** | Single database `terraciv_greeneville`, PostgreSQL **16**, PostGIS **3.4+** |
| **Structure** | **23 PostgreSQL schemas** separating domains — see `db/SCHEMA_NAMES.md` for full registry |
| **Spatial CRS** | **Store** geometries in **EPSG:6576** (NAD83(2011) Tennessee State Plane); **publish** **EPSG:4326** to web clients via `_web` views (`ST_Transform`) |
| **Repository layout** | **`core/`** = reusable schema, migrations, shared logic; **`deployments/greeneville/`** = town-specific configuration |
| **Scale context** | Inventory: **~2,100 layers**, **87M+ features**, **8 departments** plus external reference data |

---

## Phase status

| Phase | Status | Notes |
|-------|--------|--------|
| **1 — Data inventory** | **Complete** | Documented in `tog_gis_inventory.MD` (CRS landscape, sources, departmental coverage). |
| **2 — Schema architecture** | **Complete** | Locked decisions in `Schema_Design_Progress_Report.md` and `TerraCiv_DDL_Handoff_Report.md` (April 25, 2026 handoff). Architecture updated to 23 schemas May 2026. See `db/SCHEMA_NAMES.md`. |
| **2 — DDL (SQL migrations)** | **In progress (early)** | `001_create_schemas.sql` (23 schemas), `000_shared_functions.sql`, and `_TEMPLATE_schema.sql` exist. `002`–`024` and `024_triggers.sql` are not yet written. Two schemas added post-initial-design: `finance` (fiscal geography) and `economic` (economic development geography). Migration files 025 and 026 not yet written. |
| **3 — ETL pipelines** | **Not started** | Blocked on applied DDL and stable table contracts. |
| **4 — Operations / apps** | **Out of scope for this report** | Depends on Phase 3 and deployment choices (e.g. GeoServer, tiles, internal apps). |

---

## Architecture decisions (manager-relevant)

These are **fixed** for Greeneville unless leadership explicitly reopens them:

- **Parcel backbone:** County **PARID** as **`CHAR(16)`**, fixed width, spaces significant; surrogate **`gid`** for tooling compatibility.
- **Versioning:** **`valid_from` / `valid_to`** with NULL `valid_to` = current row.
- **Quality / integrity:** Geometry **validity** checks; **partial unique indexes** so only one "current" row per entity on backbone tables; **indexes on foreign-key columns** (PostgreSQL does not index the referencing side automatically).
- **Web exposure:** **`_web` views** with **explicit column lists** (no `SELECT *`) and a **single** WGS84 geometry column.
- **Operational split:** Example: **GWC vs GFD hydrants** remain **separate tables** by design (no forced merge in the schema).
- **`administrative` vs `planning` split:** Legally binding ordinance layers → `administrative`. Proposed/draft → `planning`. Layers migrate to `administrative` upon adoption.
- **`facilities` anchor pattern:** All town-managed physical assets anchor in `facilities.facilities` (POINT). Domain schemas extend via `facility_id` FK — no geometry in extension tables.

---

## Documentation hygiene (non-blocking)

- The schema count and architecture are now consistent across all documents (23 schemas, locked).
- `db/SCHEMA_NAMES.md` is the single source of truth for schema names. All other files should reference it.
- `TerraCiv_Architecture_Update_Instructions.md` was a one-time alignment runbook. It has been archived to `docs/archive/` — see `docs/archive/TerraCiv_Architecture_Update_Instructions.md`.

---

## Risks and dependencies

| Item | Impact |
|------|--------|
| **DDL delivery** | Without migrations **002–024**, no production-like database for ETL or integration testing. |
| **Migration runner** | `000_shared_functions.sql` depends on the **`ref` schema** from `001`; execution order must be **001 → 000 → 002+** (or equivalent), not naive numeric sort alone. |
| **ETL complexity** | CRS reprojection (e.g. GWC **EPSG:8778 → 6576**, poles **3857 → 6576**), AOI clipping (addresses, census), and sewer consolidation are **known pipeline work**, not open schema questions. |
| **Environment** | Requires PostGIS install including **EPSG:6576** in `spatial_ref_sys` (migration raises exception if missing). |

---

## Recommended next steps (for roadmap)

1. **Implement DDL** in dependency order: `002_ref_lookups.sql` through `022_basemap.sql`, then `023_web_views.sql`, then `024_triggers.sql`, following `_TEMPLATE_schema.sql` and the handoff file list.
2. **Wire a migration process** (CI or documented manual steps) with the correct **001 → 000 → 002+** ordering.
3. **Refresh** `deployments/greeneville/config.yaml` as layers and sources are finalized (per handoff). Note: `storage_crs` should be `EPSG:6576`, not `EPSG:4326`.
4. **Begin Phase 3** with **`cadastral.parcels`** as the anchor table after DDL is applied in a dev database.

---

## Key reference files

| Document | Role |
|----------|------|
| `db/SCHEMA_NAMES.md` | Canonical schema name registry — single source of truth for all 23 schema names |
| `docs/architecture/tog_gis_inventory.md` | Phase 1 inventory and CRS summary |
| `docs/architecture/Schema_Design_Progress_Report.md` | Table inventory, columns, FK map |
| `docs/architecture/TerraCiv_DDL_Handoff_Report.md` | Locked decisions + migration file checklist |
| `docs/archive/TerraCiv_Architecture_Update_Instructions.md` | Architecture alignment runbook (prompts 1–7) |
| `db/migrations/*.sql` | Executable DDL (partial set today) |

---

*This report was prepared from the TerraCiv repository and notes as of the report date above.*
