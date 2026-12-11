# Repo comparison, 2026-12-11

Read-only. Nothing was committed, moved, deleted, pulled, fetched, pruned, or pushed.

- WSL repo: `/home/justin/src/projects/active/terraciva`
- Windows package: `C:\Town GIS\terraciv-migration`
- Remote: `https://github.com/JustinSchooley/terraciv.git`

## WSL repo state

Current branch is `lifecycle-schema`. HEAD is `9432c0f26324bb9f1d43f4f463444b1c06756882`.

This is the lifecycle-schema line, not a checkout of main. `main` is still `c289c6c490ccd2054981867e92ec03297d52aef1`. The merge-base of the two branches is that same main commit. `lifecycle-schema` is 4 commits ahead of `main` and 0 behind. Those four commits are in this repo:

| Commit | Date | Subject |
|---|---|---|
| `68d59da5dc07dd21328ba0850b980e324af67d06` | 2026-12-11 08:56:13 -0500 | archive: move the 23-schema DDL out of db/migrations |
| `75c402002fc1d1de0c4c1c308e26498ae22691ed` | 2026-12-11 08:56:21 -0500 | db: add the five-schema lifecycle migrations |
| `a84a8bbf302ff93394d3796f21c74d78ec271370` | 2026-12-11 08:56:24 -0500 | etl: add the Town GIS load, promote, and QA scripts |
| `9432c0f26324bb9f1d43f4f463444b1c06756882` | 2026-12-11 08:57:05 -0500 | docs: point the live files at tog_gis and the five schemas |

A direct read of GitHub heads shows the same two commits there: `main` at `c289c6c` and `lifecycle-schema` at `9432c0f`. The four commits are on GitHub as well as in this working copy. No fetch or prune was run.

Working tree is clean. Nothing is staged, unstaged, or untracked.

Local branches:

- `lifecycle-schema` at `9432c0f`, tracking `origin/lifecycle-schema`
- `main` at `c289c6c`, tracking `origin/main`

Remote-tracking refs still stored locally:

- `origin/HEAD` -> `origin/main`
- `origin/main` at `c289c6c`
- `origin/lifecycle-schema` at `9432c0f`
- `origin/claude/lucid-kalam-05ff0b` at `faf9a6e`
- `origin/claude/unruffled-wing` at `f34bfae`
- `origin/claude/youthful-curran-4fdb7c` at `faf9a6e`

GitHub currently advertises only `main` and `lifecycle-schema`. The three `origin/claude/*` refs are stale local remote-tracking branches. They were not deleted here.

