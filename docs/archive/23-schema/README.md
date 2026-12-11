# Archived 23-schema design

These files are the May 2026 design: 23 domain schemas (`cadastral`, `administrative`, `planning`, and the rest listed in `SCHEMA_NAMES.md`). They were removed from `db/migrations/` so they are not applied to `tog_gis`.

The live database uses five lifecycle schemas instead: `staging`, `operational`, `ref`, `archive`, and `web`. Those migrations are `db/migrations/001_foundation.sql` through `004_promote_functions.sql`. The current name registry is `db/SCHEMA_NAMES.md`.

`SCHEMA_NAMES.md` here is the old registry that used to live in `db/`. `SCHEMA_NAMES.architecture.md` is the docs copy that used to live in `docs/architecture/`. The `db/` copy was authoritative when both were current.

`002_ref_lookups.sql` is kept intact. Do not run it against `tog_gis`. Its tables and seed rows are ported by `db/migrations/009_roles_catalog_lookups.sql`.
