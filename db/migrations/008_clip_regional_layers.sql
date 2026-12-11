-- 008_clip_regional_layers.sql
-- Copy features that lie fully outside the county envelope plus 1 mile
-- into staging.<table>__outside, then delete them from the operational layer.
-- Only hydro_nhd_flowline, hydro_nhd_waterbody, hydro_nhd_area, and
-- road_airport_runway are touched. Safe to re-run.

BEGIN;

SET LOCAL lock_timeout = '120s';

DO $body$
DECLARE
    v_names   text;
    v_n       bigint;
    v_county  text;
    v_keep    geometry;
    v_layer   text;
    v_q       text;
    v_before  bigint;
    v_after   bigint;
    v_moved   bigint;
    v_layers  text[] := ARRAY[
        'hydro_nhd_flowline',
        'hydro_nhd_waterbody',
        'hydro_nhd_area',
        'road_airport_runway'
    ];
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
        'SELECT ST_Buffer(ST_Envelope(ST_Collect(geom)), 5280)
         FROM operational.%I',
        v_county
    ) INTO v_keep;

    IF v_keep IS NULL OR ST_IsEmpty(v_keep) THEN
        RAISE EXCEPTION 'county boundary %.% has no usable geometry', 'operational', v_county;
    END IF;

    FOREACH v_layer IN ARRAY v_layers LOOP
        IF to_regclass('operational.' || v_layer) IS NULL THEN
            RAISE EXCEPTION 'operational.% is missing; no rows were clipped', v_layer;
        END IF;
    END LOOP;

    FOREACH v_layer IN ARRAY v_layers LOOP
        RAISE NOTICE '008 %', v_layer;
        v_q := v_layer || '__outside';

        EXECUTE format('SELECT count(*) FROM operational.%I', v_layer) INTO v_before;

        EXECUTE format(
            'CREATE TABLE IF NOT EXISTS staging.%I AS
             SELECT src.*, clock_timestamp() AS quarantined_at
             FROM operational.%I src
             WHERE false',
            v_q, v_layer);

        EXECUTE format(
            'INSERT INTO staging.%I
             SELECT src.*, clock_timestamp()
             FROM operational.%I src
             WHERE NOT ST_Intersects(src.geom, $1)
               AND NOT EXISTS (
                   SELECT 1 FROM staging.%I q WHERE q.gid = src.gid
               )',
            v_q, v_layer, v_q
        ) USING v_keep;

        EXECUTE format(
            'DELETE FROM operational.%I AS src
             WHERE NOT ST_Intersects(src.geom, $1)',
            v_layer
        ) USING v_keep;
        GET DIAGNOSTICS v_moved = ROW_COUNT;

        EXECUTE format('SELECT count(*) FROM operational.%I', v_layer) INTO v_after;

        INSERT INTO ref.etl_run_log (
            run_id, manifest_id, step, source, target, status,
            rows_in, rows_out, rows_rejected, message
        ) VALUES (
            'cleanup_20261211', '008', 'clip_regional',
            'operational.' || v_layer, 'staging.' || v_q,
            'ok', v_before, v_after, v_moved,
            'removed rows outside the county envelope buffered 5280 ft'
        );
    END LOOP;
END
$body$;

COMMIT;
