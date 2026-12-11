-- 007_web_schema.sql
-- Schema web and a NOLOGIN role that can use only that schema.
-- Does not grant privileges on any other schema. Safe to re-run.

BEGIN;

SET LOCAL lock_timeout = '120s';

CREATE SCHEMA IF NOT EXISTS web;

DO $body$
BEGIN
    IF NOT EXISTS (SELECT 1 FROM pg_roles WHERE rolname = 'web_reader') THEN
        CREATE ROLE web_reader NOLOGIN;
    ELSE
        ALTER ROLE web_reader NOLOGIN;
    END IF;
END
$body$;

REVOKE ALL ON SCHEMA public FROM web_reader;
REVOKE ALL ON SCHEMA staging FROM web_reader;
REVOKE ALL ON SCHEMA operational FROM web_reader;
REVOKE ALL ON SCHEMA ref FROM web_reader;
REVOKE ALL ON SCHEMA archive FROM web_reader;
REVOKE ALL ON SCHEMA web FROM web_reader;
GRANT USAGE ON SCHEMA web TO web_reader;

INSERT INTO ref.etl_run_log (
    run_id, manifest_id, step, source, target, status,
    rows_in, rows_out, rows_rejected, message
) VALUES (
    'cleanup_20261211', '007', 'web_schema',
    NULL, 'web', 'ok',
    0, 0, 0,
    'role web_reader NOLOGIN; USAGE on schema web only'
);

COMMIT;
