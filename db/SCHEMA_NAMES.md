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

The runner applies `NNN_name.sql` in name order. Files `001` through `011` are in this repo. `005` through `011` are post-load steps.

| File | Creates |
| --- | --- |
| `001_foundation.sql` | Extensions `postgis`. Schemas `staging`, `operational`, `ref`, `archive`, `web`. Function `ref.set_updated_at()`. |
| `002_edit_history.sql` | `archive.edit_history` and `archive.log_edit()`. |
| `003_ref_tables.sql` | `ref.layer_catalog`, `ref.ordinance`, `ref.etl_run_log`. |
| `004_promote_functions.sql` | `ref.cleanse_geom()`, `ref.safe_date()`, `ref.promote_layer()`, `ref.try_promote_layer()`. |
| `005_quarantine_duplicates.sql` | Moves exact operational copies to `staging.<table>__duplicates`. Shared geometries with different attributes stay, and are counted in `ref.dup_geometry_review`. |
| `006_quarantine_outside_points.sql` | Moves point features, and `bldg_footprint`, outside the county plus 1 mile to `staging.<table>__outside`. |
| `007_web_schema.sql` | Schema `web` and NOLOGIN role `web_reader` with USAGE on `web` only. |
| `008_clip_regional_layers.sql` | Removes rows outside the county envelope plus 1 mile from the four regional layers, after copying them to `staging.<table>__outside`. |
| `009_roles_catalog_lookups.sql` | NOLOGIN groups `gis_read`, `gis_editor`, `gis_etl`, `gis_admin`; LOGIN `qgis_read`; catalog publish columns; lookup port; `feature_count` refresh. |
| `010_editor_admin_privileges.sql` | Role chain `gis_admin` → `gis_editor` → `gis_read`. Editor DML on operational plus `ref.ordinance` and INSERT on `archive.edit_history`. Admin ALL (including CREATE) on the five schemas. No logins or passwords. |
| `011_ordinance_tracking.sql` | Nullable `ordinance_id` FK on the four tracked layers; `log_edit` stores it; archive views for edits with and without an ordinance. |

`009` ports the archived lookup file: 26 code lists plus `coordinate_systems`, `organizations`, and `municipalities`. Do not run `docs/archive/23-schema/002_ref_lookups.sql` against `tog_gis`. The `qgis_read` password is set at apply time and is not stored in the migration.
