# TerraCiv Project Status and Handoff, 2026-12-08

Town of Greeneville, TN. Production database `tog_gis` on server GISSRV. Written so a new chat or another AI can pick up exactly where this one stopped.

## 1. Where things stand

| Item | Status |
| --- | --- |
| Migration package (4 migrations, 785-row manifest, 3 scripts, QA report) | Built and tested. Lives in `C:\Town GIS\terraciv-migration\`. |
| Production `tog_gis` on GISSRV | **Loaded.** Run 20261208\_141422: 82 of 82 datasets loaded to staging, 82 layers promoted (65 clean, 17 with warnings, 0 errors). Result is 78 operational tables and 4 zoning archive snapshots. |
| Projection check | Passed. No table outside EPSG:6576, no invalid geometry, every table has a catalog row. Reprojected layers (FEMA, NWI wetlands, polling places) landed inside the county. |
| Earlier failed run (20261208\_135933) | Cause was a PROJ library mismatch. Fixed in `load_staging.ps1`. Its 82 error rows stay in `ref.etl_run_log` and are harmless. |
| Backups | Pre-migration dump (empty database) is in `C:\Town GIS\terraciv-migration\backups\`. **No backup of the loaded database yet.** |
| Repo (GitHub `JustinSchooley/terraciv`, main) | Not updated. Still the old 23-schema design. |
| Homelab database | Not built yet. |

## QA review of the first production load

The load worked and the projection handling holds. Four items need a decision before the data is trusted, none of them a projection error.

| Finding | Layers | Likely cause | Action |
| --- | --- | --- | --- |
| Regional USGS data loaded unclipped | `hydro_nhd_flowline` 689,389 of 715,646 outside the county; `hydro_nhd_waterbody` 202,115 of 204,200; `hydro_nhd_area` 2,213 of 2,228 | The source files cover more than Greene County. About 890,000 unneeded rows. | Set `clip=county` for these three in `manifest.csv` and reload them. |
| Runway file outside the county | `road_airport_runway` 223 of 233 | Multi-airport file, about 10 features near Greeneville. | Clip to county; confirm the Greeneville runway in QGIS. |
| Stray points in town data | `water_valve` 24, `bldg_footprint` 11, `sewer_manhole` 3, `fire_hydrant_flow_test` 3, `water_hydrant` 1 | Likely bad coordinates (for example near 0,0) in the source. | List them with coordinates; fix in the source or remove. |
| Features duplicated | FEMA: `flood_hazard_area` 212 of 424, `flood_hazard_line` 609 of 1,218, `flood_base_flood_elevation` 79 of 158, `flood_firm_panel` 44 of 88, `flood_lomr` 1 of 2. Others: `address_point` 534, `storm_outfall` 44, `water_valve` 32, `water_hydrant` 9 | Exactly half of each FEMA layer is duplicated, consistent with every feature appearing twice in the source. | Confirm in the source files, then remove duplicates in a reviewed step. |

Rows with no geometry were set aside, not loaded: storm drain lines 117, sidewalks 44, ditches 28, water mains 9, hydrant flow test 1. They wait in `staging.*__rejected` for Public Works and the Water Commission to fix at the source. All 82 catalog rows, the four archive snapshots (127, 124, 124 and 125 zones) and the parcel count (43,427) match the test run.

## 2. Things to change (corrections to earlier work)

1. **Database name is `tog_gis`**, not `terraciv_tog` (my earlier name) or `terraciv_greeneville` (repo config). The package scripts already use `tog_gis`. Still to fix: the earlier work report and manual, the repo's `deployments/greeneville/config.yaml`, and the NAS folder name if you want them to match.
2. **Migration numbers are 001-004**, not 010-013. The earlier work report, README text in the repo and any notes that say 010-013 are out of date. Delete the old 010-013 files in `db\migrations` if Cursor has not already.
3. **PostGIS version:** the error path shows production runs PostGIS 3.6 on PostgreSQL 17, not 3.5 as the project notes say. Build the homelab to match 3.6 so dump files restore cleanly in both directions.
4. **Repo conflicts to resolve before committing the package:**
   - Old `001_create_schemas.sql` builds 23 schemas and `postgis_topology`; the new 001 builds 5. Move the old files to `docs/archive/23-schema/`.
   - Old `000_shared_functions.sql` needs a schema that `001` creates, so it fails on a fresh database. Moot once archived.
   - `db/SCHEMA_NAMES.md` and `docs/architecture/SCHEMA_NAMES.md` still list 23 schemas and a 003-026 migration plan. Rewrite for the 5-schema model, keeping the rule that the schema is `environment`.
   - Repo template audit columns (`source_agency`, `valid_from`, `valid_to`) differ from the package's `source`, `loaded_at`. Open decision, see section 4.
5. **Project docs to update:** `MUNICIPAL_GIS_DATABASE_MANUAL.md`, the full project report, and the work report (database name, migration numbers, PostGIS version, run history).
6. **Execution note:** run the migration from a Windows shell, not WSL. The scripts call the Windows GDAL and PostgreSQL tools.

## 3. Decisions made

- Production database is `tog_gis`; `qfieldcloud_db` on the same server is not touched.
- Storage projection EPSG:6576 (NAD83(2011) Tennessee State Plane, US feet). Sources already in Tennessee State Plane (2274) are relabeled, not moved, so layers keep lining up with the county's data. The relabel difference is a few feet at most and is smaller than parcel-line accuracy. Original CRS and action are stored per layer in `ref.layer_catalog` and `ref.etl_run_log`, so a true datum transformation, or a future move to NOAA's SPCS2022, can be done later. SPCS2022 is still in beta with no release date.
- Password is typed into a Cursor launcher window or read from `pgpass.conf`. It is never stored in scripts, logs or chat.
- Student data and licensed SafeGraph data are excluded.
- Backups go to `C:\Town GIS\terraciv-migration\backups` for now; copy the newest `.dump` to the NAS by hand.

## 4. Open decisions

- Repo audit columns: keep the package's simple `source` / `loaded_at`, or adopt the template's `source_agency` (tied to `ref.organizations`) plus `valid_from` / `valid_to`. The second needs new organization codes for both school systems, 911, the election commission and the assessor. `ref` content is yours to write.
- Have repo migrations 000-002 ever been run on GISSRV? The screenshot suggests no.
- Confirm what the other three schemas in `tog_gis` are (likely PostGIS add-ons).
- The eight items in the work report's Decisions to confirm section (for example B4 zoning with no classification, the truncated address file, which layers become archive snapshots).
- Check town IT policy before copying town data to the homelab.

## 5. Next steps in order

1. Back up the loaded `tog_gis` now with `pg_dump -Fc` and copy the file to the NAS. This is the first known-good state.
2. Edit `manifest.csv`: `clip=county` for the three NHD layers and the runway layer. Re-run only those rows with `-Only` and `-Force`, then drop their old staging tables to save space.
3. Have Cursor list the stray points (valves, building footprints, manholes, hydrants) with their coordinates. Fix in the source or remove.
4. Check the FEMA source files for doubled features. Decide how to remove duplicates in `address_point`, `storm_outfall` and the water layers.
5. Open parcels, zoning, town limits, water and sewer in QGIS over a basemap and compare against what you know on the ground.
6. Send the rejected rows (storm drains, sidewalks, ditches, water mains) to Public Works and the Water Commission for repair.
7. Clean up the repo in one Cursor commit (section 2, item 4).
8. Build the homelab at PostgreSQL 17 and PostGIS 3.6 and restore the production dump there.
9. Later, load the other 164 datasets with `-Dispositions stage`.
10. From then on every change is a numbered migration, tested on the homelab first, then applied to production. No direct edits in pgAdmin.

## 6. Known data issues carried forward

- Zoning B4 (rezoned 2025-03-25) has no classification and a label point at 0; classification typo "Neihborhood Bus."; fields named Longitude/Latitude actually hold State Plane X/Y.
- `address_tn_7_24.dbf` is at the 2 GB dBase limit and is probably truncated.
- Test run findings to expect again: parcels 43,427 rows with 6 repaired; address points have 534 duplicate geometries; storm drain lines 117 rejected (no geometry); sidewalks 44 rejected; ditches 28 rejected.
- Newest GWC.gdb (Dec 2025) has almost no attributes, so the GWC 3-25-25 shapefiles are used.

## 7. Where everything is

- Package: `C:\Town GIS\terraciv-migration\` (db\\migrations, etl, README.md, repo-snapshot.md, backups, etl\\logs).
- Work report doc (needs the updates in section 2): https://claude.ai/artifact/5QHaMAt2ytURZwUV2YuZPX
- Project report and build guide: https://claude.ai/artifact/PJWE8FBMK2PSyQpgmQTAME
- Repo: https://github.com/JustinSchooley/terraciv (HEAD c289c6c at snapshot time)
