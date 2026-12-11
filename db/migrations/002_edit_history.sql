-- 002_edit_history.sql
-- One history table and one trigger function for every edited layer.
-- Each row keeps the whole feature before and after the edit (geometry included).

BEGIN;

CREATE TABLE IF NOT EXISTS archive.edit_history (
    hist_id     bigint GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    table_name  text        NOT NULL,
    row_gid     integer     NOT NULL,
    operation   text        NOT NULL,                 -- INSERT | UPDATE | DELETE
    changed_at  timestamptz NOT NULL DEFAULT now(),
    changed_by  text        NOT NULL DEFAULT current_user,
    ord_no      text,
    change_note text,
    old_row     jsonb,                                -- empty for INSERT
    new_row     jsonb                                 -- empty for DELETE
);
CREATE INDEX IF NOT EXISTS idx_edit_history_row ON archive.edit_history (table_name, row_gid);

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
    VALUES (TG_TABLE_NAME,
            (COALESCE(v_new, v_old)->>'gid')::integer,
            TG_OP,
            COALESCE(NULLIF(current_setting('terraciv.ord_no', true), ''),
                     COALESCE(v_new, v_old)->>'ord_no'),
            NULLIF(current_setting('terraciv.change_note', true), ''),
            v_old, v_new);
    RETURN NULL;
END $$;

COMMIT;
