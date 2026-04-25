# TerraCiv — Directory structure and file guide

This document is a **map of the `terraciv` repository** for use as project context (for example in Claude Pro). It describes the intended layout, **Git-tracked** files, and what each file is for. Paths are relative to the repository root unless noted.

---

## Scope of this map

- **In scope:** Source, docs, configs, and scripts that are **tracked by Git** (`git ls-files`), plus **conventional folders** created by `setup-structure.ps1` that may exist locally but are often empty or ignored.
- **Out of scope:** `.git/`, local `.venv/`, Cursor/Claude worktrees under `.claude/worktrees/`, compiled `__pycache__/`, and large binary reference files (for example `usa_arcgis_servers.pdf` is **ignored** by Git because of size limits).

---

## High-level directory tree

```
terraciv/
├── .env.example                 # Template for secrets and paths (tracked)
├── .gitignore                   # Ignores GIS binaries, venv, exports, secrets, etc.
├── README.md                    # Minimal repo title stub
├── requirements.txt             # Pinned Python dependencies (geospatial stack)
├── setup-structure.ps1          # Creates folders, starter configs, optional git init
├── context-kits/
│   └── README.md                # How to assemble phase “kits” for Claude Projects
├── core/                        # Reusable Python package skeleton (no town names)
│   ├── __init__.py
│   ├── etl/
│   │   ├── __init__.py
│   │   ├── cleaners/__init__.py
│   │   ├── pipelines/__init__.py
│   │   └── validators/__init__.py
│   ├── exporters/__init__.py
│   └── utils/__init__.py
├── deployments/
│   ├── _template/
│   │   └── config.yaml          # Copy per new municipality; fill after discovery
│   └── greeneville/
│       └── config.yaml          # Town of Greeneville, TN deployment values
├── docs/
│   ├── DIRECTORY_STRUCTURE.md   # This repository map (for AI / team context)
│   ├── PROJECT_CHARTER.md       # Vision, stack, phases, core vs deployment rules
│   ├── GIT_HISTORY.md           # Explains initial Git/GitHub history and PDF removal
│   ├── data-inventory/          # Created by setup; inventory outputs often gitignored
│   ├── data-sources/            # Created by setup; for source registry work
│   ├── schema-design/           # Created by setup; schema notes and diagrams
│   └── meeting-notes/           # Created by setup
├── prompts/
│   ├── context_start.md         # Early planning prompt + Claude Project setup advice
│   └── conversation-summary-01.md  # Condensed decisions from March 2026
├── scripts/
│   └── exist-inventory-gis.py   # Python GIS inventory walker (stdout / tables)
├── tests/                       # Created by setup; reserved for tests/fixtures
└── exports/                     # Created by setup; generated outputs (gitignored)
```

Folders such as `docs/data-inventory/`, `exports/`, and phase folders under `context-kits/` may be **created locally** by `setup-structure.ps1` but are **not fully represented in Git** until you add files (some paths are ignored by design).

---

## Root files

| File | Purpose |
|------|---------|
| **README.md** | Placeholder title (`# terraciv`). Expand here for clone/install/run instructions if you want a public-facing overview. |
| **requirements.txt** | Pinned versions for **attrs**, **certifi**, **click**, **fiona**, **geopandas**, **numpy**, **pandas**, **pyogrio**, **pyproj**, **shapely**, **tabulate**, **tzdata**, and related transitive pins. Supports the GIS inventory script and future ETL work. |
| **setup-structure.ps1** | PowerShell bootstrap: creates `docs/*`, `context-kits/*`, `core/schema/*`, `core/etl/*`, `deployments/*`, `scripts`, `tests/fixtures`, `exports/greeneville`; ensures empty `__init__.py` files under `core/`; seeds `_template` and `greeneville` `config.yaml`, `context-kits/README.md`, `.env.example`, `.gitignore`, and a template `requirements.txt` **if those files are missing**. Optionally runs `git init`. Default base path points at this repo under OneDrive. |
| **.env.example** | Documents expected environment variables: PostgreSQL **DB_***, and **GIS_DATA_PATH** for pointing tools at existing data (no secrets committed; real `.env` is ignored). |
| **.gitignore** | Excludes shapefiles and other GIS rasters/vectors, `exports/`, most `context-kits/` contents (except the README), `docs/data-inventory/` snapshots, Python artifacts, IDE noise, secrets, logs, `.venv/`, and the large `usa_arcgis_servers.pdf`. |

---

## `context-kits/`

| File | Purpose |
|------|---------|
| **README.md** | Explains **context kits**: curated file bundles per project phase for uploading to a Claude Project; suggests keeping each kit to a manageable size and pairing excerpts from reference books with the charter. |

