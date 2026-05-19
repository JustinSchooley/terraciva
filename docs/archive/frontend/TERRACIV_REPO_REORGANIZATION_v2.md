# TerraCiv — Repo Reorganization Instructions for Cursor

> **Purpose:** Step-by-step instructions for Cursor to reorganize the existing `terraciv` repository into a clean monorepo structure covering database, API, and frontend.
> **Run from:** The root of the `terraciv` repository.
> **Prerequisites:** All work is committed or stashed before starting. Run `git status` first — there should be no uncommitted changes.
> **Date:** 2026-05-17
> **Updated:** 2026-05-19 — amended after pre-flight reconnaissance of actual repo state.

---

## Confirmed Tech Stack

These are locked decisions. All scaffold files must reflect this stack exactly.

| Layer | Technology |
|---|---|
| Database | PostgreSQL 16 + PostGIS 3.4 |
| GIS tile service | pg_tileserv |
| GIS feature service | pg_featureserv |
| API runtime | Node.js LTS |
| API framework | Hono (TypeScript) |
| Frontend framework | SvelteKit (TypeScript) |
| Map library | OpenLayers |
| Reverse proxy | NGINX (planned — not scaffolded yet) |
| Containerization | Docker (planned later — not scaffolded yet) |
| Authentication | Omitted — not required at this time |

---

## Actual Repo State (Verified by Pre-flight Reconnaissance)

The repo was audited before this reorganization. The actual structure differs from the original assumptions. Key findings:

```
terraciv/
├── .claude/worktrees/         ← 3 prior agent worktrees (not git-tracked, leave alone)
├── .venv/                     ← Python virtual env (gitignored, leave alone)
├── context-kits/              ← 4 empty phase folders + README (leave alone — address later)
├── core/
│   ├── etl/                   ← Python ETL package (cleaners/, pipelines/, validators/)
│   ├── exporters/             ← Python exporters package
│   ├── utils/                 ← Python utilities package
│   ├── __init__.py
│   ├── SCHEMA_NAMES.md        ← moves to db/
│   └── schema/
│       ├── migrations/
│       │   ├── 000_shared_functions.sql
│       │   ├── 001_create_schemas.sql
│       │   ├── 002_ref_lookups.sql  ← exists (not in original instructions)
│       │   └── _TEMPLATE_schema.sql
│       └── seeds/             ← EMPTY
├── deployments/
│   ├── greeneville/config.yaml
│   └── _template/config.yaml  ← exists (keep as-is)
├── docs/                      ← ALREADY EXISTS with real files
│   ├── data-inventory/        ← empty
│   ├── data-sources/          ← empty
│   ├── meeting-notes/         ← empty
│   ├── schema-design/         ← empty
│   ├── DIRECTORY_STRUCTURE.md ← keep at docs/ root
│   ├── GIT_HISTORY.md         ← keep at docs/ root
│   └── PROJECT_CHARTER.md     ← keep at docs/ root
├── exports/greeneville/       ← empty (leave alone — address later)
├── notes/
│   ├── frontend/              ← committed in pre-flight; move to docs/archive/
│   │   ├── TERRACIV_REPO_REORGANIZATION.md
│   │   └── TerraCiv_Frontend_Project_Instructions.md
│   ├── LGIM_Design_Infrastructure.md
│   ├── Schema_Design_Progress_Report.md
│   ├── SCHEMA_NAMES.md        ← DUPLICATE of core/SCHEMA_NAMES.md — delete
│   ├── TerraCiv_Architecture_Update_Instructions.md  ← retire → docs/archive/
│   ├── TerraCiv_DDL_Handoff_Report.md
│   ├── TerraCiv_GIS_Inventory_Report.docx  ← add to .gitignore, then git rm --cached
│   ├── TERRACIV_REPO_UPDATE_INSTRUCTIONS.md  ← retire → docs/archive/
│   ├── TerraCiv_Software_Manager_Status_Report.md
│   ├── TERRACIV_STATUS_2026-05-09.md  ← retire → docs/archive/
│   └── tog_gis_inventory.MD
├── prompts/                   ← leave alone — address later
├── scripts/
│   └── exist-inventory-gis.py ← leave alone — address later
├── tests/fixtures/            ← empty, leave alone
├── .env.example
├── .gitignore
├── README.md
├── requirements.txt
├── setup-structure.ps1        ← leave alone — address later
└── usa_arcgis_servers.pdf     ← move to docs/reference/
```

