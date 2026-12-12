# Greeneville Public Map

A public, read-only web map for the Town of Greeneville, TN. It builds to plain static files:
no database, no server, no keys or credentials.

**Stack:** Svelte 5 + TypeScript + Vite, OpenLayers for the map. Data is read from files
(PMTiles for map layers, JSON for the layer list and search).

Status: milestone 1 (scaffold). The page shows a basic map, the data-updated date and the
disclaimer. Panels, layers, search and tools arrive in milestones 2 to 7.

## Run it

You need Node 20.19 or newer (on the 22 line, 22.13 or newer). Check with `node -v`.

```
cd public-map
npm install
npm run dev        # local site with live reload, usually http://localhost:5173
```

## Check and build

```
npm run check      # TypeScript and Svelte type check
npm run lint       # code problems
npm run format     # tidy formatting (format:check only reports)
npm run build      # writes the finished site to dist/
npm run preview    # serves dist/ locally to test the real build
```

Everything in `dist/` is the website. Copy that folder to any static host. Paths are relative,
so it works at the site root or in a sub-folder.

## Folder guide

| Path                    | What it is                                                           |
| ----------------------- | -------------------------------------------------------------------- |
| `src/main.ts`           | Starts the app                                                       |
| `src/App.svelte`        | Page layout                                                          |
| `src/app.css`           | CSS reset and all design tokens (colors, spacing, type) as variables |
| `src/lib/config.ts`     | Settings: data folder, home view, disclaimer wording                 |
| `src/lib/types.ts`      | The shape of every data file (the data contract)                     |
| `src/lib/data.ts`       | Loads the JSON files                                                 |
| `src/lib/map.ts`        | Creates the OpenLayers map                                           |
| `public/data/sample/`   | Clearly fake sample data (`SAMPLE-0001`)                             |
| `docs/data-contract.md` | Plain-language description of the data files                         |

## Data

The app reads files from `public/data/sample/` (see `DATA_BASE` in `src/lib/config.ts`).
Real exports go in a different folder under `public/data/`, which git ignores. Never commit real
data, dumps, `.env` files or credentials. See `docs/data-contract.md` for the exact fields.

## Adding a layer

Layers are described in `layers.json`, not in code. To add one:

1. Put its `.pmtiles` file next to `layers.json`.
2. Add an entry to `layers` in `layers.json` (copy an existing one). Choose its `group`, set
   `visible`, list its `legend` entries (every entry needs a `color` and a `pattern`), and list
   the `popup` fields to show.
3. Reload the page.

The layer panel that reads this file is built in milestone 3, so this works end to end after that.

## Conventions

- Plain CSS with variables from `src/app.css`. Add a new color or size there first, then use it.
- Small components, with short comments that explain why.
- File and folder names: lowercase, hyphens within a name, underscores between fields.
  Svelte component files use the usual capitalized names (`App.svelte`).
- Aim for WCAG 2.1 AA: keyboard use, labeled controls, enough contrast, and no information
  carried by color alone.

## Basemap note

Milestone 1 uses the public OpenStreetMap tile server only to prove the map works. Its usage policy
does not allow heavy production traffic, so the real basemap (self-hosted PMTiles or a tile
provider) must be chosen before launch.
