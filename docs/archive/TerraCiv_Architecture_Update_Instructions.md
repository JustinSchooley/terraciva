# TerraCiv — Architecture Update Instructions
## For: Cursor IDE Agent Execution
## From: PostGIS Database Architecture Review
## Date: April 25, 2026 (updated May 9, 2026 — 21-schema architecture finalized)

---

## Purpose

This document contains **7 sequential prompts** for Cursor to update the TerraCiv project
files so that all documents, DDL, and project artifacts reflect the recommendations from
the PostGIS architecture review. Each prompt is self-contained and includes acceptance
criteria so you can verify the output before moving to the next.

**Execution order matters.** Run them 1 through 7 in sequence. Prompts 1–3 update
existing project documents. Prompts 4–7 create new files that don't exist yet.

**Status as of May 9, 2026:** The 21-schema architecture is finalized and committed.
Prompts 1–7 below are retained as an audit trail. The `001_create_schemas.sql` in Prompt 6
reflects the final 21-schema set. See `core/SCHEMA_NAMES.md` for the canonical registry.

---

## Pre-Flight Checklist

Before running any prompts, confirm these files exist in your repo:

```
terraciv/notes/
├── tog_gis_inventory.MD
├── Schema_Design_Progress_Report.md
├── LGIM_Design_Infrastructure.md
└── TerraCiv_DDL_Handoff_Report.md

terraciv/
├── core/
│   ├── SCHEMA_NAMES.md              ← canonical schema registry
│   └── schema/
│       └── migrations/              ← DDL files go here (Prompts 5–7)
└── deployments/
    └── greeneville/
        └── config.yaml              ← updated in Prompt 4
```

If `core/schema/migrations/` doesn't exist yet, create it:
```bash
mkdir -p core/schema/migrations
```

---

## Prompt 1 — Fix CRS Inconsistency in Inventory Document

### File to edit
`notes/tog_gis_inventory.MD`

### Cursor Prompt

```
Open `notes/tog_gis_inventory.MD`.

In Section 2 ("Coordinate Reference System (CRS) Landscape"), the CRS Target Summary
currently reads:

    Storage CRS: EPSG:4326 (WGS 84) — all geometry stored in geographic coordinates
    Working CRS: EPSG:6576 (NAD83(2011) / Tennessee State Plane) — used for spatial
    analysis and display

This is WRONG. It reflects an earlier decision that was overridden during Phase 2.

Replace those two lines with:

    Storage CRS: EPSG:6576 (NAD83(2011) / Tennessee State Plane) — all geometry stored
    in projected coordinates for high-precision local analysis
    Web-Serving CRS: EPSG:4326 (WGS 84) — served via _web views using ST_Transform

Do NOT change anything else in the document. Save the file.
```

