-- 011_ordinance_tracking.sql
-- Nullable ordinance_id on the four tracked layers, log_edit records it,
-- and two read-only archive views. Safe to re-run.
-- Does not edit migrations 001-010. Does not invent ordinance rows.
-- Does not add any trigger that blocks INSERT or UPDATE.

BEGIN;

SET LOCAL lock_timeout = '120s';

DO $cols$
DECLARE
    t text;
    fk text;
    idx text;
BEGIN
    FOREACH t IN ARRAY ARRAY[
        'zoning_district',
        'zoning_airport_overlay',
        'zoning_historic_district',
        'bound_town_limits'
    ]
    LOOP
        EXECUTE format(
            'ALTER TABLE operational.%I ADD COLUMN IF NOT EXISTS ordinance_id text',
            t
        );

        fk := t || '_ordinance_id_fkey';
        IF NOT EXISTS (
            SELECT 1
            FROM pg_constraint c
            JOIN pg_class rel ON rel.oid = c.conrelid
            JOIN pg_namespace n ON n.oid = rel.relnamespace
            WHERE n.nspname = 'operational'
              AND rel.relname = t
              AND c.conname = fk
        ) THEN
            EXECUTE format(
                'ALTER TABLE operational.%I
                    ADD CONSTRAINT %I
                    FOREIGN KEY (ordinance_id)
                    REFERENCES ref.ordinance (ord_no)
                    ON UPDATE CASCADE
                    ON DELETE SET NULL',
                t, fk
            );
        END IF;

        idx := 'idx_' || t || '_ordinance_id';
        EXECUTE format(
            'CREATE INDEX IF NOT EXISTS %I ON operational.%I (ordinance_id)',
            idx, t
        );
    END LOOP;
END
$cols$;

-- Whole-row jsonb already stores new columns. Also copy ordinance_id into
-- edit_history.ord_no when the session setting is empty, so the views can join.
CREATE OR REPLACE FUNCTION archive.log_edit() RETURNS trigger
LANGUAGE plpgsql AS $$
DECLARE
    v_old jsonb;
    v_new jsonb;
BEGIN
    IF TG_OP <> 'INSERT' THEN v_old := to_jsonb(OLD); END IF;
    IF TG_OP <> 'DELETE' THEN v_new := to_jsonb(NEW); END IF;

    INSERT INTO archive.edit_history
        (table_name, row_gid, operation, ord_no, change_note, old_row, new_row)
    VALUES (
        TG_TABLE_NAME,
        (COALESCE(v_new, v_old)->>'gid')::integer,
        TG_OP,
        COALESCE(
            NULLIF(current_setting('terraciv.ord_no', true), ''),
            NULLIF(COALESCE(v_new, v_old)->>'ordinance_id', ''),
            NULLIF(COALESCE(v_new, v_old)->>'ord_no', '')
        ),
        NULLIF(current_setting('terraciv.change_note', true), ''),
        v_old,
        v_new
    );
    RETURN NULL;
END $$;

CREATE OR REPLACE VIEW archive.edit_history_with_ordinance AS
SELECT
    h.hist_id,
    h.changed_at,
    h.changed_by,
    h.table_name,
    h.row_gid,
    h.operation,
    h.change_note,
    COALESCE(
        NULLIF(h.ord_no, ''),
        NULLIF(h.new_row->>'ordinance_id', ''),
        NULLIF(h.old_row->>'ordinance_id', '')
    ) AS cited_ordinance_id,
    o.ord_no,
    o.instrument,
    o.ord_type,
    o.title,
    o.adopted_date,
    o.effective_date,
    o.doc_link,
    h.old_row,
    h.new_row
FROM archive.edit_history h
LEFT JOIN ref.ordinance o
    ON o.ord_no = COALESCE(
        NULLIF(h.ord_no, ''),
        NULLIF(h.new_row->>'ordinance_id', ''),
        NULLIF(h.old_row->>'ordinance_id', '')
    );

COMMENT ON VIEW archive.edit_history_with_ordinance IS
    'Tracked edits joined to ref.ordinance: who, when, table, feature, change, ordinance.';

CREATE OR REPLACE VIEW archive.edit_history_no_ordinance AS
SELECT
    h.hist_id,
    h.changed_at,
    h.changed_by,
    h.table_name,
    h.row_gid,
    h.operation,
    h.change_note,
    h.ord_no,
    h.old_row,
    h.new_row
FROM archive.edit_history h
WHERE COALESCE(
        NULLIF(h.ord_no, ''),
        NULLIF(h.new_row->>'ordinance_id', ''),
        NULLIF(h.old_row->>'ordinance_id', '')
    ) IS NULL;

COMMENT ON VIEW archive.edit_history_no_ordinance IS
    'Tracked edits that cite no ordinance_id and no ord_no.';

GRANT SELECT ON archive.edit_history_with_ordinance TO gis_read;
GRANT SELECT ON archive.edit_history_no_ordinance TO gis_read;

INSERT INTO ref.etl_run_log (
    run_id, manifest_id, step, source, target, status, message
)
SELECT
    'ordinance_tracking_20261218',
    '011',
    'ordinance_tracking',
    'db/migrations/011_ordinance_tracking.sql',
    'operational,archive',
    'ok',
    'Nullable ordinance_id FK on the four tracked layers; log_edit stores ordinance_id in edit_history; views archive.edit_history_with_ordinance and archive.edit_history_no_ordinance granted to gis_read. No blocking triggers. No ordinance rows invented.'
WHERE NOT EXISTS (
    SELECT 1
    FROM ref.etl_run_log
    WHERE manifest_id = '011'
      AND step = 'ordinance_tracking'
      AND status = 'ok'
);

COMMIT;