### Key differences from original assumptions

- `core/` contains a **full Python ETL package** (`etl/`, `exporters/`, `utils/`) in addition to the SQL migrations. The Python code is **renamed to `etl/`**, not deleted.
- `core/schema/migrations/` has **4 files**, not 3 — `002_ref_lookups.sql` exists and must be moved.
- `docs/` **already exists** with its own files. New subdirectories (`architecture/`, `reference/`, `archive/`) are added beneath it.
- `notes/SCHEMA_NAMES.md` is a **duplicate** of `core/SCHEMA_NAMES.md` — the duplicate is deleted.
- Several extra `notes/` files exist that need routing to `docs/archive/`.
- `notes/TerraCiv_GIS_Inventory_Report.docx` is added to `.gitignore` and removed from tracking.
- `usa_arcgis_servers.pdf` is a stray binary at the repo root — moves to `docs/reference/`.
- `notes/frontend/` was committed in pre-flight and moves to `docs/archive/`.

---

## Target Repo Structure (What We Are Building)

```
terraciv/
├── db/                              ← SQL database work (split out of core/)
│   ├── migrations/                  ← DDL migration files
│   │   ├── 000_shared_functions.sql
│   │   ├── 001_create_schemas.sql
│   │   ├── 002_ref_lookups.sql
│   │   ├── _TEMPLATE_schema.sql
│   │   └── ... (003–024 to be written)
│   ├── views/                       ← _web view definitions
│   ├── functions/                   ← stored functions (parcel identify, etc.)
│   ├── seeds/                       ← reference/lookup data inserts
│   └── SCHEMA_NAMES.md             ← moved from core/
│
├── etl/                             ← Python ETL package (renamed from core/)
│   ├── cleaners/
│   ├── exporters/
│   ├── pipelines/
│   ├── utils/
│   └── __init__.py
│
├── api/                             ← Hono + Node.js LTS backend (TypeScript)
│   ├── src/
│   │   ├── routes/                  ← one file per schema (e.g. cadastral.ts)
│   │   ├── queries/                 ← parameterized SQL query files
│   │   ├── middleware/              ← error handling, request logging
│   │   └── index.ts                 ← Hono app entry point
│   ├── package.json
│   └── tsconfig.json
│
├── web/                             ← SvelteKit + TypeScript + OpenLayers frontend
│   ├── src/
│   │   ├── lib/
│   │   │   ├── components/          ← shared Svelte components
│   │   │   ├── map/                 ← OpenLayers map setup and layer configs
│   │   │   └── api/                 ← typed fetch wrappers for the API
│   │   ├── routes/                  ← SvelteKit file-based routes (+page.svelte files)
│   │   └── app.html                 ← SvelteKit root HTML template placeholder
│   ├── package.json
│   ├── svelte.config.js
│   └── tsconfig.json
│
├── deployments/
│   ├── greeneville/config.yaml      ← keep as-is
│   └── _template/config.yaml        ← keep as-is
│
├── docs/                            ← documentation (extends existing docs/)
│   ├── architecture/                ← current authoritative design docs (NEW subdir)
│   │   ├── SCHEMA_NAMES.md         ← copy of db/SCHEMA_NAMES.md (human-browsable)
│   │   ├── Schema_Design_Progress_Report.md
│   │   ├── TerraCiv_DDL_Handoff_Report.md
│   │   ├── tog_gis_inventory.md
│   │   ├── TerraCiv_Software_Manager_Status_Report.md
│   │   ├── TerraCiv_Software_Stack_Report.md  ← new (see Step 5c)
│   │   └── LGIM_Design_Infrastructure.md
│   ├── reference/                   ← static reference material (NEW subdir)
│   │   ├── framework-training-guidance-document.pdf
│   │   └── usa_arcgis_servers.pdf   ← moved from repo root
│   ├── archive/                     ← retired docs (NEW subdir)
│   │   ├── TerraCiv_Architecture_Update_Instructions.md
│   │   ├── TERRACIV_REPO_UPDATE_INSTRUCTIONS.md
│   │   ├── TERRACIV_STATUS_2026-05-09.md
│   │   ├── frontend/                ← moved from notes/frontend/
│   │   │   ├── TERRACIV_REPO_REORGANIZATION.md
│   │   │   └── TerraCiv_Frontend_Project_Instructions.md
│   ├── DIRECTORY_STRUCTURE.md       ← existing, stays at docs/ root
│   ├── GIT_HISTORY.md               ← existing, stays at docs/ root
│   └── PROJECT_CHARTER.md           ← existing, stays at docs/ root
│
├── context-kits/                    ← leave alone (address in a later pass)
├── exports/                         ← leave alone (address in a later pass)
├── prompts/                         ← leave alone (address in a later pass)
├── scripts/                         ← leave alone (address in a later pass)
├── tests/                           ← leave alone
├── .env.example
├── .gitignore
├── README.md
└── requirements.txt
```

