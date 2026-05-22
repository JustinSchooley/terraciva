# TerraCiv — Directory Structure and File Guide

This document is a **map of the `terraciv` repository** for use as project context (for example in Cursor or Claude). It describes the layout of **Git-tracked files** and what each file is for. Paths are relative to the repository root unless noted.

> **Last updated:** 2026-05-22 — reflects post-reorganization monorepo structure (`db/`, `etl/`, `api/`, `web/`).

---

## Scope of this map

- **In scope:** Source, docs, configs, and scripts that are **tracked by Git** (`git ls-files`), plus conventional folders that may exist locally but hold only `.gitkeep` placeholders or are gitignored.
- **Out of scope:** `.git/`, `.venv/`, `.claude/worktrees/`, compiled `__pycache__/`, `exports/` output, and untracked binary reference files (e.g. `usa_arcgis_servers.pdf` in `docs/reference/` is gitignored).

---

## High-level directory tree

```
terraciv/
├── .env.example                    # Template for secrets and connection strings (tracked)
├── .gitignore                      # Excludes GIS binaries, venv, exports, node_modules, secrets, etc.
├── README.md                       # Monorepo overview: structure, stack, quick-start pointers
├── requirements.txt                # Pinned Python dependencies (geospatial ETL stack)
├── setup-structure.ps1             # Legacy bootstrap script (pre-reorganization; leave alone)
│
├── db/                             # PostgreSQL / PostGIS database work
│   ├── SCHEMA_NAMES.md             # Canonical schema name registry — 21 schemas, locked
│   ├── migrations/                 # DDL migration files (run in dependency order)
│   │   ├── 000_shared_functions.sql
│   │   ├── 001_create_schemas.sql
│   │   ├── 002_ref_lookups.sql
│   │   └── _TEMPLATE_schema.sql
│   ├── views/                      # _web view definitions (placeholder)
│   ├── functions/                  # Stored functions (placeholder)
│   └── seeds/                      # Reference / lookup data inserts (placeholder)
│
├── etl/                            # Python ETL package (empty stubs — Phase 3)
│   ├── __init__.py
│   ├── cleaners/__init__.py
│   ├── pipelines/__init__.py
│   ├── validators/__init__.py
│   ├── exporters/__init__.py
│   └── utils/__init__.py
│
├── api/                            # Backend API — Hono on Node.js LTS (TypeScript)
│   ├── package.json
│   ├── tsconfig.json
│   └── src/
│       ├── index.ts                # Hono app entry point (placeholder)
│       ├── routes/                 # One file per schema (placeholder)
│       ├── queries/                # Parameterized SQL query files (placeholder)
│       └── middleware/             # Error handling, request logging (placeholder)
│
├── web/                            # Frontend — SvelteKit + TypeScript + OpenLayers
│   ├── package.json
│   ├── svelte.config.js
│   ├── tsconfig.json
│   └── src/
│       ├── app.html                # SvelteKit root HTML template
│       ├── routes/
│       │   └── +page.svelte        # Root page placeholder
│       └── lib/
│           ├── components/         # Shared Svelte components (placeholder)
│           ├── map/                # OpenLayers map setup and layer configs (placeholder)
│           └── api/                # Typed fetch wrappers for the API (placeholder)
│
├── deployments/
│   ├── _template/
│   │   └── config.yaml             # Copy per new municipality; fill after discovery
│   └── greeneville/
│       └── config.yaml             # Town of Greeneville, TN deployment values
│
├── docs/
│   ├── DIRECTORY_STRUCTURE.md      # This file
│   ├── PROJECT_CHARTER.md          # Vision, stack, phases, core vs deployment rules
│   ├── GIT_HISTORY.md              # Explains initial Git/GitHub history
│   ├── architecture/               # Current authoritative design documents
│   │   ├── SCHEMA_NAMES.md         # Human-browsable copy of db/SCHEMA_NAMES.md
│   │   ├── Schema_Design_Progress_Report.md
│   │   ├── TerraCiv_DDL_Handoff_Report.md
│   │   ├── TerraCiv_Software_Manager_Status_Report.md
│   │   ├── TerraCiv_Software_Stack_Report.md
│   │   ├── LGIM_Design_Infrastructure.md
│   │   └── tog_gis_inventory.md
│   ├── reference/                  # Static reference material (gitignored binaries)
│   ├── archive/                    # Retired / superseded documents
│   │   ├── TerraCiv_Architecture_Update_Instructions.md
│   │   ├── TERRACIV_REPO_UPDATE_INSTRUCTIONS.md
│   │   ├── TERRACIV_STATUS_2026-05-09.md
│   │   └── frontend/
│   │       ├── TerraCiv_Frontend_Project_Instructions.md
│   │       ├── TERRACIV_REPO_REORGANIZATION.md
│   │       └── TERRACIV_REPO_REORGANIZATION_v2.md
│   ├── data-inventory/             # Local only — inventory outputs (gitignored)
│   ├── data-sources/               # Local only — source registry work (gitignored)
│   ├── schema-design/              # Local only — schema notes and diagrams (gitignored)
│   └── meeting-notes/              # Local only (gitignored)
│
├── context-kits/
│   └── README.md                   # How to assemble phase "kits" for Claude Projects
│
├── prompts/
│   ├── context_start.md            # Early planning prompt and Claude Project setup notes
│   └── conversation-summary-01.md  # Condensed decisions from March 2026
│
├── scripts/
│   └── exist-inventory-gis.py      # Python GIS inventory walker (stdout / tables)
│
├── tests/
│   └── fixtures/                   # Small committed test fixtures (.geojson allowed)
│
└── exports/                        # Generated outputs — entire tree is gitignored
    └── greeneville/
```

