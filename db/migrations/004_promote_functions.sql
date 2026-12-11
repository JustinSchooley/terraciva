-- 004_promote_functions.sql
-- Cleansing and promotion from staging to operational/archive.
--   ref.cleanse_geom(geom, type)  repairs one geometry
--   ref.promote_layer(...)        builds one cleaned table from one staging table
-- Every promotion writes one row to ref.etl_run_log and upserts ref.layer_catalog.

BEGIN;

-- ---------------------------------------------------------------------------
-- Geometry repair: 2D, no curves, valid, one geometry type, single-part points.
-- Returns NULL when nothing usable is left (the row is then rejected, not lost:
-- it is copied to staging.<table>__rejected for review).
-- ---------------------------------------------------------------------------
CREATE OR REPLACE FUNCTION ref.cleanse_geom(g geometry, target_type text)
RETURNS geometry
LANGUAGE plpgsql IMMUTABLE AS $$
DECLARE
    x geometry;
    d integer;
BEGIN
    IF g IS NULL OR ST_IsEmpty(g) THEN
        RETURN NULL;
    END IF;
    IF ST_SRID(g) <> 6576 THEN
        RAISE EXCEPTION 'cleanse_geom expects SRID 6576, got %', ST_SRID(g);
    END IF;

    x := ST_Force2D(g);
    IF ST_HasArc(x) THEN
        x := ST_CurveToLine(x);
    END IF;
    IF NOT ST_IsValid(x) THEN
        x := ST_MakeValid(x);
    END IF;

    d := CASE target_type WHEN 'MultiPolygon' THEN 3 WHEN 'MultiLineString' THEN 2 ELSE 1 END;
    x := ST_CollectionExtract(x, d);
    IF x IS NULL OR ST_IsEmpty(x) THEN
        RETURN NULL;
    END IF;

    IF target_type = 'Point' THEN
        IF ST_NumGeometries(x) <> 1 THEN
            RETURN NULL;                      -- multi-part point: send to review
        END IF;
        RETURN ST_GeometryN(x, 1);
    END IF;
    RETURN ST_Multi(x);
END $$;

-- ---------------------------------------------------------------------------
-- Shapefile dates arrive in staging as text 'YYYY/MM/DD' (see load_staging.ps1).
-- Blank, 0000/00/00 and impossible dates become NULL instead of failing the load.
-- ---------------------------------------------------------------------------
CREATE OR REPLACE FUNCTION ref.safe_date(t text)
RETURNS date
LANGUAGE plpgsql IMMUTABLE AS $$
BEGIN
    IF t IS NULL OR t !~ '^\d{4}/\d{2}/\d{2}$' OR left(t, 4) = '0000' THEN
        RETURN NULL;
    END IF;
    RETURN to_date(t, 'YYYY/MM/DD');
EXCEPTION WHEN OTHERS THEN
    RETURN NULL;
END $$;

-- ---------------------------------------------------------------------------
-- Promote one staging table.
-- Refuses (returns 'refused: ...') instead of overwriting when:
--   * the target is an archive snapshot that already exists, or
--   * the target already has recorded edits (archive.edit_history or an older
--     archive.<table>_history table).
-- Pass p_force => true only after reviewing what would be lost.
-- ---------------------------------------------------------------------------
CREATE OR REPLACE FUNCTION ref.promote_layer(
    p_run_id           text,
    p_manifest_id      text,
    p_staging_table    text,
    p_target_schema    text,
    p_target_table     text,
    p_geom_type        text,
    p_source_authority text,
    p_source_file      text,
    p_original_crs     text,
    p_crs_action       text,
    p_domain           text,
    p_rename           text    DEFAULT '',
    p_track_history    boolean DEFAULT false,
    p_force            boolean DEFAULT false,
    p_notes            text    DEFAULT ''
) RETURNS text
LANGUAGE plpgsql AS $$
DECLARE
    v_src       regclass;
    v_tgt       text := format('%I.%I', p_target_schema, p_target_table);
    v_rej       text := format('staging.%I', left(p_staging_table, 52) || '__rejected');
    v_srid      integer;
    v_map       jsonb := '{}'::jsonb;
    v_pair      text;
    v_reserved  text[] := ARRAY['gid','geom','source','source_file','source_fid',
                                'loaded_at','created_at','updated_at'];
    v_drop      text[] := ARRAY['objectid','objectid_1','fid','ogc_fid','shape_leng','shape_area',
                                'shape_length','shape__are','shape__len','shape_le_1','shape_ar_1',
                                'st_area_sh','st_length_','shape_star','shape_stle'];
    v_defs      text := '';
    v_ins       text := '';
    v_sel       text := '';
    v_new       text;
    v_is_date   boolean;
    a           record;
    v_in        bigint;
    v_out       bigint;
    v_nullg     bigint;
    v_invalid   bigint;
    v_rejected  bigint;
    v_dups      bigint;
    v_status    text := 'ok';
    v_msg       text;
