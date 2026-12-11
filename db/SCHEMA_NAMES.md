# TerraCiv — schema names

**Status: current.** Storage CRS is EPSG:6576. Database: `tog_gis`. PostgreSQL 17 and PostGIS 3.7.

Five lifecycle schemas replace the archived 23-schema design in `docs/archive/23-schema/`.

| Schema | What it holds |
| --- | --- |
| `staging` | Raw loads, as they arrived from the source files. |
| `operational` | Cleaned, named production layers. |
| `ref` | Layer catalog, ordinances, ETL run log, and shared functions. |
| `archive` | Edit history and dated snapshots. |
| `web` | Published views only. Empty until those views are written. |

`web` has no tables yet. Do not put source tables there.

## Migration order

The runner applies `NNN_name.sql` in name order. Files `005`–`008` are not in this repo.

| File | Creates |
| --- | --- |
| `001_foundation.sql` | Extensions `postgis`. Schemas `staging`, `operational`, `ref`, `archive`, `web`. Function `ref.set_updated_at()`. |
| `002_edit_history.sql` | `archive.edit_history` and `archive.log_edit()`. |
| `003_ref_tables.sql` | `ref.layer_catalog`, `ref.ordinance`, `ref.etl_run_log`. |
| `004_promote_functions.sql` | `ref.cleanse_geom()`, `ref.safe_date()`, `ref.promote_layer()`, `ref.try_promote_layer()`. |

Lookup rows from the archived `002_ref_lookups.sql` are not loaded by these files. Port them in a later migration. Do not run the archived file against `tog_gis`.