**Items NOT moved by this reorganization (address in a later pass):**
`context-kits/`, `exports/`, `prompts/`, `scripts/`, `setup-structure.ps1`

---

## Step 0 — Pre-flight Check

> **Status: COMPLETE.** This step was completed before running these instructions.
> Active branch is `repo-reorganization`. Working tree is clean. All files are committed.
> Do not re-run Step 0. Proceed directly to Step 1.

For reference, the pre-flight steps that were completed:
1. Committed `notes/frontend/` and `notes/TerraCiv_GIS_Inventory_Report.docx` (commit `afc8543` on `main`)
2. Created and checked out branch `repo-reorganization` from `main`

---

## Step 1 — Create the New Top-Level Folder Structure

Create all new folders. Empty folders need a `.gitkeep` placeholder so git tracks them.

```powershell
# Create db/ structure
New-Item -ItemType Directory -Path "db\migrations" -Force
New-Item -ItemType Directory -Path "db\views"      -Force
New-Item -ItemType Directory -Path "db\functions"  -Force
New-Item -ItemType Directory -Path "db\seeds"      -Force

# Create etl/ structure (renamed from core/ Python package)
New-Item -ItemType Directory -Path "etl\cleaners"   -Force
New-Item -ItemType Directory -Path "etl\exporters"  -Force
New-Item -ItemType Directory -Path "etl\pipelines"  -Force
New-Item -ItemType Directory -Path "etl\validators" -Force
New-Item -ItemType Directory -Path "etl\utils"      -Force

# Create api/ structure (Hono + Node.js LTS)
New-Item -ItemType Directory -Path "api\src\routes"     -Force
New-Item -ItemType Directory -Path "api\src\queries"    -Force
New-Item -ItemType Directory -Path "api\src\middleware" -Force

# Create web/ structure (SvelteKit + OpenLayers)
New-Item -ItemType Directory -Path "web\src\lib\components" -Force
New-Item -ItemType Directory -Path "web\src\lib\map"        -Force
New-Item -ItemType Directory -Path "web\src\lib\api"        -Force
New-Item -ItemType Directory -Path "web\src\routes"         -Force

# Create new docs/ subdirectories (docs/ itself already exists)
New-Item -ItemType Directory -Path "docs\architecture" -Force
New-Item -ItemType Directory -Path "docs\reference"    -Force
New-Item -ItemType Directory -Path "docs\archive"      -Force
New-Item -ItemType Directory -Path "docs\archive\frontend" -Force

# Add .gitkeep to empty leaf folders
$emptyFolders = @(
    "db\views",
    "db\functions",
    "db\seeds",
    "api\src\routes",
    "api\src\queries",
    "api\src\middleware",
    "web\src\lib\components",
    "web\src\lib\map",
    "web\src\lib\api",
    "web\src\routes",
    "docs\reference",
    "docs\archive"
)

foreach ($folder in $emptyFolders) {
    New-Item -ItemType File -Path "$folder\.gitkeep" -Force
}
```

