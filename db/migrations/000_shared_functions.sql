-- =============================================================================
-- TerraCiv — 000_shared_functions.sql
-- Shared database functions used across all schemas
-- Requires: ref schema (create with 001_create_schemas.sql first), then run this
-- before table DDL (002+). If migrations sort lexically as 000, 001, 002..., adjust
-- runner order to: 001 → 000 → 002 ...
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
