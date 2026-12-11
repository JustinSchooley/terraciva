-- 005_quarantine_duplicates.sql
-- Move exact copies out of operational tables. One transaction. Safe to re-run.
-- An exact copy matches on geometry and attributes. gid, source_fid, and the
-- load timestamps are not attributes, so they are not compared.
-- Rows that share a geometry but differ in attributes stay in place and are
-- counted in ref.dup_geometry_review.

BEGIN;

SET LOCAL lock_timeout = '120s';

CREATE TABLE IF NOT EXISTS ref.dup_geometry_review (
    table_name text PRIMARY KEY,
    row_count  bigint NOT NULL,
    logged_at  timestamptz NOT NULL DEFAULT now()
);

DELETE FROM ref.dup_geometry_review;

DO $body$
DECLARE
    t         record;
    v_cols    text;
    v_q       text;
    v_before  bigint;
    v_after   bigint;
    v_moved   bigint;
    v_review  bigint;
    v_status  text;
BEGIN
    FOR t IN
        SELECT f_table_name AS n
        FROM geometry_columns
        WHERE f_table_schema = 'operational'
          AND f_geometry_column = 'geom'
        ORDER BY 1
    LOOP
        RAISE NOTICE '005 %', t.n;

        SELECT string_agg(format('%I', column_name), ', ' ORDER BY ordinal_position)
          INTO v_cols
        FROM information_schema.columns
        WHERE table_schema = 'operational'
          AND table_name = t.n
          AND column_name NOT IN
              ('gid', 'geom', 'source_fid', 'loaded_at', 'created_at', 'updated_at');

        IF v_cols IS NULL OR btrim(v_cols) = '' THEN
            v_cols := 'NULL::text';
        END IF;

        EXECUTE format('SELECT count(*) FROM operational.%I', t.n) INTO v_before;

        EXECUTE 'DROP TABLE IF EXISTS pg_temp._dup_work';
        EXECUTE 'DROP TABLE IF EXISTS pg_temp._dup_move';

        EXECUTE format(
            'CREATE TEMP TABLE _dup_work AS
             SELECT gid,
                    md5(ST_AsBinary(geom)) AS gh,
                    md5((SELECT to_jsonb(attr) FROM LATERAL (SELECT %s) AS attr)::text) AS ah
             FROM operational.%I',
            v_cols, t.n);

        EXECUTE
            'CREATE TEMP TABLE _dup_move AS
             SELECT gid
             FROM (
                 SELECT gid,
                        row_number() OVER (PARTITION BY gh, ah ORDER BY gid) AS rn,
                        count(*) OVER (PARTITION BY gh, ah) AS n
                 FROM _dup_work
             ) s
             WHERE n > 1 AND rn > 1';

        EXECUTE
            'SELECT count(*)
             FROM _dup_work w
             WHERE NOT EXISTS (SELECT 1 FROM _dup_move m WHERE m.gid = w.gid)
               AND w.gh IN (
                   SELECT w2.gh
                   FROM _dup_work w2
                   WHERE NOT EXISTS (SELECT 1 FROM _dup_move m2 WHERE m2.gid = w2.gid)
                   GROUP BY w2.gh
                   HAVING count(DISTINCT w2.ah) > 1
               )'
            INTO v_review;

        v_q := t.n || '__duplicates';

        EXECUTE format(
            'CREATE TABLE IF NOT EXISTS staging.%I AS
             SELECT src.*, clock_timestamp() AS quarantined_at
             FROM operational.%I src
             WHERE false',
            v_q, t.n);

        EXECUTE format(
            'INSERT INTO staging.%I
             SELECT src.*, clock_timestamp()
             FROM operational.%I src
             WHERE src.gid IN (SELECT gid FROM _dup_move)
               AND NOT EXISTS (
                   SELECT 1 FROM staging.%I q WHERE q.gid = src.gid
               )',
            v_q, t.n, v_q);

        EXECUTE format(
            'DELETE FROM operational.%I AS src
             WHERE src.gid IN (SELECT gid FROM _dup_move)',
            t.n);
        GET DIAGNOSTICS v_moved = ROW_COUNT;

        EXECUTE format('SELECT count(*) FROM operational.%I', t.n) INTO v_after;

        IF v_review > 0 THEN
            INSERT INTO ref.dup_geometry_review (table_name, row_count)
            VALUES (t.n, v_review);
            v_status := 'warn';
        ELSE
            v_status := 'ok';
        END IF;

        INSERT INTO ref.etl_run_log (
            run_id, manifest_id, step, source, target, status,
            rows_in, rows_out, rows_rejected, duplicate_geoms, message
        ) VALUES (
            'cleanup_20261211', '005', 'quarantine_duplicates',
            'operational.' || t.n, 'staging.' || v_q, v_status,
            v_before, v_after, v_moved, v_review,
            CASE
                WHEN v_moved = 0 AND v_review = 0 THEN 'no exact duplicates'
                ELSE 'moved exact copies; shared geometries with different attributes were left in place'
            END
        );

        EXECUTE 'DROP TABLE IF EXISTS pg_temp._dup_work';
        EXECUTE 'DROP TABLE IF EXISTS pg_temp._dup_move';
    END LOOP;
END
$body$;

COMMIT;