---

## Step 2 — Move Database Files (core/schema/ → db/)

Use `git mv` for all moves so git tracks rename history properly.

```powershell
git mv core/schema/migrations/000_shared_functions.sql db/migrations/000_shared_functions.sql
git mv core/schema/migrations/001_create_schemas.sql   db/migrations/001_create_schemas.sql
git mv core/schema/migrations/002_ref_lookups.sql      db/migrations/002_ref_lookups.sql
git mv core/schema/migrations/_TEMPLATE_schema.sql     db/migrations/_TEMPLATE_schema.sql
git mv core/SCHEMA_NAMES.md                            db/SCHEMA_NAMES.md
```

After this, `core/schema/migrations/` and `core/schema/seeds/` should be empty. Remove them:

```powershell
Remove-Item -Recurse -Force core/schema/
```

If this fails, inspect what remains before retrying:

```powershell
Get-ChildItem -Recurse core/schema/
```

---

## Step 3 — Move Python ETL Package (core/ → etl/)

The Python ETL code in `core/` is renamed to `etl/`. Use `git mv` for each subdirectory.

```powershell
git mv core/etl/cleaners/__init__.py   etl/cleaners/__init__.py
git mv core/etl/pipelines/__init__.py  etl/pipelines/__init__.py
git mv core/etl/validators/__init__.py etl/validators/__init__.py
git mv core/etl/__init__.py            etl/__init__.py
git mv core/exporters/__init__.py      etl/exporters/__init__.py
git mv core/utils/__init__.py          etl/utils/__init__.py
git mv core/__init__.py                etl/__init__.py
```

> **Note:** If `core/__init__.py` and `core/etl/__init__.py` conflict at the destination, move `core/etl/__init__.py` to `etl/_etl_init.py` temporarily, then resolve manually. Check whether they have distinct content first:
> ```powershell
> Get-Content core/__init__.py
> Get-Content core/etl/__init__.py
> ```
> If both are empty or identical, move one and skip the other.

After all moves, `core/` should be empty. Remove it:

```powershell
Remove-Item -Recurse -Force core/
```

If removal fails, inspect what remains:

```powershell
Get-ChildItem -Recurse core/
```

---

## Step 4 — Move Documentation Files (notes/ → docs/)

### Authoritative files → docs/architecture/

```powershell
git mv notes/Schema_Design_Progress_Report.md           docs/architecture/Schema_Design_Progress_Report.md
git mv notes/TerraCiv_DDL_Handoff_Report.md             docs/architecture/TerraCiv_DDL_Handoff_Report.md
git mv notes/tog_gis_inventory.MD                       docs/architecture/tog_gis_inventory.md
git mv notes/TerraCiv_Software_Manager_Status_Report.md docs/architecture/TerraCiv_Software_Manager_Status_Report.md
git mv notes/LGIM_Design_Infrastructure.md              docs/architecture/LGIM_Design_Infrastructure.md
```

Note: `tog_gis_inventory.MD` is renamed to lowercase `.md` to match repo convention.

### Copy SCHEMA_NAMES.md to docs/architecture/ (db/ is the primary copy)

