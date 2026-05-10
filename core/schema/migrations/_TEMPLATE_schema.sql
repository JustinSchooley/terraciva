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
    source_agency    TEXT         NOT NULL,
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