---

## Root files

| File | Purpose |
|------|---------|
| **README.md** | Monorepo overview: folder structure table, tech stack table, quick-start pointers to `db/SCHEMA_NAMES.md`, `docs/architecture/TerraCiv_Software_Stack_Report.md`, and `docs/architecture/TerraCiv_Software_Manager_Status_Report.md`. |
| **requirements.txt** | Pinned Python dependencies for the ETL stack: **fiona**, **geopandas**, **pyogrio**, **pyproj**, **shapely**, **tabulate**, and transitive pins. |
| **setup-structure.ps1** | Legacy bootstrap script from before the reorganization. Leave in place — do not re-run against the current repo. |
| **.env.example** | Documents expected environment variables: `DB_*` connection strings and `GIS_DATA_PATH`. Real `.env` is gitignored. |
| **.gitignore** | Excludes GIS rasters/vectors, `exports/`, `node_modules/`, `.svelte-kit/`, `.venv/`, Python artifacts, IDE noise, secrets, logs, OneDrive sync artifacts (`~$*`), and untracked binary reference files. |

---

## `db/`

SQL database work. The **primary copy** of all schema definitions lives here.

| File | Purpose |
|------|---------|
| **SCHEMA_NAMES.md** | **Canonical** 21-schema registry — single source of truth. All DDL files and docs defer to this. A human-browsable copy lives at `docs/architecture/SCHEMA_NAMES.md`. |
| **migrations/000_shared_functions.sql** | Shared trigger functions: `ref.set_updated_at()`, `ref.check_geom_valid()`. Run after `001`. |
| **migrations/001_create_schemas.sql** | `CREATE SCHEMA IF NOT EXISTS` for all 21 schemas + PostGIS extension. Run first. ✓ Complete. |
| **migrations/002_ref_lookups.sql** | All `ref.*` lookup tables and seed data. ✓ Complete. |
| **migrations/_TEMPLATE_schema.sql** | Blank DDL template: standard audit columns, GiST index, `_web` view skeleton, validity constraint. Use as starting point for `003`–`024`. |
| **migrations/** *(003–024, not yet written)* | Full DDL for all 21 schemas — next major work item. See `docs/architecture/TerraCiv_DDL_Handoff_Report.md` for file list and dependency order. |
| **views/** | Reserved for `_web` view definitions (currently placeholder). |
| **functions/** | Reserved for stored functions (parcel identify, etc.) (currently placeholder). |
| **seeds/** | Reserved for reference/lookup data inserts (currently placeholder). |

---

## `etl/`

Python ETL package. All modules are **empty stubs** — implementation is Phase 3, blocked on DDL completion.

| File | Purpose |
|------|---------|
| **`__init__.py`** | Package marker. |
| **cleaners/`__init__.py`** | Ingest → clean transforms (geometry validity, CRS reprojection, field normalization). |
| **pipelines/`__init__.py`** | Pipeline orchestration — wires cleaners → validators → loaders. |
| **validators/`__init__.py`** | Pre-load validation rules (geometry checks, FK integrity). |
| **exporters/`__init__.py`** | GeoPackage / GeoJSON / Shapefile export writers. |
| **utils/`__init__.py`** | Shared helpers (CRS utilities, logging, config loading). |

---

## `api/`

Backend REST API — **Hono framework on Node.js LTS**, TypeScript. Currently placeholder scaffolding only.

| File | Purpose |
|------|---------|
| **package.json** | Dependencies: `hono`, `pg`; dev deps: `typescript`, `@types/node`, `@types/pg`. |
| **tsconfig.json** | TypeScript config: `ESNext` target, `bundler` module resolution, strict mode, output to `dist/`. |
| **src/index.ts** | Hono app entry point — placeholder `GET /` returning a status string. |
| **src/routes/** | One file per schema (e.g. `cadastral.ts`) — placeholder. |
| **src/queries/** | Parameterized SQL query files — placeholder. |
| **src/middleware/** | Error handling, request logging — placeholder. |

---

## `web/`

Frontend — **SvelteKit + TypeScript + OpenLayers**. Currently placeholder scaffolding only.

| File | Purpose |
|------|---------|
| **package.json** | Dependencies: `ol` (OpenLayers); dev deps: `@sveltejs/kit`, `@sveltejs/adapter-node`, `svelte`, `vite`, `typescript`. |
| **svelte.config.js** | SvelteKit config: Node adapter, `vitePreprocess`. |
| **tsconfig.json** | Extends `.svelte-kit/tsconfig.json`; strict, `allowJs`, `sourceMap`. |
| **src/app.html** | Root HTML shell with `%sveltekit.head%` and `%sveltekit.body%` placeholders. |
| **src/routes/+page.svelte** | Root page placeholder (`<h1>TerraCiv</h1>`). |
| **src/lib/components/** | Shared Svelte UI components — placeholder. |
| **src/lib/map/** | OpenLayers map setup and layer configuration — placeholder. |
| **src/lib/api/** | Typed fetch wrappers calling the Hono API — placeholder. |

---

## `deployments/`

Per-municipality YAML configuration. **Rule:** nothing in `db/`, `etl/`, `api/`, or `web/` may reference a specific town — all locality configuration lives here.

| File | Purpose |
|------|---------|
| **_template/config.yaml** | Template: `municipality`, `coordinate_reference_system`, `database`, `parcel_id`, and empty `data_sources` map. Copy per new municipality. |
| **greeneville/config.yaml** | Town of Greeneville, TN: FIPS state **47**, county **059**, place **31280**; working CRS **EPSG:6576**; database `terraciv_greeneville`; `data_sources` to be completed after DDL is applied. |

---

## `docs/`

All project documentation. Split into three tiers:

### `docs/architecture/` — Current authoritative design documents

| File | Purpose |
|------|---------|
| **SCHEMA_NAMES.md** | Human-browsable copy of `db/SCHEMA_NAMES.md`. If diverged, `db/SCHEMA_NAMES.md` is authoritative. |
| **Schema_Design_Progress_Report.md** | Complete Phase 2 deliverable: all 21 schemas, ~70+ tables with columns, FK map, design decisions (20 locked), excluded layers, and next steps. Primary DDL specification. |
| **TerraCiv_DDL_Handoff_Report.md** | DDL writing brief: locked design decisions, dependency-ordered migration file list (`000`–`024`), what NOT to do. Hand this to a database agent to generate the DDL. |
| **TerraCiv_Software_Manager_Status_Report.md** | One-page executive status: phase completion, architecture decisions summary, risks, recommended next steps. |
| **TerraCiv_Software_Stack_Report.md** | Confirmed and locked tech stack: PostgreSQL 16 + PostGIS 3.4, pg_tileserv, pg_featureserv, Hono on Node.js LTS, SvelteKit, OpenLayers. Deferred decisions listed. |
| **LGIM_Design_Infrastructure.md** | ESRI Local Government Information Model reference: schema patterns, PostGIS DDL examples, lookup table patterns, spatial reference strategy. Our schema deviates from LGIM but shares the same philosophy. |
| **tog_gis_inventory.md** | Full Phase 1 GIS data inventory: ~2,100 layers, 87M+ features across 8 departments + external reference data, CRS landscape, authoritative source resolution, schema domain map. |

### `docs/archive/` — Retired / superseded documents

| File | Purpose |
|------|---------|
| **TerraCiv_Architecture_Update_Instructions.md** | One-time alignment runbook used to update schema count from 14→21. Archived — complete. |
| **TERRACIV_REPO_UPDATE_INSTRUCTIONS.md** | Prior repo update instructions. Superseded by the 2026-05-19 reorganization. |
| **TERRACIV_STATUS_2026-05-09.md** | Point-in-time status snapshot. Superseded by `TerraCiv_Software_Manager_Status_Report.md`. |
| **frontend/TerraCiv_Frontend_Project_Instructions.md** | Early frontend planning notes. |
| **frontend/TERRACIV_REPO_REORGANIZATION.md** | v1 reorganization instructions (superseded). |
| **frontend/TERRACIV_REPO_REORGANIZATION_v2.md** | v2 reorganization instructions — executed 2026-05-19 (superseded). |

### `docs/reference/`

Reserved for static binary reference material (e.g. `usa_arcgis_servers.pdf`). Contents are gitignored — tracked only as a placeholder directory.

### `docs/` root files

| File | Purpose |
|------|---------|
| **DIRECTORY_STRUCTURE.md** | This file. |
| **PROJECT_CHARTER.md** | Authoritative TerraCiv vision, naming conventions, phased delivery, and success criteria. |
| **GIT_HISTORY.md** | Git narrative: initial commit PDF removal, history amendment, branch merge notes. |

---

## `context-kits/`

| File | Purpose |
|------|---------|
| **README.md** | How to assemble **context kits**: curated file bundles per project phase for uploading to a Claude Project. Recommends keeping each kit manageable. |

Phase subfolders (`Phase-1-Data-Sources/` through `Phase-4-Additional-Layers/`) are created locally but contain no tracked files.

---

## `prompts/`

| File | Purpose |
|------|---------|
| **context_start.md** | Early planning prompt covering Claude Project setup for municipal GIS work. |
| **conversation-summary-01.md** | Condensed decisions from March 2026: architecture, stack, folder layout, Greeneville config snapshot. |

---

## `scripts/`

| File | Purpose |
|------|---------|
| **exist-inventory-gis.py** | GIS data inventory walker: detects spatial formats (shapefile, GeoPackage, GeoJSON, FileGDB, KML/KMZ, CSV, DXF), prints metadata (CRS, fields, geometry type, feature count), prints summary table. Usage: `python exist-inventory-gis.py <path>`. Requires `requirements.txt`. |

---

## `tests/` and `exports/`

| Path | Purpose |
|------|---------|
| **tests/fixtures/** | Small committed test fixtures. `.geojson` files allowed here by `.gitignore` exception. |
| **exports/greeneville/** | Target directory for generated outputs. Entire `exports/` tree is gitignored. |

---

## Quick rules for agents and contributors

1. **DB schema:** All DDL lives in `db/migrations/`. Schema names are locked in `db/SCHEMA_NAMES.md` — do not add a schema without updating that file first.
2. **ETL:** Python code goes in `etl/`. No town-specific names in `etl/`.
3. **API:** Hono + Node.js LTS only. Routes follow `/api/v1/{schema}/{table}` convention. No Express, Fastify, or Bun runtime.
4. **Frontend:** SvelteKit + TypeScript + OpenLayers. File-based routing under `web/src/routes/`. No React or Vue.
5. **Deployment config:** FIPS codes, CRS choices, DB names, and source URLs go under `deployments/<town>/config.yaml`.
6. **Secrets:** Use `.env` locally; never commit; follow `.env.example`.
7. **Binary / large GIS data:** Do not commit raw layers. Use `exports/` (gitignored) or reference paths in config.

---

*Update this file when you add major directories, new top-level files, or change the role of existing paths.*
*Repository: `OneDrive - TOWN OF GREENEVILLE\code\repos\terraciv`*
