-- 010_editor_admin_privileges.sql
-- Group role chain and privileges for editors and admins.
-- One transaction. Safe to re-run. Groups only: no LOGIN roles and no passwords.
-- Does not edit migrations 001-009. Does not touch qfieldcloud_db.

BEGIN;

SET LOCAL lock_timeout = '120s';

DO $roles$
BEGIN
    IF NOT EXISTS (SELECT 1 FROM pg_roles WHERE rolname = 'gis_read') THEN
        CREATE ROLE gis_read NOLOGIN NOSUPERUSER;
    ELSE
        ALTER ROLE gis_read NOLOGIN NOSUPERUSER;
    END IF;
    IF NOT EXISTS (SELECT 1 FROM pg_roles WHERE rolname = 'gis_editor') THEN
        CREATE ROLE gis_editor NOLOGIN NOSUPERUSER;
    ELSE
        ALTER ROLE gis_editor NOLOGIN NOSUPERUSER;
    END IF;
    IF NOT EXISTS (SELECT 1 FROM pg_roles WHERE rolname = 'gis_admin') THEN
        CREATE ROLE gis_admin NOLOGIN NOSUPERUSER;
    ELSE
        ALTER ROLE gis_admin NOLOGIN NOSUPERUSER;
    END IF;
END
$roles$;

-- gis_admin inherits gis_editor, which inherits gis_read.
GRANT gis_read TO gis_editor;
GRANT gis_editor TO gis_admin;

-- ---------------------------------------------------------------------------
-- gis_editor: DML on operational layers, ordinance, and edit-history inserts.
-- No CREATE on any schema.
-- ---------------------------------------------------------------------------

REVOKE CREATE ON SCHEMA operational, ref, archive, staging, web, public FROM gis_editor;

GRANT USAGE ON SCHEMA operational, ref, archive TO gis_editor;

GRANT SELECT, INSERT, UPDATE, DELETE ON ALL TABLES IN SCHEMA operational TO gis_editor;
GRANT USAGE, SELECT ON ALL SEQUENCES IN SCHEMA operational TO gis_editor;

GRANT SELECT, INSERT, UPDATE, DELETE ON TABLE ref.ordinance TO gis_editor;

GRANT INSERT ON TABLE archive.edit_history TO gis_editor;
GRANT USAGE, SELECT ON ALL SEQUENCES IN SCHEMA archive TO gis_editor;
GRANT EXECUTE ON FUNCTION archive.log_edit() TO gis_editor;

ALTER DEFAULT PRIVILEGES IN SCHEMA operational
    GRANT SELECT, INSERT, UPDATE, DELETE ON TABLES TO gis_editor;
ALTER DEFAULT PRIVILEGES IN SCHEMA operational
    GRANT USAGE, SELECT ON SEQUENCES TO gis_editor;

ALTER DEFAULT PRIVILEGES FOR ROLE gis_admin IN SCHEMA operational
    GRANT SELECT, INSERT, UPDATE, DELETE ON TABLES TO gis_editor;
ALTER DEFAULT PRIVILEGES FOR ROLE gis_admin IN SCHEMA operational
    GRANT USAGE, SELECT ON SEQUENCES TO gis_editor;
ALTER DEFAULT PRIVILEGES FOR ROLE gis_admin IN SCHEMA operational
    GRANT SELECT ON TABLES TO gis_read;
ALTER DEFAULT PRIVILEGES FOR ROLE gis_admin IN SCHEMA operational
    GRANT SELECT ON SEQUENCES TO gis_read;

ALTER DEFAULT PRIVILEGES FOR ROLE gis_admin IN SCHEMA ref
    GRANT SELECT ON TABLES TO gis_read;
ALTER DEFAULT PRIVILEGES FOR ROLE gis_admin IN SCHEMA archive
    GRANT SELECT ON TABLES TO gis_read;
ALTER DEFAULT PRIVILEGES FOR ROLE gis_admin IN SCHEMA web
    GRANT SELECT ON TABLES TO gis_read;

-- ---------------------------------------------------------------------------
-- gis_admin: ALL on the five lifecycle schemas, including CREATE.
-- Not superuser.
-- ---------------------------------------------------------------------------

GRANT USAGE, CREATE ON SCHEMA operational, ref, archive, staging, web TO gis_admin;

GRANT ALL PRIVILEGES ON ALL TABLES IN SCHEMA operational, ref, archive, staging, web TO gis_admin;
GRANT ALL PRIVILEGES ON ALL SEQUENCES IN SCHEMA operational, ref, archive, staging, web TO gis_admin;
GRANT ALL PRIVILEGES ON ALL FUNCTIONS IN SCHEMA operational, ref, archive, staging, web TO gis_admin;

ALTER DEFAULT PRIVILEGES IN SCHEMA operational, ref, archive, staging, web
    GRANT ALL PRIVILEGES ON TABLES TO gis_admin;
ALTER DEFAULT PRIVILEGES IN SCHEMA operational, ref, archive, staging, web
    GRANT ALL PRIVILEGES ON SEQUENCES TO gis_admin;
ALTER DEFAULT PRIVILEGES IN SCHEMA operational, ref, archive, staging, web
    GRANT ALL PRIVILEGES ON FUNCTIONS TO gis_admin;

ALTER DEFAULT PRIVILEGES FOR ROLE gis_admin IN SCHEMA operational, ref, archive, staging, web
    GRANT ALL PRIVILEGES ON TABLES TO gis_admin;
ALTER DEFAULT PRIVILEGES FOR ROLE gis_admin IN SCHEMA operational, ref, archive, staging, web
    GRANT ALL PRIVILEGES ON SEQUENCES TO gis_admin;
ALTER DEFAULT PRIVILEGES FOR ROLE gis_admin IN SCHEMA operational, ref, archive, staging, web
    GRANT ALL PRIVILEGES ON FUNCTIONS TO gis_admin;

INSERT INTO ref.etl_run_log (
    run_id, manifest_id, step, source, target, status, message
)
SELECT
    'admin_access_20261218',
    '010',
    'editor_admin_privileges',
    'db/migrations/010_editor_admin_privileges.sql',
    'roles',
    'ok',
    'NOLOGIN chain gis_admin -> gis_editor -> gis_read; editor DML on operational plus ref.ordinance and INSERT on archive.edit_history; admin ALL on operational, ref, archive, staging, web including CREATE. No logins or passwords in this file.'
WHERE NOT EXISTS (
    SELECT 1
    FROM ref.etl_run_log
    WHERE manifest_id = '010'
      AND step = 'editor_admin_privileges'
      AND status = 'ok'
);

COMMIT;
