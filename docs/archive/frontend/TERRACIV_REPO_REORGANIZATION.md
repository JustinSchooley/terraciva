# TerraCiv — Repo Reorganization Instructions for Cursor

> **Purpose:** Step-by-step instructions for Cursor to reorganize the existing `terraciv` repository into a clean monorepo structure covering database, API, and frontend.
> **Run from:** The root of the `terraciv` repository.
> **Prerequisites:** All work is committed or stashed before starting. Run `git status` first — there should be no uncommitted changes.
> **Date:** 2026-05-17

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

## Current Repo State (What Exists Now)

The existing repo has this approximate structure:

```
terraciv/
├── core/
│   ├── SCHEMA_NAMES.md
│   └── schema/
│       └── migrations/
│           ├── 000_shared_functions.sql
│           ├── 001_create_schemas.sql
│           └── _TEMPLATE_schema.sql
├── deployments/
│   └── greeneville/
│       └── config.yaml (or similar)
├── notes/
│   ├── tog_gis_inventory.MD
│   ├── Schema_Design_Progress_Report.md
│   ├── TerraCiv_DDL_Handoff_Report.md
│   ├── LGIM_Design_Infrastructure.md
│   ├── TerraCiv_Software_Manager_Status_Report.md
│   ├── TerraCiv_Architecture_Update_Instructions.md  ← retire
│   └── framework-training-guidance-document.pdf
└── README.md (if it exists)
```

---

## Target Repo Structure (What We Are Building)

```
terraciv/
├── db/                              ← all database work (renamed from core/)
│   ├── migrations/                  ← DDL migration files
│   │   ├── 000_shared_functions.sql
│   │   ├── 001_create_schemas.sql
│   │   ├── _TEMPLATE_schema.sql
│   │   └── ... (002–024 to be written)
│   ├── views/                       ← _web view definitions (023_web_views.sql moves here eventually)
│   ├── functions/                   ← stored functions (parcel identify, etc.)
│   ├── seeds/                       ← reference/lookup data inserts
│   └── SCHEMA_NAMES.md             ← moved from core/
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
│   └── greeneville/
│       └── (existing config files — keep as-is)
│
├── docs/                            ← all documentation (replaces notes/)
│   ├── architecture/                ← current authoritative design docs
│   │   ├── SCHEMA_NAMES.md         ← copy here (human-browsable)
│   │   ├── Schema_Design_Progress_Report.md
│   │   ├── TerraCiv_DDL_Handoff_Report.md
│   │   ├── tog_gis_inventory.md
│   │   ├── TerraCiv_Software_Manager_Status_Report.md
│   │   ├── TerraCiv_Software_Stack_Report.md  ← new (see Step 5c)
│   │   └── LGIM_Design_Infrastructure.md
│   ├── reference/                   ← static reference material
│   │   └── framework-training-guidance-document.pdf
│   └── archive/                     ← retired docs (not deleted, just moved)
│       └── TerraCiv_Architecture_Update_Instructions.md
│
├── .gitignore
└── README.md
```

---

## Step 0 — Pre-flight Check

Before touching any files, run the following and confirm output is clean:

```powershell
# From repo root in PowerShell
git status
```

Expected output: `nothing to commit, working tree clean`

If there are uncommitted changes, stop and commit or stash them first.

Confirm your current branch:

```powershell
git branch
```

Create a new branch for this reorganization:

```powershell
git checkout -b repo-reorganization
```

---

## Step 1 — Create the New Top-Level Folder Structure

Create all new folders. Empty folders need a `.gitkeep` placeholder so git tracks them.