```powershell
Copy-Item db/SCHEMA_NAMES.md docs/architecture/SCHEMA_NAMES.md
git add docs/architecture/SCHEMA_NAMES.md
```

### Delete the duplicate notes/SCHEMA_NAMES.md

```powershell
git rm notes/SCHEMA_NAMES.md
```

### Reference material → docs/reference/

```powershell
git mv notes/frontend/TerraCiv_Frontend_Project_Instructions.md docs/archive/frontend/TerraCiv_Frontend_Project_Instructions.md
git mv notes/frontend/TERRACIV_REPO_REORGANIZATION.md           docs/archive/frontend/TERRACIV_REPO_REORGANIZATION.md
```

> **Note:** There is no `framework-training-guidance-document.pdf` in `notes/` — it does not exist in the actual repo. Skip it.

### Move stray PDF from repo root → docs/reference/

```powershell
git mv usa_arcgis_servers.pdf docs/reference/usa_arcgis_servers.pdf
```

### Retired files → docs/archive/

```powershell
git mv notes/TerraCiv_Architecture_Update_Instructions.md docs/archive/TerraCiv_Architecture_Update_Instructions.md
git mv notes/TERRACIV_REPO_UPDATE_INSTRUCTIONS.md         docs/archive/TERRACIV_REPO_UPDATE_INSTRUCTIONS.md
git mv notes/TERRACIV_STATUS_2026-05-09.md                docs/archive/TERRACIV_STATUS_2026-05-09.md
```

### Remove the .docx from git tracking and add to .gitignore

```powershell
git rm --cached notes/TerraCiv_GIS_Inventory_Report.docx
```

Then add to `.gitignore` (handled in Step 7 below).

### Remove now-empty notes/ folder

After all moves above, `notes/` should be empty (the `.docx` is untracked). Remove it:

```powershell
Remove-Item -Recurse -Force notes/
```

If this fails, inspect what remains:

```powershell
Get-ChildItem -Recurse notes/
```

---

## Step 5 — Create API Scaffold Files (Hono + Node.js LTS)

**`api/src/index.ts`**
```typescript
// TerraCiv API
// Runtime:   Node.js LTS
// Framework: Hono (https://hono.dev)
// Purpose:   REST API serving GeoJSON from PostGIS _web views
//            Routes follow /api/v1/{schema}/{table} convention
// Status:    Placeholder — scaffolding not yet complete

import { Hono } from 'hono';

const app = new Hono();

app.get('/', (c) => c.text('TerraCiv API — placeholder'));

export default app;
```

**`api/package.json`**
```json
{
  "name": "terraciv-api",
  "version": "0.1.0",
  "description": "TerraCiv backend API — Hono on Node.js LTS",
  "private": true,
  "type": "module",
  "scripts": {
    "dev": "node --watch src/index.ts",
    "build": "tsc",
    "start": "node dist/index.js"
  },
  "dependencies": {
    "hono": "^4.0.0",
    "pg": "^8.11.0"
  },
  "devDependencies": {
    "@types/node": "^20.0.0",
    "@types/pg": "^8.11.0",
    "typescript": "^5.0.0"
  }
}
```

**`api/tsconfig.json`**
```json
{
  "compilerOptions": {
    "target": "ES2022",
    "module": "ESNext",
    "moduleResolution": "bundler",
    "strict": true,
    "esModuleInterop": true,
    "skipLibCheck": true,
    "outDir": "dist",
    "rootDir": "src"
  },
  "include": ["src/**/*"],
  "exclude": ["node_modules", "dist"]
}
```

---

## Step 6 — Create Frontend Scaffold Files (SvelteKit + OpenLayers)

**`web/src/app.html`**
```html
<!doctype html>
<html lang="en">
  <head>
    <meta charset="utf-8" />
    <meta name="viewport" content="width=device-width, initial-scale=1" />
    <title>TerraCiv</title>
    %sveltekit.head%
  </head>
  <body>
    %sveltekit.body%
  </body>
</html>
```

