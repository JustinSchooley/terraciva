-- qa_report.sql
-- Checks to read after a migration run. Usage:
--   psql -h <host> -d tog_gis -v run_id=20261208_120000 -f qa_report.sql
-- Every section should return no rows, except section 1 (the run summary)
-- and section 7 (the inventory). Anything listed elsewhere needs a look.

\pset footer off
\echo
\echo '== 1. Run summary (load and promote steps)'
SELECT step, status, count(*) AS layers
FROM ref.etl_run_log WHERE run_id = :'run_id'
GROUP BY step, status ORDER BY step, status;

\echo
\echo '== 2. Errors, refusals and warnings in this run'
SELECT manifest_id, step, status, target, message
FROM ref.etl_run_log
WHERE run_id = :'run_id' AND status <> 'ok'
ORDER BY step, manifest_id;

\echo
\echo '== 3. Geometry columns not in EPSG:6576 (operational and archive)'
SELECT f_table_schema, f_table_name, srid, type
FROM geometry_columns
WHERE f_table_schema IN ('operational', 'archive') AND srid <> 6576;

\echo
\echo '== 4. Invalid or empty geometries left after promotion'
DO $$
DECLARE t record; n bigint;
BEGIN
    CREATE TEMP TABLE IF NOT EXISTS _qa_invalid (tbl text, invalid bigint);
    TRUNCATE _qa_invalid;
    FOR t IN SELECT f_table_schema s, f_table_name n FROM geometry_columns
             WHERE f_table_schema IN ('operational', 'archive') AND f_geometry_column = 'geom' LOOP
        EXECUTE format('SELECT count(*) FROM %I.%I WHERE NOT ST_IsValid(geom) OR ST_IsEmpty(geom)', t.s, t.n) INTO n;
        IF n > 0 THEN INSERT INTO _qa_invalid VALUES (t.s || '.' || t.n, n); END IF;
    END LOOP;
END $$;
SELECT * FROM _qa_invalid ORDER BY tbl;

\echo
\echo '== 5. Wrong-place check: features outside Greene County (likely a projection error)'
\echo '   (extent of operational.bound_county, or of parcel_boundary if the county is not loaded, plus 1 mile)'
DO $$
DECLARE t record; n bigint; v_cty geometry;
BEGIN
    CREATE TEMP TABLE IF NOT EXISTS _qa_outside (tbl text, outside bigint, approx_total bigint);
    TRUNCATE _qa_outside;
    IF to_regclass('operational.bound_county') IS NOT NULL THEN
        SELECT ST_Buffer(ST_Envelope(ST_Collect(geom)), 5280) INTO v_cty FROM operational.bound_county;
    ELSIF to_regclass('operational.parcel_boundary') IS NOT NULL THEN
        SELECT ST_Buffer(ST_Envelope(ST_Collect(geom)), 5280) INTO v_cty FROM operational.parcel_boundary;
    ELSE
        RAISE NOTICE 'neither bound_county nor parcel_boundary is loaded; skipping';
        RETURN;
    END IF;
    FOR t IN SELECT f_table_schema s, f_table_name n FROM geometry_columns
             WHERE f_table_schema IN ('operational', 'archive') AND f_geometry_column = 'geom' LOOP
        EXECUTE format('SELECT count(*) FROM %I.%I WHERE NOT ST_Intersects(geom, $1)', t.s, t.n)
           INTO n USING v_cty;
        IF n > 0 THEN
            INSERT INTO _qa_outside
            SELECT t.s || '.' || t.n, n, (SELECT reltuples::bigint FROM pg_class WHERE oid = (t.s || '.' || t.n)::regclass);
        END IF;
    END LOOP;
END $$;
SELECT * FROM _qa_outside ORDER BY outside DESC;

\echo
\echo '== 6. Rejected rows waiting for review (staging.*__rejected)'
SELECT table_name, (xpath('/row/c/text()', query_to_xml(format('SELECT count(*) AS c FROM staging.%I', table_name), false, true, '')))[1]::text::bigint AS rows
FROM information_schema.tables
WHERE table_schema = 'staging' AND table_name LIKE '%\_\_rejected'
ORDER BY table_name;

\echo
\echo '== 7. Inventory: operational and archive tables with catalog row'
SELECT c.schema_name, c.table_name, c.geometry_type, c.feature_count, c.crs_action,
       c.source_authority, c.last_refreshed
FROM ref.layer_catalog c
ORDER BY c.schema_name, c.table_name;

\echo
\echo '== 8. Tables without a catalog row (should be none)'
SELECT table_schema, table_name
FROM information_schema.tables t
WHERE table_schema IN ('operational', 'archive') AND table_type = 'BASE TABLE'
  AND table_name <> 'edit_history'
  AND NOT EXISTS (SELECT 1 FROM ref.layer_catalog c WHERE c.table_name = t.table_name)
ORDER BY 1, 2;
