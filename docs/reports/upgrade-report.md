# GISSRV PostGIS upgrade report

Stopped before any server change. Date: 2026-12-10. Host checked: GISSRV (10.1.1.64). Client tools: PostgreSQL 17.11 on this PC (`C:\Program Files\PostgreSQL\17\bin`).

No `DROP EXTENSION` was run. No database was dropped or renamed. `qfieldcloud_db` was not connected to for a query. Its name and size came from `pg_database` on the `postgres` database.

## Stop

The backup set is incomplete, so nothing was copied to the NAS or to OneDrive except this report.

`pg_restore --list` was invoked on `tog_gis.dump` with an unquoted path. `C:\Town GIS\...` was split on the space, and `pg_restore` exited with `too many command-line arguments`. The script then stopped. `qfieldcloud_db` and `postgres` were not dumped.

A second local `pg_restore --list`, with the path quoted, exited 0 (1,402 lines). The `tog_gis` file itself is readable. The other two database dumps still do not exist, so the set is not verified and was not copied.

## Versions

| Place | What | Version |
| --- | --- | --- |
| GISSRV `tog_gis` | `postgis_full_version()` | POSTGIS="3.5.0 3.5.0" [EXTENSION] PGSQL="170" GEOS="3.13.0-CAPI-1.19.0" SFCGAL="SFCGAL 1.5.2, CGAL 5.6.1, BOOST 1.84.0" PROJ="8.2.1 NETWORK_ENABLED=OFF" (compiled against PROJ 8.13.0) GDAL="GDAL 3.9.2, released 2024/08/13" LIBXML="2.12.5" LIBJSON="0.12" LIBPROTOBUF="1.2.1" WAGYU="0.5.0 (Internal)" TOPOLOGY RASTER |
| GISSRV | `SELECT version()` | PostgreSQL 17.2 on x86_64-windows, compiled by msvc-19.42.34433, 64-bit |
| This PC, PostgreSQL 17 files | `C:\Program Files\PostgreSQL\17\share\contrib\postgis-3.6` | PostGIS 3.6 package. No PostGIS 3.7 directory was found. |
| This PC, PostgreSQL 16 files | `C:\Program Files\PostgreSQL\16\share\contrib\postgis-3.4` | PostGIS 3.4 package |
| This PC | `psql --version` | psql (PostgreSQL) 17.11 |
| This PC, PostgreSQL bin | `C:\Program Files\PostgreSQL\17\bin\ogr2ogr.exe --version` | GDAL 3.9.2, released 2024/08/13 |
| This PC, OSGeo4W | `C:\OSGeo4W\bin\ogr2ogr.exe --version` | GDAL 3.10.3, released 2025/04/01 |

This does not match the plan "server 3.6 to 3.7 to match this PC". The server extension is 3.5.0. This PC's PostgreSQL 17 PostGIS files are 3.6, not 3.7.

## 1. Inventory

Databases on GISSRV:

| Database | Bytes | Pretty size |
| --- | --- | --- |
| postgres | 16706707 | 16 MB |
| qfieldcloud_db | 41946259 | 40 MB |
| template0 | 7840271 | 7657 kB |
| template1 | 7922191 | 7737 kB |
| tog_gis | 2333944979 | 2226 MB |

No unexpected database names. Templates were not dumped.

`tog_gis` extensions:

| Extension | Version |
| --- | --- |
| address_standardizer | 3.5.0 |
| fuzzystrmatch | 1.2 |
| plpgsql | 1.0 |
| postgis | 3.5.0 |
| postgis_raster | 3.5.0 |
| postgis_sfcgal | 3.5.0 |
| postgis_tiger_geocoder | 3.5.0 |
| postgis_topology | 3.5.0 |

Connections from `pg_stat_activity` at inventory time:

| Database | State | Connections |
| --- | --- | --- |
| (none) | (none) | 5 |
| postgres | active | 1 |
| postgres | idle | 2 |
| qfieldcloud_db | idle | 1 |
| tog_gis | idle | 1 |

## 2. Backups

Folder: `C:\Town GIS\terraciv-migration\backups\pre-postgis-3-7`

| File | Result | Bytes | SHA-256 |
| --- | --- | --- | --- |
| globals-only.sql | `pg_dumpall --globals-only` exited 0. Plain SQL, so `pg_restore --list` does not apply. Header is a PostgreSQL cluster dump. Contains role password verifiers. Not copied. | 964 | not hashed |
| tog_gis.dump | `pg_dump -Fc` exited 0. Scripted `pg_restore --list` failed on the unquoted path. Quoted recheck exited 0, 1,402 lines. Not copied. | 1309555666 | F44C8CFA3197D404E2D3B77D23598F3D2126C1FFFC661D991FF49442C8716046 |
| qfieldcloud_db.dump | not created | | |
| postgres.dump | not created | | |

Not copied to `Z:\terraciv_tog_backups` or to the OneDrive `gis_database` folder.

## 3. Server install

Not started. Remote admin ports on 10.1.1.64 timed out: 3389, 5985, 5986, 445, and 135. Stack Builder cannot be run on GISSRV from this PC.

Do not install PostGIS 3.7 until the version target is confirmed. Server PostGIS is 3.5.0. This PC is 3.6. PostGIS 3.7 was not found here.

Checklist for later, on the server, only after that confirmation:

1. Note the installed PostgreSQL version. Inventory recorded PostgreSQL 17.2.
2. Run Application Stack Builder (`C:\Program Files\PostgreSQL\17\bin\stackbuilder.exe` on a machine that has PostgreSQL 17).
3. Select PostgreSQL 17.
4. Choose PostGIS 3.7 for PostgreSQL 17. If 3.7 is not offered, stop. Do not choose another version.
5. Do not tick the option to create a sample database.
6. Keep the existing data directory.
7. Do not restart the PostgreSQL service unless the installer requires it. If it does, wait for a quiet time.
8. Afterwards, confirm the PostgreSQL service is running.
9. Say "installed" before any `ALTER EXTENSION` is run.

## 4. After the install

Not run. Waiting for "installed", and blocked by the incomplete backups and the version mismatch.

## 5. GDAL update

Not run. This step is last and was not reached.

## 6. Rollback

The server was not changed. No rollback is required now.

If a later install does change PostGIS:

1. Reinstall the PostGIS 3.5 package that matches this inventory (extension version 3.5.0 for PostgreSQL 17), or restore the data directory from a backup taken before the install. Do not run `DROP EXTENSION`.
2. Restore roles from `globals-only.sql` only if those roles were changed. That file contains password verifiers. Keep it restricted.
3. Restore a database from its custom-format dump with `pg_restore` into a new empty database, or after a confirmed maintenance window. `tog_gis.dump` in this folder is the only database dump taken. `qfieldcloud_db` and `postgres` still need their own dumps before any upgrade.