**`web/src/routes/+page.svelte`**
```svelte
<!-- TerraCiv Web — root page placeholder -->
<!-- Framework: SvelteKit + TypeScript -->
<!-- Map library: OpenLayers -->
<!-- Status: Placeholder — scaffolding not yet complete -->
<h1>TerraCiv</h1>
<p>Map viewer — coming soon.</p>
```

**`web/svelte.config.js`**
```javascript
import adapter from '@sveltejs/adapter-node';
import { vitePreprocess } from '@sveltejs/vite-plugin-svelte';

/** @type {import('@sveltejs/kit').Config} */
const config = {
  preprocess: vitePreprocess(),
  kit: {
    adapter: adapter()
  }
};

export default config;
```

**`web/package.json`**
```json
{
  "name": "terraciv-web",
  "version": "0.1.0",
  "description": "TerraCiv frontend — SvelteKit + TypeScript + OpenLayers",
  "private": true,
  "type": "module",
  "scripts": {
    "dev": "vite dev",
    "build": "vite build",
    "preview": "vite preview"
  },
  "dependencies": {
    "ol": "^9.0.0"
  },
  "devDependencies": {
    "@sveltejs/adapter-node": "^5.0.0",
    "@sveltejs/kit": "^2.0.0",
    "@sveltejs/vite-plugin-svelte": "^3.0.0",
    "svelte": "^4.0.0",
    "svelte-check": "^3.0.0",
    "typescript": "^5.0.0",
    "vite": "^5.0.0"
  }
}
```

**`web/tsconfig.json`**
```json
{
  "extends": "./.svelte-kit/tsconfig.json",
  "compilerOptions": {
    "allowJs": true,
    "checkJs": true,
    "esModuleInterop": true,
    "forceConsistentCasingInFileNames": true,
    "resolveJsonModule": true,
    "skipLibCheck": true,
    "sourceMap": true,
    "strict": true
  }
}
```

---

## Step 5c — Create Software Stack Reference Document

Create `docs/architecture/TerraCiv_Software_Stack_Report.md` with the following content:

```markdown
# TerraCiv — Software Stack Reference

> **Status:** Confirmed and locked as of 2026-05-17.
> **Audience:** Developers, contractors, IT staff, AI development agents.

## Confirmed Stack

| Layer | Technology | Notes |
|---|---|---|
| Database | PostgreSQL 16 + PostGIS 3.4 | On-premise |
| GIS tile service | pg_tileserv | Vector tiles direct from PostGIS |
| GIS feature service | pg_featureserv | OGC API – Features direct from PostGIS |
| API runtime | Node.js LTS | Long-term support release |
| API framework | Hono (TypeScript) | Lightweight, standard-compliant |
| Frontend framework | SvelteKit (TypeScript) | File-based routing, SSR-capable |
| Map library | OpenLayers | Mature projection support, government use |
| Reverse proxy | NGINX | Planned — not yet configured |
| Containerization | Docker | Planned later — not yet configured |
| Authentication | None | Not required at this time |

## Key Design Principles

- **Longevity over novelty:** All runtime choices use LTS or mature releases.
- **Open standards:** OGC-compliant services, vendor-neutral stack throughout.
- **Read-first:** Initial deployment is internal read-only, then external read-only.
  Write/edit features and authentication are future phases.
- **No Bun:** Bun is not used as the production runtime. Node.js LTS is the
  standard. Bun may be used only for internal developer tooling if needed.

## Deferred Decisions

| Decision | Status |
|---|---|
| Authentication / SSO | Deferred — not required for read-only deployment |
| Docker containerization | Planned for a future deployment phase |
| NGINX configuration | Planned — configure when deploying to server |
| RBAC model | Deferred — not required until write features are added |
```

```powershell
# After creating the file above, stage it:
git add docs/architecture/TerraCiv_Software_Stack_Report.md
```