Last 10 commits on `lifecycle-schema` (the first four are the commits above; the rest are main's history):

```
9432c0f docs: point the live files at tog_gis and the five schemas
a84a8bb etl: add the Town GIS load, promote, and QA scripts
75c4020 db: add the five-schema lifecycle migrations
68d59da archive: move the 23-schema DDL out of db/migrations
c289c6c arch: add finance and economic schemas (21 to 23)
d4692af docs: update DIRECTORY_STRUCTURE.md for post-reorganization monorepo
c9a6ab3 docs: update stale path references after repo reorganization
253beb0 repo: reorganize into etl/db/api/web monorepo — confirmed stack
afc8543 chore: track untracked notes files before reorganization
53b8228 fix: add 002_ref_lookups, repair config.yaml CRS, align schema comments
```

Last 10 commits on `main` and `origin/main` (identical):

```
c289c6c arch: add finance and economic schemas (21 to 23)
d4692af docs: update DIRECTORY_STRUCTURE.md for post-reorganization monorepo
c9a6ab3 docs: update stale path references after repo reorganization
253beb0 repo: reorganize into etl/db/api/web monorepo — confirmed stack
afc8543 chore: track untracked notes files before reorganization
53b8228 fix: add 002_ref_lookups, repair config.yaml CRS, align schema comments
faf9a6e chore: add shared functions and DDL template to migrations
1970fd5 docs: add session status report 2026-05-09
51ff9d2 arch: finalize 21-schema architecture — rename and add schemas
310e63d docs: add directory structure guide
```

The claude remote-tracking branches are short and older than main's tip. `origin/claude/unruffled-wing` ends at `f34bfae`, `794af85`, `18b7cda`, `983580c`. The other two end at `faf9a6e` and then the same older history (`1970fd5`, `51ff9d2`, `310e63d`, `f34bfae`, `794af85`, `18b7cda`, `983580c`).

## File comparison

75 files in the Windows folder. Compared by content with the WSL repo.

### Identical

| Windows file | Bytes |
|---|---:|
| `db/migrations/001_foundation.sql` | 790 |
| `db/migrations/002_edit_history.sql` | 1,601 |
| `db/migrations/003_ref_tables.sql` | 2,008 |
| `db/migrations/004_promote_functions.sql` | 15,517 |
| `etl/load_staging.ps1` | 8,764 |
| `etl/promote_layers.ps1` | 3,328 |
| `etl/qa_report.sql` | 3,976 |
| `etl/run_migration.ps1` | 3,710 |
| `etl/manifest.csv` | 151,101 |

`manifest.csv` is a layer disposition list (source path, target table, CRS action). It does not contain parcel owner or mailing values. It is already tracked in the WSL repo.

### Different

| Windows file | Newer | Difference |
|---|---|---|
| `README.md` | WSL (2026-12-11 08:56, 1,596 bytes; Windows is 2026-12-08 13:51, 3,636 bytes) | The Windows file is the Town GIS migration-package guide (how to run `run_migration.ps1` against `tog_gis`). The WSL file is the TerraCiv product README (repo layout, stack, five schemas). They are different documents, not two edits of one file. |

### Missing from the WSL repo

Migrations added today, not in the four lifecycle commits:

- `db/migrations/005_quarantine_duplicates.sql`
- `db/migrations/006_quarantine_outside_points.sql`
- `db/migrations/007_web_schema.sql`
- `db/migrations/008_clip_regional_layers.sql`

Reports and notes:

- `README.md` is present in both places but different, as above
- `cursor-report.md`
- `cursor-report-db.md`
- `repo-inventory.md`
- `repo-snapshot.md`
- `upgrade-report.md`
- `claude-chat/TerraCiv Project Status and Handoff 2026-12-08.md`

ETL logs (run output, not source):

- `etl/logs/console_run.txt`
- `etl/logs/dump_restore_list.txt`
- `etl/logs/dump_run.txt`
- `etl/logs/load_20261208_135933.csv`
- `etl/logs/load_20261208_135933.ogr2ogr.txt`
- `etl/logs/load_20261208_141422.csv`
- `etl/logs/load_20261208_141422.ogr2ogr.txt`
- `etl/logs/promote_20261208_135933.sql`
- `etl/logs/promote_20261208_135933.txt`
- `etl/logs/promote_20261208_141422.sql`
- `etl/logs/promote_20261208_141422.txt`
- `etl/logs/qa_20261208_135933.txt`
- `etl/logs/qa_20261208_141422.txt`
- `etl/logs/qa_cleanup_20261211.txt`
- `etl/logs/waiting_for_dump_password.txt`
- `etl/logs/waiting_for_password.txt`
- `etl/logs/waiting_for_upgrade_password.txt`

Backups:

- `backups/2026-12-08_tog-gis-loaded-82-layers.dump` (1,309,555,666 bytes)
- `backups/tog_gis_20261208_135933_pre-migration.dump` (7,149 bytes)
- `backups/tog_gis_20261208_141422_pre-migration.dump` (35,900 bytes)
- `backups/pre-postgis-3-7/tog_gis.dump` (1,309,555,666 bytes)
- `backups/pre-postgis-3-7/tog_gis.list.txt`
- `backups/pre-postgis-3-7/globals-only.sql`
- `backups/pre-postgis-3-7/run.log`
- `backups/pre-postgis-3-7/connections.txt`
- `backups/pre-postgis-3-7/databases.txt`
- `backups/pre-postgis-3-7/tog_gis_extensions.txt`
- `backups/pre-postgis-3-7/tog_gis_postgis.txt`
- `backups/pre-postgis-3-7/version.txt`

Cleanup working files, including the pre-cleanup dump, now live inside the package folder:

- `pgbackup_post_postgis/2026-12-11_tog_gis_pre-cleanup.dump` (1,309,555,680 bytes)
- `pgbackup_post_postgis/tog_gis_pre-cleanup.list.txt`
- `pgbackup_post_postgis/counts_before.txt`
- `pgbackup_post_postgis/counts_after_005.txt`
- `pgbackup_post_postgis/counts_after_006.txt`
- `pgbackup_post_postgis/counts_after_007.txt`
- `pgbackup_post_postgis/counts_after_008.txt`
- `pgbackup_post_postgis/counts.sql`
- `pgbackup_post_postgis/cleanup_log.sql`
- `pgbackup_post_postgis/county_catalog.txt`
- `pgbackup_post_postgis/dup_review.sql`
- `pgbackup_post_postgis/dup_review.txt`
- `pgbackup_post_postgis/etl_log_after_005.txt`
- `pgbackup_post_postgis/etl_log_after_006.txt`
- `pgbackup_post_postgis/etl_log_after_007.txt`
- `pgbackup_post_postgis/etl_log_after_008.txt`
- `pgbackup_post_postgis/geometry_columns.txt`
- `pgbackup_post_postgis/postgis_version.txt`
- `pgbackup_post_postgis/precheck.log`
- `pgbackup_post_postgis/precheck.sql`
- `pgbackup_post_postgis/run_005.log`
- `pgbackup_post_postgis/run_006.log`
- `pgbackup_post_postgis/run_007.log`
- `pgbackup_post_postgis/run_008.log`
- `pgbackup_post_postgis/step0.log`
- `pgbackup_post_postgis/step2.log`

The WSL repo also has trees the Windows folder does not: `api/`, `web/`, `docs/`, `deployments/`, `scripts/`, and `prompts/`. The Windows folder is not a full copy of the repo.

## Do not commit

Keep these out of git:

- Every `*.dump` file. The custom-format dumps of `tog_gis` contain the parcel table, including owner and mailing columns.
- `backups/pre-postgis-3-7/globals-only.sql`. It holds database role verifiers. It was not opened for this report.
- `backups/` and `pgbackup_post_postgis/` as working sets. The text files there are run notes and row counts, not an owner extract, but they belong with the dumps.
- `etl/logs/`. Run output. The three `waiting_for_*` files are 9-byte markers; their contents were not printed.
- No `.env` file is in the Windows folder. The repo has `.env.example` only. No shapefile or file-geodatabase source data is in the Windows folder.

`.gitignore` does not cover these. Line 1 of `/home/justin/src/projects/active/terraciva/.gitignore` is one physical line with literal `` `n `` sequences instead of newlines. The rules written there (`*.dump`, `*.log`, `logs/`, `.env`, `secrets/`, shapefile extensions) are not active. `git check-ignore` does not match `foo.dump`, `.env`, or `globals-only.sql`. The only active rules are the later real lines: `.venv/`, `usa_arcgis_servers.pdf`, `.claude/`, `node_modules/`, `npm-debug.log*`, `.svelte-kit/`, `coverage/`, `.nyc_output/`, `~$*`, and `notes/TerraCiv_GIS_Inventory_Report.docx`.

Fix that line before any `git add` of the Windows tree. Until then, a broad add can commit dumps and `globals-only.sql`.

## GitHub readiness

Yes

## Recommendation

Use the WSL repo as the only versioned copy, and keep `C:\Town GIS\terraciv-migration` as the Windows working area for dumps, backups, logs, and the migration run. That split works.

`lifecycle-schema` is already the branch to continue on, and it is already on GitHub at the same commit as this PC. Round two can add commits there. It does not need to create the branch.

Bring across only the files that are source: `005` through `008`, and any report you want in the repo. Leave `001`–`004` and the five identical ETL files alone. Do not copy `README.md` from Windows over the WSL README; they describe different things. Leave `backups/`, `pgbackup_post_postgis/`, and `etl/logs/` in the Windows folder.

Before the first new commit, repair `.gitignore` so the dump, log, secret, and data rules are real lines. `gh` is not installed on this PC. Git already authenticates to GitHub through the Windows credential manager, so round two does not need `gh auth login`.

## NAS dump

`Z:\tog_postgresql-database\2026-12-11_tog_gis_pre-cleanup.dump` was already on the share (12/11/2026 10:08 AM). It matches the package copy `C:\Town GIS\terraciv-migration\pgbackup_post_postgis\2026-12-11_tog_gis_pre-cleanup.dump`: both are 1,309,555,680 bytes and SHA-256 `CB851B7671CE91DD68CFEF593F2A8405521109D27AE29D65C32ECDC220AA7A9D`. The name matches `YYYY-MM-DD_subject_detail.dump`. No second copy was written.

`C:\pgbackup_post_postgis\tog_gis_pre-cleanup.dump` is no longer at that path. The dated file inside the package folder is the local copy.