### Acceptance Criteria
- [ ] Section 2 now says Storage CRS is EPSG:6576
- [ ] Section 2 now says Web-Serving CRS is EPSG:4326
- [ ] No other content in the file was modified
- [ ] The CRS action table below it is unchanged (it's still correct — it shows reprojection targets)

---

## Prompt 2 — Update Schema Design Progress Report

### File to edit
`notes/Schema_Design_Progress_Report.md`

### Cursor Prompt

```
Open `notes/Schema_Design_Progress_Report.md`.

Make the following 4 targeted edits. Do NOT restructure or rewrite existing content.

--- EDIT 1: Fix parcel_id type in cadastral.parcels key columns (Section 6) ---

In the "Key columns — cadastral.parcels" code block, the line currently reads:

    parcel_id    TEXT UNIQUE NOT NULL,   -- Greene County PIN (format TBD — see open questions)

Replace it with:

    parcel_id    CHAR(16) UNIQUE NOT NULL
                 CHECK (length(trim(trailing ' ' from parcel_id)) >= 12),
                 -- Greene County PARID, fixed-width 16 chars, spaces significant

NOTE: We are using CHAR(16) per the DDL Handoff decision. The CHECK constraint prevents
truncated or empty values from entering while preserving interior spaces.

--- EDIT 2: Fix the _web view pattern (Section 4) ---

In Section 4 "Standard Design Patterns", the web-facing view pattern currently reads:

    CREATE VIEW <schema>.<table>_web AS
    SELECT *, ST_Transform(geom, 4326) AS geom_4326
    FROM <schema>.<table>
    WHERE valid_to IS NULL;

Replace the entire view block with:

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

--- EDIT 3: Add geometry validity note to Section 4 ---

After the "Lookup Table Pattern" subsection in Section 4, add a new subsection:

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

--- EDIT 4: Add temporal uniqueness note to Section 4 ---

After the new "Geometry Validity Enforcement" subsection, add:

    ### Temporal Uniqueness (Current Record Guard)
    ```sql
    -- Prevents duplicate "current" records for the same entity.
    -- Applied to backbone tables: parcels, addresses, road_centerlines.
    CREATE UNIQUE INDEX uq_<table>_current
        ON <schema>.<table> (<entity>_id)
        WHERE valid_to IS NULL;
    ```

Save the file.
```

### Acceptance Criteria
- [ ] `parcel_id` line uses `CHAR(16)` with a CHECK constraint
- [ ] `_web` view pattern explicitly lists columns and has single `geom` output in 4326
- [ ] New "Geometry Validity Enforcement" subsection exists in Section 4
- [ ] New "Temporal Uniqueness" subsection exists in Section 4
- [ ] All other content untouched

---

## Prompt 3 — Update DDL Handoff Report

### File to edit
`notes/TerraCiv_DDL_Handoff_Report.md`

### Cursor Prompt

```
Open `notes/TerraCiv_DDL_Handoff_Report.md`.

Make the following 3 targeted additions. Do NOT modify existing locked decisions.

--- ADDITION 1: Add to Section 3 "Key Design Decisions" ---

After the "Specific Decisions" subsection (the last bullet about MSPAB), add a new
subsection:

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
      each schema's DDL file.
    - **FK column indexes:** Every foreign key column gets an explicit B-tree index.
      PostgreSQL does NOT auto-create indexes on the referencing side of a FK.
    - **`_web` views:** Must explicitly list columns (no `SELECT *`) to avoid exposing
      two geometry columns. The transformed column is aliased as `geom`.
    - **1:1 FK enforcement:** `transportation.road_maintenance.road_id` must have a
      UNIQUE constraint to enforce the 1:1 cardinality with `road_centerlines`.

--- ADDITION 2: Add to Section 6 "DDL Migration Files to Write" ---

After the existing file list, add one more file:

    └── 024_triggers.sql         — updated_at trigger function + BEFORE UPDATE triggers
                                   on all tables (can also be appended per-schema file)

--- ADDITION 3: Add to Section 8 "What NOT to Do" ---

Add these bullets to the existing list:

    - **Do not use `SELECT *` in `_web` views.** Explicitly list columns.
    - **Do not skip `ST_IsValid` constraints** on polygon/linestring geometry columns.
    - **Do not forget FK column indexes.** PostgreSQL auto-indexes the referenced (PK)
      side, NOT the referencing (FK) side.

Save the file.
```

### Acceptance Criteria
- [ ] New "Additional DDL Requirements" subsection exists in Section 3
- [ ] `024_triggers.sql` added to migration file list
- [ ] Three new bullets added to Section 8
- [ ] All existing locked decisions are unchanged

---

## Prompt 4 — Create the `ref.set_updated_at()` Trigger Function

### File to create
`core/schema/migrations/000_shared_functions.sql`

### Cursor Prompt

```
Create a new file: `core/schema/migrations/000_shared_functions.sql`

This file defines shared database functions used across all schemas. It runs before
all other migration files.

Write the following content exactly:

```sql
-- =============================================================================
-- TerraCiv — 000_shared_functions.sql
-- Shared database functions used across all schemas
-- Must run BEFORE any schema-specific DDL
-- =============================================================================

-- -------------------------------------------------
-- updated_at trigger function
-- Sets updated_at = now() on every UPDATE
-- Applied to every table via BEFORE UPDATE trigger
-- -------------------------------------------------
CREATE OR REPLACE FUNCTION ref.set_updated_at()
RETURNS TRIGGER
LANGUAGE plpgsql
AS $$
BEGIN
    NEW.updated_at = now();
    RETURN NEW;
END;
$$;

COMMENT ON FUNCTION ref.set_updated_at()
    IS 'Trigger function: sets updated_at to current timestamp on row update';

-- -------------------------------------------------
-- Geometry validity check helper (optional convenience)
-- Usage: SELECT ref.check_geom_valid('cadastral', 'parcels');
-- Returns count of invalid geometries and their reasons
-- -------------------------------------------------
CREATE OR REPLACE FUNCTION ref.check_geom_valid(
    p_schema TEXT,
    p_table TEXT
)
RETURNS TABLE(gid INTEGER, reason TEXT, location GEOMETRY)
LANGUAGE plpgsql
AS $$
BEGIN
    RETURN QUERY EXECUTE format(
        'SELECT gid, (ST_IsValidDetail(geom)).reason,
                (ST_IsValidDetail(geom)).location
         FROM %I.%I
         WHERE NOT ST_IsValid(geom)',
        p_schema, p_table
    );
END;
$$;

COMMENT ON FUNCTION ref.check_geom_valid(TEXT, TEXT)
    IS 'Returns invalid geometries with reasons. Use before VALIDATE CONSTRAINT.';
```

IMPORTANT: This file assumes the `ref` schema already exists. It must run AFTER
`001_create_schemas.sql` but is numbered 000 to indicate it contains foundational
functions. Adjust execution order in your migration runner if needed — the actual
dependency is: 001 (schemas) → 000 (functions) → 002+ (tables).

Alternatively, move this content into `002_ref_lookups.sql` before the lookup table
definitions if your migration runner strictly follows numeric order.

Save the file.
```

### Acceptance Criteria
- [ ] File exists at `core/schema/migrations/000_shared_functions.sql`
- [ ] `ref.set_updated_at()` function is defined
- [ ] `ref.check_geom_valid()` helper function is defined
- [ ] Both functions are in the `ref` schema
- [ ] SQL is syntactically valid

---

## Prompt 5 — Create a DDL Template with All Patterns

### File to create
`core/schema/migrations/_TEMPLATE_schema.sql`

### Cursor Prompt

```
Create a new file: `core/schema/migrations/_TEMPLATE_schema.sql`

This is a reference template showing every DDL pattern that must be followed in all
migration files. It is NOT executed — it's a guide for writing the actual DDL files.

Write the following content:

```sql
-- =============================================================================
-- TerraCiv — DDL Template
-- This file is a REFERENCE TEMPLATE — do not execute directly.
-- Copy patterns from here when writing schema-specific DDL files.
-- =============================================================================

-- =============================================================================
-- PATTERN 1: Table with polygon geometry
-- =============================================================================
CREATE TABLE <schema>.<table_name> (
    -- Surrogate PK (GIS tool compatibility — QGIS, MapServer expect integer PK)
    gid              SERIAL PRIMARY KEY,

    -- Natural key (stable identifier from source data)
    <entity>_id      TEXT UNIQUE NOT NULL,
    -- For parcels specifically: CHAR(16) UNIQUE NOT NULL with CHECK constraint

    -- Domain-specific columns
    name             TEXT,
    status           TEXT REFERENCES ref.feature_status(code),
    -- ... additional columns ...

    -- Standard audit columns (EVERY table, no exceptions)
    source_agency    TEXT         NOT NULL,  -- references ref.organizations(org_code)
    source_dataset   TEXT         NOT NULL,
    source_crs       INTEGER,
    source_date      DATE,
    valid_from       TIMESTAMPTZ  NOT NULL DEFAULT now(),
    valid_to         TIMESTAMPTZ,
    updated_at       TIMESTAMPTZ  NOT NULL DEFAULT now(),

    -- Typed geometry with SRID 6576 (NAD83(2011) Tennessee State Plane)
    geom             GEOMETRY(MULTIPOLYGON, 6576) NOT NULL
);

-- =============================================================================
-- PATTERN 2: Required indexes
-- =============================================================================

-- Spatial index (GiST) — EVERY geometry column
CREATE INDEX idx_<table>_geom
    ON <schema>.<table_name> USING GIST (geom);

-- FK column indexes — PostgreSQL does NOT auto-create these
CREATE INDEX idx_<table>_<fk_column>
    ON <schema>.<table_name> (<fk_column>);

-- NOTE: The UNIQUE constraint on <entity>_id automatically creates a B-tree index.
-- No need to create an additional index on the natural key.

-- =============================================================================
-- PATTERN 3: Geometry validity constraint
-- =============================================================================

-- Use NOT VALID during DDL so ETL loads aren't blocked.
-- Run VALIDATE CONSTRAINT after ETL completes.
ALTER TABLE <schema>.<table_name>
    ADD CONSTRAINT chk_<table>_geom_valid
    CHECK (ST_IsValid(geom)) NOT VALID;

-- Post-ETL validation:
-- ALTER TABLE <schema>.<table_name> VALIDATE CONSTRAINT chk_<table>_geom_valid;

-- =============================================================================
-- PATTERN 4: Temporal uniqueness guard (backbone tables only)
-- =============================================================================

-- Prevents two "current" records for the same entity.
-- Apply to: parcels, addresses, road_centerlines, and any other
-- table where duplicate current records would break _web views or FK lookups.
CREATE UNIQUE INDEX uq_<table>_current
    ON <schema>.<table_name> (<entity>_id)
    WHERE valid_to IS NULL;

-- =============================================================================
-- PATTERN 5: updated_at trigger
-- =============================================================================

-- The function ref.set_updated_at() is defined in 000_shared_functions.sql.
-- Apply this trigger to EVERY table.
CREATE TRIGGER trg_<table>_updated_at
    BEFORE UPDATE ON <schema>.<table_name>
    FOR EACH ROW
    EXECUTE FUNCTION ref.set_updated_at();

-- =============================================================================
-- PATTERN 6: Web-facing view
-- =============================================================================

-- Every spatial table gets a _web view.
-- Rules:
--   1. WHERE valid_to IS NULL  (current records only)
--   2. ST_Transform(geom, 4326) AS geom  (single geometry column in WGS84)
--   3. Explicitly list columns  (no SELECT *)
--   4. Omit internal columns if not needed for web consumers

CREATE VIEW <schema>.<table_name>_web AS
SELECT
    gid,
    <entity>_id,
    name,
    status,
    source_agency,
    source_dataset,
    ST_Transform(geom, 4326) AS geom
FROM <schema>.<table_name>
WHERE valid_to IS NULL;

-- =============================================================================
-- PATTERN 7: Lookup table (replaces ESRI domains)
-- =============================================================================

CREATE TABLE ref.<domain>_lkp (
    code        TEXT PRIMARY KEY,
    description TEXT NOT NULL,
    active      BOOLEAN NOT NULL DEFAULT true
);

-- Seed with known values:
INSERT INTO ref.<domain>_lkp (code, description) VALUES
    ('VALUE1', 'Description 1'),
    ('VALUE2', 'Description 2');

-- Referenced as:
--   some_column TEXT REFERENCES ref.<domain>_lkp(code)

-- =============================================================================
-- PATTERN 8: 1:1 overlay table (e.g., road_maintenance → road_centerlines)
-- =============================================================================

CREATE TABLE <schema>.<overlay_table> (
    gid          SERIAL PRIMARY KEY,

    -- UNIQUE enforces 1:1 cardinality
    <parent>_id  TEXT UNIQUE NOT NULL
                 REFERENCES <schema>.<parent_table>(<parent>_id),

    -- overlay-specific columns
    surface_type TEXT,
    last_paved   DATE,

    -- audit columns ...
    source_agency   TEXT NOT NULL,
    source_dataset  TEXT NOT NULL,
    source_crs      INTEGER,
    source_date     DATE,
    valid_from      TIMESTAMPTZ NOT NULL DEFAULT now(),
    valid_to        TIMESTAMPTZ,
    updated_at      TIMESTAMPTZ NOT NULL DEFAULT now(),

    -- Geometry (same as parent — copied, not referenced)
    geom         GEOMETRY(MULTILINESTRING, 6576) NOT NULL
);
```

Save the file.
```

### Acceptance Criteria
- [ ] File exists at `core/schema/migrations/_TEMPLATE_schema.sql`
- [ ] All 8 patterns are documented
- [ ] Patterns match the decisions in the DDL Handoff Report
- [ ] Template is clearly marked as non-executable

---

## Prompt 6 — Write `001_create_schemas.sql`

### File to create
`core/schema/migrations/001_create_schemas.sql`

**Status:** COMPLETE as of May 9, 2026. The file was written with the final 21-schema
architecture. The content below is the authoritative version.

### Cursor Prompt

```
Create a new file: `core/schema/migrations/001_create_schemas.sql`

This is the first migration file. It creates all 21 PostgreSQL schemas and enables
required extensions. It must be idempotent (safe to run multiple times).

Write the following content:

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

Save the file.
```

### Acceptance Criteria
- [ ] File exists at `core/schema/migrations/001_create_schemas.sql`
- [ ] All 21 schemas created with `IF NOT EXISTS`
- [ ] Every schema has a `COMMENT ON SCHEMA`
- [ ] PostGIS extension enabled
- [ ] SRID 6576 existence check included
- [ ] File is idempotent
- [ ] `grep -c "CREATE SCHEMA" 001_create_schemas.sql` returns `21`

---

## Prompt 7 — Verification Checklist: Review All Changes

### This is a review prompt — no file edits

### Cursor Prompt

```
I've made a series of updates to the TerraCiv project files based on an architecture
review. Please review the following files and verify consistency across all of them.
Do NOT make changes — only report discrepancies.

Files to review:
1. `notes/tog_gis_inventory.MD` — Section 2 CRS Target Summary
2. `notes/Schema_Design_Progress_Report.md` — Sections 4 and 6
3. `notes/TerraCiv_DDL_Handoff_Report.md` — Sections 3, 6, and 8
4. `core/schema/migrations/000_shared_functions.sql`
5. `core/schema/migrations/001_create_schemas.sql`
6. `core/schema/migrations/_TEMPLATE_schema.sql`
7. `core/SCHEMA_NAMES.md`

Check the following cross-document consistency rules:

RULE 1 — CRS CONSISTENCY
- All documents must agree: Storage CRS = EPSG:6576, Web = EPSG:4326
- `001_create_schemas.sql` must check for SRID 6576
- `_TEMPLATE_schema.sql` geometry columns must use SRID 6576
- `_web` view pattern must use ST_Transform(geom, 4326)

RULE 2 — PARCEL ID FORMAT
- DDL Handoff says CHAR(16). Schema Progress Report should match.
- Template should note CHAR(16) as a special case for parcels.

RULE 3 — AUDIT COLUMNS
- All 3 documents must list the same 7 audit columns in the same order:
  source_agency, source_dataset, source_crs, source_date,
  valid_from, valid_to, updated_at

RULE 4 — SCHEMA COUNT
- All documents must agree on 21 schemas (updated from 14)
- `001_create_schemas.sql` must create exactly 21 schemas
- Schema names must match SCHEMA_NAMES.md exactly
- Renamed schemas: energy→utilities_electric, schools→education, parks→recreation
- New schemas: planning, aeronautical, environment, emergency_management,
  facilities, solid_waste, basemap

RULE 5 — MIGRATION FILE LIST
- DDL Handoff Section 6 should list 001 through 024 (updated from 017)
- 023_web_views.sql replaces 016_web_views.sql
- 024_triggers.sql replaces 017_triggers.sql
- New schema files: 005, 007, 010, 016, 017, 020, 022

RULE 6 — NEW PATTERNS
- Geometry validity constraint pattern appears in Progress Report AND Template
- Temporal uniqueness pattern appears in Progress Report AND Template
- updated_at trigger pattern appears in DDL Handoff AND Template
- FK column indexing requirement appears in DDL Handoff AND Template

Report any inconsistencies as a numbered list. If everything is consistent, say
"All documents are aligned — ready to proceed with DDL file 002_ref_lookups.sql."
```

### Acceptance Criteria
- [ ] Cursor reports zero inconsistencies, OR
- [ ] Cursor identifies specific discrepancies that you can fix before proceeding

---

## After All 7 Prompts Complete

Your project is now aligned and ready for DDL writing. The next phase is writing the
actual schema DDL files (`002` through `022`) plus `023_web_views.sql` and `024_triggers.sql`.
The recommended order is:

| File | Dependency | Why This Order |
|---|---|---|
| `002_ref_lookups.sql` | Only needs `ref` schema | All other tables FK to lookups |
| `003_cadastral.sql` | Needs `ref` lookups | Backbone — everything FKs to parcels |
| `004_administrative.sql` | Needs `ref` | No FKs to other domain schemas |
| `005_planning.sql` | Needs `ref` | No FKs to other domain schemas |
| `006_transportation.sql` | Needs `ref` | Self-contained domain |
| `007_aeronautical.sql` | Needs `ref` | Self-contained domain |
| `008_hydrography.sql` | Needs `ref` | Self-contained domain |
| `009_flood.sql` | Needs `ref` | Internal FKs only (firm_panels) |
| `010_environment.sql` | Needs `ref` | Self-contained domain |
| `011_utilities_water.sql` | Needs `ref` + `cadastral` | Laterals FK to parcels |
| `012_utilities_sewer.sql` | Needs `ref` + `cadastral` | Laterals/cleanouts FK to parcels |
| `013_utilities_storm.sql` | Needs `ref` | Self-contained domain |
| `014_utilities_electric.sql` | Needs `ref` | Self-contained domain |
| `017_facilities.sql` | Needs `ref` | FK anchor for public_safety extension tables |
| `015_public_safety.sql` | Needs `ref` + `facilities` | fire_stations FK to facilities |
| `016_emergency_management.sql` | Needs `ref` + `facilities` | shelter_locations FK to facilities |
| `018_education.sql` | Needs `ref` | Self-contained domain |
| `019_recreation.sql` | Needs `ref` | Self-contained domain |
| `020_solid_waste.sql` | Needs `ref` | Self-contained domain |
| `021_census.sql` | Needs `ref` | Self-contained domain |
| `022_basemap.sql` | Needs `ref` | Self-contained domain |
| `023_web_views.sql` | Needs ALL above | Views reference all tables |
| `024_triggers.sql` | Needs ALL above | Applies triggers to all tables |

For each DDL file, follow every pattern in `_TEMPLATE_schema.sql`. The Schema Design
Progress Report Section 6 has the complete column inventory per table.

---

## Quick Reference: All Recommendations Summary

| # | Recommendation | Where Implemented |
|---|---|---|
| 1 | `parcel_id` as `CHAR(16)` with CHECK | Progress Report, DDL Handoff, `003_cadastral.sql` |
| 2 | `_web` views: explicit columns, single `geom` | Progress Report, DDL Handoff, Template, `023_web_views.sql` |
| 3 | `ST_IsValid` CHECK constraints | Progress Report, DDL Handoff, Template, all DDL files |
| 4 | Temporal uniqueness partial index | Progress Report, Template, backbone DDL files |
| 5 | FK column B-tree indexes | DDL Handoff, Template, all DDL files with FKs |
| 6 | `ref.set_updated_at()` trigger | `000_shared_functions.sql`, `024_triggers.sql` |
| 7 | 1:1 UNIQUE on `road_maintenance.road_id` | Template, `006_transportation.sql` |
| 8 | CRS fix in inventory | `notes/tog_gis_inventory.MD` Section 2 |
| 9 | 21-schema architecture | `core/SCHEMA_NAMES.md`, `001_create_schemas.sql` |
| 10 | `ref.organizations` replaces free-text `source_agency` | `002_ref_lookups.sql`, all tables |

---

*Generated from TerraCiv PostGIS Architecture Review — April 25, 2026*
*Updated for 21-schema finalization — May 9, 2026*