---

## Step 7 — Update .gitignore

Open `.gitignore` and ensure it contains the following. **Do not remove any existing entries** — only add what is missing:

```gitignore
# Dependencies
node_modules/
.venv/
__pycache__/
*.pyc

# SvelteKit generated files
.svelte-kit/

# Build output
dist/
build/
*.egg-info/

# Environment files
.env
.env.local
.env.*.local

# Editor / IDE
.vscode/
.idea/
*.swp
*.swo

# OS
.DS_Store
Thumbs.db

# OneDrive sync artifacts
desktop.ini
~$*

# Python virtual env
.venv/
venv/
env/

# Logs
*.log
npm-debug.log*

# Test coverage
coverage/
.nyc_output/

# Untracked binary reference files (not versioned)
notes/TerraCiv_GIS_Inventory_Report.docx
```

---

## Step 8 — Create the Root README

Create or replace `README.md` at the repo root:

```markdown
# TerraCiv

A reusable, open-source GIS enterprise platform for local governments.
First deployment: **Town of Greeneville, Tennessee**.

## Repository Structure

| Folder | Contents |
|--------|----------|
| `db/` | PostgreSQL/PostGIS migrations, views, functions, seeds |
| `etl/` | Python ETL package — data cleaning, transformation, loading |
| `api/` | Backend API — Hono on Node.js LTS (TypeScript) |
| `web/` | Frontend — SvelteKit + TypeScript + OpenLayers |
| `deployments/` | Deployment-specific configuration (per municipality) |
| `docs/` | Architecture documents, design decisions, data inventory |

## Tech Stack

| Layer | Technology |
|---|---|
| Database | PostgreSQL 16 + PostGIS 3.4 |
| GIS services | pg_tileserv + pg_featureserv |
| ETL | Python (cleaners, pipelines, validators) |
| API | Hono on Node.js LTS (TypeScript) |
| Frontend | SvelteKit + TypeScript + OpenLayers |
| Reverse proxy | NGINX (planned) |
| Containerization | Docker (planned) |

## Quick Start

See `docs/architecture/TerraCiv_Software_Manager_Status_Report.md` for current project status.

See `docs/architecture/TerraCiv_Software_Stack_Report.md` for the confirmed tech stack.

See `db/SCHEMA_NAMES.md` for the canonical 21-schema registry.

## Development Status

Phase 1 (data inventory) and Phase 2 (schema architecture) are complete.
DDL migrations 002–024 are in progress. Frontend and API scaffolding are placeholders.

Initial deployment target: internal read-only map viewer.
```

---

## Step 9 — Add and Commit Everything

```powershell
git add -A
git status
git commit -m "repo: reorganize into etl/db/api/web monorepo — confirmed stack

Structure:
  core/schema/migrations/ → db/migrations/  (4 SQL files incl. 002_ref_lookups.sql)
  core/ (Python ETL)      → etl/            (renamed, not deleted)
  notes/                  → docs/           (architecture/, reference/, archive/)
  api/                    — new scaffold: Hono + Node.js LTS (TypeScript)
  web/                    — new scaffold: SvelteKit + TypeScript + OpenLayers

Stack locked:
  ETL:      Python (etl/)
  API:      Hono on Node.js LTS
  Frontend: SvelteKit + TypeScript + OpenLayers
  Maps:     OpenLayers

Docs:
  Added docs/architecture/TerraCiv_Software_Stack_Report.md
  Retired to docs/archive/: Architecture_Update_Instructions,
    REPO_UPDATE_INSTRUCTIONS, STATUS_2026-05-09, notes/frontend/
  Deleted duplicate: notes/SCHEMA_NAMES.md
  Removed from tracking: notes/TerraCiv_GIS_Inventory_Report.docx
  Moved to docs/reference/: usa_arcgis_servers.pdf
  Normalized .MD extensions to .md

Not moved (address in later pass):
  context-kits/, exports/, prompts/, scripts/, setup-structure.ps1

No SQL or architecture content changed — structural reorganization only."
```