*(Phase subfolders such as `Phase-1-Data-Sources/` are created by the setup script but are not listed in Git until you add files.)*

---

## `core/`

Reusable **Python package layout** with no municipality-specific code. Today the modules are **empty packages** (only `__init__.py`), reserved for:

- **etl/cleaners**, **etl/pipelines**, **etl/validators** — ingest → clean → validate → load patterns per the charter.
- **exporters** — GeoPackage / Shapefile / GeoJSON generation.
- **utils** — shared helpers.

| File | Purpose |
|------|---------|
| **core/__init__.py** | Package marker (empty). |
| **core/etl/__init__.py** | ETL subpackage marker. |
| **core/etl/cleaners/__init__.py** | Cleaning transforms package marker. |
| **core/etl/pipelines/__init__.py** | Pipeline orchestration package marker. |
| **core/etl/validators/__init__.py** | Validation rules package marker. |
| **core/exporters/__init__.py** | Export writers package marker. |
| **core/utils/__init__.py** | Utilities package marker. |

---

## `deployments/`

Per-town YAML configuration. **Rule:** nothing in `core/` may reference a specific town; all locality lives here.

| File | Purpose |
|------|---------|
| **deployments/_template/config.yaml** | Template: `municipality`, `coordinate_reference_system`, `database`, `parcel_id`, and empty `data_sources` to fill after running discovery against local GIS. |
| **deployments/greeneville/config.yaml** | Greeneville, TN: FIPS state **47**, county **059**, place **31280**; working CRS **EPSG:6576** (NAD83(2011) / Tennessee State Plane); storage CRS **EPSG:4326**; database name **terraciv_greeneville**; `parcel_id` and `data_sources` to be completed after inventory. |

---

## `docs/`

| File | Purpose |
|------|---------|
| **PROJECT_CHARTER.md** | Authoritative **TerraCiv** vision: single-repo split between `core/` and `deployments/`, tech stack (PostGIS, GeoPackage, Python geospatial libs), naming conventions, what belongs in core vs town-specific, phased delivery (inventory → schema → ETL → layers), and success criteria. |
| **GIT_HISTORY.md** | Short **Git narrative**: initial commit included a large PDF; history was amended so the PDF is not in Git (GitHub 100 MB limit); merge of `main` and `master`; notes on dangling pre-amend commit and optional `CHANGELOG.md` going forward. |

**Subfolders** (when present from setup): **data-inventory** (machine-generated inventories; most files gitignored), **data-sources** (registry of federal/state/local sources), **schema-design** (design artifacts), **meeting-notes**.

---

## `prompts/`

| File | Purpose |
|------|---------|
| **context_start.md** | User question plus a long-form answer on **how to set up a Claude Project** for municipal GIS: layered knowledge, what to upload, phased work, avoiding overload. |
| **conversation-summary-01.md** | **March 2026** summary: TerraCiv definition, architecture and naming, tech stack, folder layout from setup script, what is intentionally *not* in the repo, Greeneville config snapshot, and pointers to other artifacts (some filenames in the summary may differ slightly from current repo names). |

---

## `scripts/`

| File | Purpose |
|------|---------|
| **scripts/exist-inventory-gis.py** | **GIS data inventory** tool: walks a directory tree, detects spatial formats (shapefile, GeoPackage, GeoJSON, FileGDB, KML/KMZ, CSV with geometry, DXF, etc.), prints metadata (CRS, fields, geometry types, samples) to **stdout**, and prints a **summary table** (uses **tabulate** when available). Docstring describes usage as `python inventory_gis.py <path>` — the on-disk script name is `exist-inventory-gis.py`. Run after `pip install` per `requirements.txt`. |

---

## Conventional paths (often local only)

| Path | Purpose |
|------|---------|
| **tests/fixtures/** | Small committed fixtures allowed by `.gitignore` exception for `*.geojson` under tests. |
| **exports/greeneville/** | Target for generated exports; whole `exports/` tree is gitignored. |
| **core/schema/migrations/**, **core/schema/seeds/** | Created by setup for future PostGIS migration and seed SQL. |

---

## Quick rules for assistants

1. **Core vs deployment:** Implement reusable logic under `core/`; put FIPS, CRS choices, DB names, and source URLs under `deployments/<town>/`.
2. **Secrets:** Use `.env` locally; never commit; follow `.env.example`.
3. **Large / binary GIS:** Do not commit raw layers; use inventory script and ignored export paths.
4. **Dependencies:** Use `requirements.txt` for reproducible Python environments.

---

*Generated for context loading in AI chats. Update this file when you add major directories or change the role of a top-level file.*