BEGIN
    IF p_target_schema NOT IN ('operational', 'archive') THEN
        RAISE EXCEPTION 'target schema must be operational or archive, got %', p_target_schema;
    END IF;
    IF p_geom_type NOT IN ('MultiPolygon', 'MultiLineString', 'MultiPoint', 'Point') THEN
        RAISE EXCEPTION 'unsupported geometry type %', p_geom_type;
    END IF;

    v_src := to_regclass(format('staging.%I', p_staging_table));
    IF v_src IS NULL THEN
        RAISE EXCEPTION 'staging.% does not exist (was it loaded?)', p_staging_table;
    END IF;

    SELECT Find_SRID('staging', p_staging_table, 'geom') INTO v_srid;
    IF v_srid IS DISTINCT FROM 6576 THEN
        RAISE EXCEPTION 'staging.% has SRID %, expected 6576; reload it', p_staging_table, v_srid;
    END IF;

    -- ---- safety checks before replacing an existing table
    IF to_regclass(v_tgt) IS NOT NULL AND NOT p_force THEN
        IF p_target_schema = 'archive' THEN
            v_msg := 'archive snapshot already exists; snapshots are write-once';
        ELSIF EXISTS (SELECT 1 FROM archive.edit_history WHERE table_name = p_target_table) THEN
            v_msg := 'table has recorded edits in archive.edit_history';
        ELSIF to_regclass(format('archive.%I', p_target_table || '_history')) IS NOT NULL THEN
            v_msg := format('an older history table archive.%s_history exists', p_target_table);
        END IF;
        IF v_msg IS NOT NULL THEN
            INSERT INTO ref.etl_run_log (run_id, manifest_id, step, source, target, status, message)
            VALUES (p_run_id, p_manifest_id, 'promote', 'staging.' || p_staging_table, v_tgt,
                    'refused', v_msg || '; rerun with force after review');
            RETURN 'refused: ' || v_msg;
        END IF;
    END IF;

    -- ---- rename map 'old:new;old2:new2'
    FOREACH v_pair IN ARRAY string_to_array(coalesce(p_rename, ''), ';') LOOP
        IF position(':' IN v_pair) > 0 THEN
            v_map := v_map || jsonb_build_object(lower(btrim(split_part(v_pair, ':', 1))),
                                                 lower(btrim(split_part(v_pair, ':', 2))));
        END IF;
    END LOOP;

    -- ---- column list from the staging table
    FOR a IN
        SELECT att.attname::text AS col, format_type(att.atttypid, att.atttypmod) AS typ,
               t.typcategory AS cat
        FROM pg_attribute att
        JOIN pg_type t ON t.oid = att.atttypid
        WHERE att.attrelid = v_src AND att.attnum > 0 AND NOT att.attisdropped
          AND att.attname NOT IN ('gid', 'geom')
        ORDER BY att.attnum
    LOOP
        CONTINUE WHEN a.col = ANY (v_drop);
        v_new := coalesce(v_map ->> a.col, a.col);
        IF v_new = ANY (v_reserved) THEN
            v_new := 'src_' || v_new;
        END IF;
        v_is_date := false;
        IF a.cat = 'S' THEN
            EXECUTE format('SELECT count(*) FILTER (WHERE btrim(%1$I) <> %2$L) > 0
                              AND count(*) FILTER (WHERE btrim(%1$I) <> %2$L)
                                = count(*) FILTER (WHERE %1$I ~ %3$L)
                            FROM staging.%4$I', a.col, '', '^\d{4}/\d{2}/\d{2}$', p_staging_table)
               INTO v_is_date;
        END IF;
        IF v_is_date THEN
            v_defs := v_defs || format(', %I date', v_new);
            v_sel  := v_sel  || format(', ref.safe_date(w.%I)', a.col);
        ELSE
            v_defs := v_defs || format(', %I %s', v_new, a.typ);
            v_sel  := v_sel  || CASE WHEN a.cat = 'S'
                                     THEN format(', NULLIF(btrim(w.%I), %L)', a.col, '')
                                     ELSE format(', w.%I', a.col) END;
        END IF;
        v_ins  := v_ins  || format(', %I', v_new);
    END LOOP;

    -- ---- layers changed by legal action get the standard ordinance columns
    IF p_track_history THEN
        IF position(', ord_no ' IN v_defs) = 0 THEN
            v_defs := v_defs || ', ord_no text';
        END IF;
        IF position(', effective_date ' IN v_defs) = 0 THEN
            v_defs := v_defs || ', effective_date date';
        END IF;
        IF position(', status ' IN v_defs) = 0 THEN
            v_defs := v_defs || ', status text NOT NULL DEFAULT ''adopted''';
        END IF;
        IF position(', notes ' IN v_defs) = 0 THEN
            v_defs := v_defs || ', notes text';
        END IF;
    END IF;

    -- ---- cleanse into a work table
    DROP TABLE IF EXISTS pg_temp._promote_work;
    EXECUTE format(
        'CREATE TEMP TABLE _promote_work AS
           SELECT s.gid AS _fid,
                  (s.geom IS NULL OR ST_IsEmpty(s.geom)) AS _null_geom,
                  (s.geom IS NOT NULL AND NOT ST_IsEmpty(s.geom) AND NOT ST_IsValid(ST_Force2D(s.geom))) AS _was_invalid,
                  ref.cleanse_geom(s.geom, %L) AS _g,
                  s.*
           FROM staging.%I s', p_geom_type, p_staging_table);

    SELECT count(*),
           count(*) FILTER (WHERE _null_geom),
           count(*) FILTER (WHERE _was_invalid AND _g IS NOT NULL),
           count(*) FILTER (WHERE _g IS NULL)
      INTO v_in, v_nullg, v_invalid, v_rejected
      FROM _promote_work;

    -- ---- rejected rows go to staging for review (never silently dropped)
    EXECUTE format('DROP TABLE IF EXISTS %s', v_rej);
    IF v_rejected > 0 THEN
        EXECUTE format(
            'CREATE TABLE %s AS
               SELECT CASE WHEN _null_geom THEN ''no geometry''
                           ELSE ''no usable %s after repair'' END AS reject_reason, *
               FROM _promote_work WHERE _g IS NULL', v_rej, p_geom_type);
        v_status := 'warn';
    END IF;

    -- ---- build the target table
    EXECUTE format('DROP TABLE IF EXISTS %s', v_tgt);
    EXECUTE format(
        'CREATE TABLE %s (
            gid         integer GENERATED BY DEFAULT AS IDENTITY PRIMARY KEY,
            geom        geometry(%s, 6576) NOT NULL
            %s,
            source      text,
            source_file text,
            source_fid  integer,
            loaded_at   timestamptz NOT NULL DEFAULT now(),
            created_at  timestamptz NOT NULL DEFAULT now(),
            updated_at  timestamptz NOT NULL DEFAULT now()
        )', v_tgt, p_geom_type, v_defs);

    EXECUTE format(
        'INSERT INTO %s (geom %s, source, source_file, source_fid)
         SELECT w._g %s, %L, %L, w._fid
         FROM _promote_work w
         WHERE w._g IS NOT NULL
         ORDER BY w._fid', v_tgt, v_ins, v_sel, p_source_authority, p_source_file);
    GET DIAGNOSTICS v_out = ROW_COUNT;

    EXECUTE format('SELECT count(*) - count(DISTINCT md5(ST_AsBinary(geom))) FROM %s', v_tgt)
       INTO v_dups;
    IF v_dups > 0 THEN
        v_status := 'warn';
    END IF;

    -- ---- index, triggers, comment, statistics
    EXECUTE format('CREATE INDEX %I ON %s USING gist (geom)',
                   left('idx_' || p_target_table, 55) || '_geom', v_tgt);
    IF p_target_schema = 'operational' THEN
        EXECUTE format('CREATE TRIGGER %I BEFORE UPDATE ON %s
                          FOR EACH ROW EXECUTE FUNCTION ref.set_updated_at()',
                       left('trg_' || p_target_table, 52) || '_updated', v_tgt);
        IF p_track_history THEN
            EXECUTE format('CREATE TRIGGER %I AFTER INSERT OR UPDATE OR DELETE ON %s
                              FOR EACH ROW EXECUTE FUNCTION archive.log_edit()',
                           left('trg_' || p_target_table, 52) || '_history', v_tgt);
        END IF;
    END IF;
    EXECUTE format('COMMENT ON TABLE %s IS %L', v_tgt,
                   format('Promoted %s from %s (%s, %s). Manifest %s.',
                          current_date, p_source_file, p_original_crs, p_crs_action, p_manifest_id));
    EXECUTE format('ANALYZE %s', v_tgt);

    -- ---- catalog: refresh technical fields, never overwrite fields you authored
    INSERT INTO ref.layer_catalog AS c
        (table_name, schema_name, domain, source_authority, source_file, original_crs,
         crs_action, geometry_type, feature_count, last_refreshed, metadata_quality,
         known_issues, manifest_id, updated_at)
    VALUES (p_target_table, p_target_schema, p_domain, p_source_authority, p_source_file,
            p_original_crs, p_crs_action, p_geom_type, v_out, current_date, 'partial',
            NULLIF(p_notes, ''), p_manifest_id, now())
    ON CONFLICT (table_name) DO UPDATE SET
        schema_name      = EXCLUDED.schema_name,
        domain           = coalesce(c.domain, EXCLUDED.domain),
        source_authority = EXCLUDED.source_authority,
        source_file      = EXCLUDED.source_file,
        original_crs     = EXCLUDED.original_crs,
        crs_action       = EXCLUDED.crs_action,
        geometry_type    = EXCLUDED.geometry_type,
        feature_count    = EXCLUDED.feature_count,
        last_refreshed   = EXCLUDED.last_refreshed,
        known_issues     = coalesce(c.known_issues, EXCLUDED.known_issues),
        manifest_id      = EXCLUDED.manifest_id,
        updated_at       = now();

    v_msg := format('%s in, %s out, %s rejected (%s with no geometry), %s repaired, %s duplicate geometries',
                    v_in, v_out, v_rejected, v_nullg, v_invalid, v_dups);
    INSERT INTO ref.etl_run_log (run_id, manifest_id, step, source, target, status, rows_in,
                                 rows_out, rows_rejected, invalid_fixed, duplicate_geoms, message)
    VALUES (p_run_id, p_manifest_id, 'promote', 'staging.' || p_staging_table, v_tgt, v_status,
            v_in, v_out, v_rejected, v_invalid, v_dups, v_msg);

    DROP TABLE IF EXISTS pg_temp._promote_work;
    RETURN v_status || ': ' || v_msg;
END $$;

-- ---------------------------------------------------------------------------
-- Same as promote_layer, but an error in one layer is logged to
-- ref.etl_run_log as status 'error' instead of stopping the run.
-- ---------------------------------------------------------------------------
CREATE OR REPLACE FUNCTION ref.try_promote_layer(
    p_run_id text, p_manifest_id text, p_staging_table text, p_target_schema text,
    p_target_table text, p_geom_type text, p_source_authority text, p_source_file text,
    p_original_crs text, p_crs_action text, p_domain text, p_rename text DEFAULT '',
    p_track_history boolean DEFAULT false, p_force boolean DEFAULT false, p_notes text DEFAULT ''
) RETURNS text
LANGUAGE plpgsql AS $$
DECLARE
    v_err text;
BEGIN
    RETURN ref.promote_layer(p_run_id, p_manifest_id, p_staging_table, p_target_schema,
                             p_target_table, p_geom_type, p_source_authority, p_source_file,
                             p_original_crs, p_crs_action, p_domain, p_rename,
                             p_track_history, p_force, p_notes);
EXCEPTION WHEN OTHERS THEN
    GET STACKED DIAGNOSTICS v_err = MESSAGE_TEXT;
    INSERT INTO ref.etl_run_log (run_id, manifest_id, step, source, target, status, message)
    VALUES (p_run_id, p_manifest_id, 'promote', 'staging.' || p_staging_table,
            p_target_schema || '.' || p_target_table, 'error', v_err);
    RETURN 'error: ' || v_err;
END $$;

COMMIT;