---

## Step 10 — Merge to Main

```powershell
git checkout main
git merge repo-reorganization
git branch -d repo-reorganization
git push origin main
```

---

## Step 11 — Verify Final Structure

```powershell
Get-ChildItem -Recurse -Depth 3 | Where-Object { $_.PSIsContainer } | Select-Object FullName
```

Expected top-level folders: `api`, `db`, `deployments`, `docs`, `etl`, `web`

Confirm required files exist:

```powershell
$requiredFiles = @(
    "db\migrations\000_shared_functions.sql",
    "db\migrations\001_create_schemas.sql",
    "db\migrations\002_ref_lookups.sql",
    "db\migrations\_TEMPLATE_schema.sql",
    "db\SCHEMA_NAMES.md",
    "etl\__init__.py",
    "docs\architecture\Schema_Design_Progress_Report.md",
    "docs\architecture\TerraCiv_DDL_Handoff_Report.md",
    "docs\architecture\tog_gis_inventory.md",
    "docs\architecture\TerraCiv_Software_Manager_Status_Report.md",
    "docs\architecture\TerraCiv_Software_Stack_Report.md",
    "docs\archive\TerraCiv_Architecture_Update_Instructions.md",
    "docs\archive\TERRACIV_REPO_UPDATE_INSTRUCTIONS.md",
    "docs\archive\TERRACIV_STATUS_2026-05-09.md",
    "docs\archive\frontend\TerraCiv_Frontend_Project_Instructions.md",
    "docs\archive\frontend\TERRACIV_REPO_REORGANIZATION.md",
    "docs\reference\usa_arcgis_servers.pdf",
    "api\src\index.ts",
    "api\package.json",
    "api\tsconfig.json",
    "web\src\app.html",
    "web\svelte.config.js",
    "web\package.json",
    "web\tsconfig.json",
    "README.md",
    ".gitignore"
)

foreach ($file in $requiredFiles) {
    if (Test-Path $file) {
        Write-Host "OK      $file" -ForegroundColor Green
    } else {
        Write-Host "MISSING $file" -ForegroundColor Red
    }
}
```

Confirm these paths do NOT exist (were removed):

```powershell
$removedPaths = @(
    "core/",
    "notes/",
    "notes\SCHEMA_NAMES.md"
)

foreach ($path in $removedPaths) {
    if (Test-Path $path) {
        Write-Host "STILL EXISTS (problem): $path" -ForegroundColor Red
    } else {
        Write-Host "GONE (correct):         $path" -ForegroundColor Green
    }
}
```

All lines should print green.

---

## Notes for Cursor

- Use `git mv` for all file moves — never `Move-Item` alone. `git mv` preserves history.
- Do not modify any `.sql` file content. This is a structural reorganization only.
- Do not modify any `.md` file content except to normalize `.MD` → `.md` extensions and the README.
- The `web/` folder uses SvelteKit conventions — `src/routes/` for pages, `src/lib/` for shared code. Do not use a React-style `src/pages/` or `src/components/` layout at the top level.
- The `api/` folder uses Hono on Node.js LTS. Do not scaffold Express, Fastify, or any other framework.
- The `etl/` folder is a Python package. Do not add TypeScript or Node files to it.
- The following folders are intentionally left alone: `context-kits/`, `exports/`, `prompts/`, `scripts/`, `tests/`. Do not move or delete them.
- The `deployments/` folder is not touched by this reorganization. Both `greeneville/` and `_template/` stay as-is.
- Step 0 (pre-flight) is already complete. Do not re-run it.
- If you encounter a file not listed in these instructions, stop and ask before moving it.

---

*TerraCiv Repo Reorganization Instructions — updated 2026-05-19*
*Amended after pre-flight reconnaissance to reflect actual repo state.*