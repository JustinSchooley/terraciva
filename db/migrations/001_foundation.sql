-- 001_foundation.sql
-- PostGIS, the five lifecycle schemas and the shared updated_at trigger function.
-- Idempotent: safe to run on a database that already has 001/002 applied.

BEGIN;

CREATE EXTENSION IF NOT EXISTS postgis;

CREATE SCHEMA IF NOT EXISTS staging;      -- raw loads, exactly as they arrived
CREATE SCHEMA IF NOT EXISTS operational;  -- cleaned, named production layers
CREATE SCHEMA IF NOT EXISTS ref;          -- catalog, code lists, ordinances, ETL log
CREATE SCHEMA IF NOT EXISTS archive;      -- edit history and dated snapshots
CREATE SCHEMA IF NOT EXISTS web;          -- published views only (empty for now)

CREATE OR REPLACE FUNCTION ref.set_updated_at() RETURNS trigger
LANGUAGE plpgsql AS $$
BEGIN
    NEW.updated_at := now();
    RETURN NEW;
END $$;

COMMIT;
