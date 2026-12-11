# tog_gis cleanup report

Database `tog_gis` on GISSRV (`10.1.1.64:5432`). Run id `cleanup_20261211`. Migrations 001–004 were not edited. `qfieldcloud_db` was not opened.

## Safety dump

`C:\pgbackup_post_postgis\tog_gis_pre-cleanup.dump`

- Size: 1,309,555,680 bytes
- `pg_restore --list` succeeded: custom format, 1,392 TOC entries, dumped from PostgreSQL 17.2 by pg_dump 17.11
- Not copied to OneDrive. Ready for you to copy to the NAS.

`postgis_full_version()` returned `POSTGIS="3.7.0 3.7.0" [EXTENSION] PGSQL="170" GEOS="3.15.1" SFCGAL="2.3.0" PROJ="9.8.1" GDAL="3.13.1"`. The text does not contain "needs upgrade".

Before any change, `tog_gis` had 78 operational tables and 87 staging tables (165 tables). The full census is `C:\pgbackup_post_postgis\counts_before.txt`. Snapshots after each migration are `counts_after_005.txt` through `counts_after_008.txt` in that same folder.

County boundary used by 006 and 008: `operational.bound_county` (the one polygon county layer in `ref.layer_catalog`; 1 MultiPolygon). One mile is 5,280 feet in EPSG:6576.

## 005 exact duplicates

Comparison is geometry plus attributes. `gid`, `source_fid`, `loaded_at`, `created_at`, and `updated_at` are not attributes, so they are not compared. One survivor (lowest `gid`) stays. Exact extra copies went to `staging.<table>__duplicates`. Rows that share a geometry but differ in attributes stayed in place.

The first attempt stopped on `parcel_boundary` because `json_build_array` cannot take more than 100 arguments. That transaction rolled back. A precheck then confirmed `address_point` was still 10,052 and no quarantine tables existed. The hash was rewritten and 005 completed.

Operational rows moved:

| Table | Before | After | Moved |
|---|---:|---:|---:|
| flood_hazard_line | 1,218 | 609 | 609 |
| flood_hazard_area | 424 | 212 | 212 |
| flood_base_flood_elevation | 158 | 79 | 79 |
| flood_firm_panel | 88 | 44 | 44 |
| storm_outfall | 172 | 128 | 44 |
| flood_lomr | 2 | 1 | 1 |

Every other operational table kept its count. The other 72 `staging.*__duplicates` tables were created empty so the migration can be run again. Existing staging source tables were unchanged.

## 006 points outside the county plus 1 mile

County polygon buffered by 5,280 feet. Point layers, plus `bldg_footprint` because it was a named case (it is MultiPolygon, not Point).

| Table | Before | After | Moved | Expected |
|---|---:|---:|---:|---:|
| water_valve | 2,216 | 2,192 | 24 | 24 |
| bldg_footprint | 21,163 | 21,115 | 48 | 11 |
| sewer_manhole | 3,462 | 3,459 | 3 | 3 |
| fire_hydrant_flow_test | 1,085 | 1,081 | 4 | 3 |
| water_hydrant | 1,166 | 1,165 | 1 | 1 |

No other point layer lost rows. Nineteen other `staging.*__outside` tables from this step are empty. 007 did not change any table count.

## 007 web schema

`web` already existed. Role `web_reader` is NOLOGIN and has USAGE on schema `web` only. No grants were added on any other schema.

## 008 regional clip

Rows completely outside the county envelope buffered by 5,280 feet were copied to `staging.<table>__outside`, then deleted. Only these four layers were touched.

| Table | Before | After | Removed |
|---|---:|---:|---:|
| hydro_nhd_flowline | 715,646 | 26,257 | 689,389 |
| hydro_nhd_waterbody | 204,200 | 2,085 | 202,115 |
| hydro_nhd_area | 2,228 | 15 | 2,213 |
| road_airport_runway | 233 | 10 | 223 |

## ref.dup_geometry_review

`row_count` is the number of operational rows that still shared an identical geometry with another remaining row whose attributes differ. Those rows were not deleted.

| table_name | row_count |
|---|---:|
| address_point | 836 |
| water_valve | 38 |
| water_hydrant | 18 |
| water_main | 6 |
| hydro_nhd_area | 6 |
| water_lateral | 4 |
| sewer_manhole | 3 |
| fire_hydrant_flow_test | 2 |

`hydro_nhd_area` was counted before 008. That clip removed 2,213 of its 2,228 rows, so some or all of those 6 review rows may now be in `staging.hydro_nhd_area__outside` rather than in `operational`. The other seven tables were not clipped.

FEMA layers and `storm_outfall` were exact copies, so they are not in this review table.

## QA

Saved to `C:\Town GIS\terraciv-migration\etl\logs\qa_cleanup_20261211.txt`.

- Run summary: quarantine_duplicates ok 70 / warn 8, quarantine_outside ok 24, web_schema ok 1, clip_regional ok 4. The 8 warnings are the review tables above.
- No errors or refusals.
- No operational or archive geometry outside EPSG:6576.
- No invalid or empty operational or archive geometries.
- No operational or archive feature outside the county envelope plus 1 mile.
- Staging `*__rejected` tables are unchanged from the December 8 load: fire hydrants 1, water mains 9, ditches 28, sidewalks 44, storm drains 117.
- Section 8: every operational and archive table has a catalog row.
- Section 7 still shows the old `feature_count` values. This cleanup did not update `ref.layer_catalog`.

## Surprises

- `bldg_footprint` moved 48 polygons, not the expected 11. They are in `staging.bldg_footprint__outside`.
- `fire_hydrant_flow_test` moved 4 points, not 3. They are in `staging.fire_hydrant_flow_test__outside`.
- `water_valve` (24), `sewer_manhole` (3), and `water_hydrant` (1) matched the expected outside counts.
- Address points, valves, hydrants, mains, laterals, manholes, flow tests, and NHD area share geometries whose attributes differ. Those operational rows were left for review.
- 005 and 006 created an empty quarantine table for every scanned layer that had nothing to move (72 empty `__duplicates` tables and 19 empty `__outside` tables).
- For exact FEMA moves, the log message says shared geometries with different attributes were left in place. The `duplicate_geoms` value for those layers is 0. Nothing from those layers was left in the review table.
