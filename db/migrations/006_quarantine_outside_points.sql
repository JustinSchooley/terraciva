-- 006_quarantine_outside_points.sql
-- Move features that lie fully outside the county polygon plus 1 mile
-- (5280 feet, EPSG:6576) into staging.<table>__outside.
-- Point and multipoint operational layers are included. bldg_footprint is a
-- polygon layer and is included because it is a named outlier case.
-- Stops if ref.layer_catalog does not contain exactly one county polygon.

BEGIN;

SET LOCAL lock_timeout = '120s';

DO $body$
DECLARE
    t         record;
    v_names   text;
    v_n       bigint;
    v_county  text;
    v_keep    geometry;
    v_q       text;
    v_before  bigint;
    v_after   bigint;
    v_moved   bigint;
BEGIN
    SELECT string_agg(table_name, ', ' ORDER BY table_name), count(*)
      INTO v_names, v_n
    FROM ref.layer_catalog
    WHERE schema_name = 'operational'
      AND geometry_type ILIKE '%polygon%'
      AND table_name ~* '(^|_)county($|_)'
      AND table_name !~* 'school';

    IF v_n IS DISTINCT FROM 1 THEN
        RAISE EXCEPTION
            'expected one county boundary in ref.layer_catalog, found %: %',
            COALESCE(v_n, 0), COALESCE(v_names, '(none)');
    END IF;

    v_county := v_names;

    EXECUTE format(
        'SELECT ST_Buffer(ST_UnaryUnion(ST_Collect(geom)), 5280)
         FROM operational.%I',
        v_county
    ) INTO v_keep;

    IF v_keep IS NULL OR ST_IsEmpty(v_keep) THEN
        RAISE EXCEPTION 'county boundary %.% has no usable geometry', 'operational', v_county;
    END IF;

    FOR t IN
        SELECT f_table_name AS n
        FROM geometry_columns
        WHERE f_table_schema = 'operational'
          AND f_geometry_column = 'geom'
          AND (
              type IN ('POINT', 'MULTIPOINT')
              OR f_table_name = 'bldg_footprint'
          )
        ORDER BY 1
    LOOP
        RAISE NOTICE '006 %', t.n;
        v_q := t.n || '__outside';

        EXECUTE format('SELECT count(*) FROM operational.%I', t.n) INTO v_before;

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
             WHERE NOT ST_Intersects(src.geom, $1)
               AND NOT EXISTS (
                   SELECT 1 FROM staging.%I q WHERE q.gid = src.gid
               )',
            v_q, t.n, v_q
        ) USING v_keep;

        EXECUTE format(
            'DELETE FROM operational.%I AS src
             WHERE NOT ST_Intersects(src.geom, $1)',
            t.n
        ) USING v_keep;
        GET DIAGNOSTICS v_moved = ROW_COUNT;

        EXECUTE format('SELECT count(*) FROM operational.%I', t.n) INTO v_after;

        INSERT INTO ref.etl_run_log (
            run_id, manifest_id, step, source, target, status,
            rows_in, rows_out, rows_rejected, message
        ) VALUES (
            'cleanup_20261211', '006', 'quarantine_outside',
            'operational.' || t.n, 'staging.' || v_q,
            'ok', v_before, v_after, v_moved,
            'county boundary operational.' || v_county || ' buffered 5280 ft'
        );
    END LOOP;
END
$body$;

COMMIT;
