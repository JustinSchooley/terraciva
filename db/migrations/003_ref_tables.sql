-- 003_ref_tables.sql
-- Layer catalog, ordinance register and ETL run log.
-- Idempotent: creates what is missing and adds missing columns to an existing catalog.

BEGIN;

CREATE TABLE IF NOT EXISTS ref.layer_catalog (
    table_name       text PRIMARY KEY,
    display_name     text,
    domain           text,
    tags             text[],
    description      text,
    source_authority text,
    source_file      text,
    original_crs     text,
    source_date      date,
    update_frequency text,
    last_refreshed   date,
    metadata_quality text,
    known_issues     text,
    updated_at       timestamptz NOT NULL DEFAULT now()
);
ALTER TABLE ref.layer_catalog
    ADD COLUMN IF NOT EXISTS schema_name   text,
    ADD COLUMN IF NOT EXISTS geometry_type text,
    ADD COLUMN IF NOT EXISTS feature_count bigint,
    ADD COLUMN IF NOT EXISTS crs_action    text,
    ADD COLUMN IF NOT EXISTS manifest_id   text;

CREATE TABLE IF NOT EXISTS ref.ordinance (
    ord_no         text PRIMARY KEY,
    instrument     text NOT NULL DEFAULT 'ordinance',  -- ordinance | resolution
    ord_type       text NOT NULL,                      -- rezoning | annexation | text-amendment | other
    title          text,
    adopted_date   date,
    effective_date date,
    code_section   text,
    doc_link       text,
    notes          text
);

CREATE TABLE IF NOT EXISTS ref.etl_run_log (
    log_id         bigint GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    run_id         text        NOT NULL,
    manifest_id    text,
    step           text        NOT NULL,   -- load | promote
    source         text,
    target         text,
    status         text        NOT NULL,   -- ok | warn | error | refused
    rows_in        bigint,
    rows_out       bigint,
    rows_rejected  bigint,
    invalid_fixed  bigint,
    duplicate_geoms bigint,
    message        text,
    logged_at      timestamptz NOT NULL DEFAULT now()
);
CREATE INDEX IF NOT EXISTS idx_etl_run_log_run ON ref.etl_run_log (run_id);

COMMIT;