```powershell
# Create db/ structure
New-Item -ItemType Directory -Path "db\migrations" -Force
New-Item -ItemType Directory -Path "db\views"      -Force
New-Item -ItemType Directory -Path "db\functions"  -Force
New-Item -ItemType Directory -Path "db\seeds"      -Force

# Create api/ structure (Hono + Node.js LTS)
New-Item -ItemType Directory -Path "api\src\routes"     -Force
New-Item -ItemType Directory -Path "api\src\queries"    -Force
New-Item -ItemType Directory -Path "api\src\middleware" -Force

# Create web/ structure (SvelteKit + OpenLayers)
New-Item -ItemType Directory -Path "web\src\lib\components" -Force
New-Item -ItemType Directory -Path "web\src\lib\map"        -Force
New-Item -ItemType Directory -Path "web\src\lib\api"        -Force
New-Item -ItemType Directory -Path "web\src\routes"         -Force

# Create docs/ structure
New-Item -ItemType Directory -Path "docs\architecture" -Force
New-Item -ItemType Directory -Path "docs\reference"    -Force
New-Item -ItemType Directory -Path "docs\archive"      -Force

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

## Step 2 — Move Database Files (core/ → db/)

Use `git mv` for all moves so git tracks rename history properly.

```powershell
git mv core/schema/migrations/000_shared_functions.sql db/migrations/000_shared_functions.sql
git mv core/schema/migrations/001_create_schemas.sql   db/migrations/001_create_schemas.sql
git mv core/schema/migrations/_TEMPLATE_schema.sql     db/migrations/_TEMPLATE_schema.sql
git mv core/SCHEMA_NAMES.md                            db/SCHEMA_NAMES.md
```

If the `core/schema/migrations/` path differs in your actual repo, adjust source paths. Destination paths are fixed.

---

## Step 3 — Move Documentation Files (notes/ → docs/)

### Authoritative files → docs/architecture/

```powershell
git mv notes/Schema_Design_Progress_Report.md           docs/architecture/Schema_Design_Progress_Report.md
git mv notes/TerraCiv_DDL_Handoff_Report.md             docs/architecture/TerraCiv_DDL_Handoff_Report.md
git mv notes/tog_gis_inventory.MD                       docs/architecture/tog_gis_inventory.md
git mv notes/TerraCiv_Software_Manager_Status_Report.md docs/architecture/TerraCiv_Software_Manager_Status_Report.md
git mv notes/LGIM_Design_Infrastructure.md              docs/architecture/LGIM_Design_Infrastructure.md
```

Note: `tog_gis_inventory.MD` is renamed to lowercase `.md` to match repo convention.

### Copy SCHEMA_NAMES.md to docs/architecture/ (db/ remains primary)

```powershell
Copy-Item db/SCHEMA_NAMES.md docs/architecture/SCHEMA_NAMES.md
git add docs/architecture/SCHEMA_NAMES.md
```

### Reference material → docs/reference/

```powershell
git mv notes/framework-training-guidance-document.pdf docs/reference/framework-training-guidance-document.pdf
```

### Retired file → docs/archive/

```powershell
git mv notes/TerraCiv_Architecture_Update_Instructions.md docs/archive/TerraCiv_Architecture_Update_Instructions.md
```

---

## Step 4 — Remove Now-Empty Folders

```powershell
Remove-Item -Recurse -Force core/
Remove-Item -Recurse -Force notes/
```

If either command fails because a folder is not empty, inspect what remains:

```powershell
Get-ChildItem -Recurse core/
Get-ChildItem -Recurse notes/
```

Move any remaining files to the appropriate location using `git mv`, then retry.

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

Open `.gitignore` (create it if it doesn't exist) and ensure it contains the following. **Do not remove any existing entries** — only add what is missing:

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
| `api/` | Backend API — Hono on Node.js LTS (TypeScript) |
| `web/` | Frontend — SvelteKit + TypeScript + OpenLayers |
| `deployments/` | Deployment-specific configuration (per municipality) |
| `docs/` | Architecture documents, design decisions, data inventory |

## Tech Stack

| Layer | Technology |
|---|---|
| Database | PostgreSQL 16 + PostGIS 3.4 |
| GIS services | pg_tileserv + pg_featureserv |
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
git commit -m "repo: reorganize into db/api/web monorepo — confirmed stack

Structure:
  core/  → db/  (migrations, views, functions, seeds)
  notes/ → docs/ (architecture/, reference/, archive/)
  api/   — new scaffold: Hono + Node.js LTS (TypeScript)
  web/   — new scaffold: SvelteKit + TypeScript + OpenLayers

Stack locked:
  API:      Hono on Node.js LTS
  Frontend: SvelteKit + TypeScript + OpenLayers
  Maps:     OpenLayers (replaces MapLibre GL JS placeholder)

Docs:
  Added docs/architecture/TerraCiv_Software_Stack_Report.md
  Retired TerraCiv_Architecture_Update_Instructions.md → docs/archive/
  Normalized .MD extensions to .md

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

Expected top-level folders: `api`, `db`, `deployments`, `docs`, `web`

Confirm required files exist:

```powershell
$requiredFiles = @(
    "db\migrations\000_shared_functions.sql",
    "db\migrations\001_create_schemas.sql",
    "db\migrations\_TEMPLATE_schema.sql",
    "db\SCHEMA_NAMES.md",
    "docs\architecture\Schema_Design_Progress_Report.md",
    "docs\architecture\TerraCiv_DDL_Handoff_Report.md",
    "docs\architecture\tog_gis_inventory.md",
    "docs\architecture\TerraCiv_Software_Manager_Status_Report.md",
    "docs\architecture\TerraCiv_Software_Stack_Report.md",
    "docs\archive\TerraCiv_Architecture_Update_Instructions.md",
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

All lines should print green.

---

## Notes for Cursor

- Use `git mv` for all file moves — never `Move-Item` alone. `git mv` preserves history.
- Do not modify any `.sql` file content. This is a structural reorganization only.
- Do not modify any `.md` file content except to normalize `.MD` → `.md` extensions and the README.
- The `web/` folder uses SvelteKit conventions — `src/routes/` for pages, `src/lib/` for shared code. Do not use a React-style `src/pages/` or `src/components/` layout at the top level.
- The `api/` folder uses Hono on Node.js LTS. Do not scaffold Express, Fastify, or any other framework.
- If you encounter a file not listed in these instructions, move it to `docs/archive/` and note it in the commit message.
- The `deployments/` folder is not touched by this reorganization.
- If `core/` contains anything not listed in Step 2, ask before moving it.

---

*TerraCiv Repo Reorganization Instructions — updated 2026-05-17*
