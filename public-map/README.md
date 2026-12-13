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

| Path                          | What it is                                                           |
| ----------------------------- | -------------------------------------------------------------------- |
| `src/main.ts`                 | Starts the app and loads the self-hosted font                        |
| `src/App.svelte`              | Page layout and data loading                                         |
| `src/app.css`                 | CSS reset and all design tokens (colors, spacing, type) as variables |
| `src/components/`             | The screen pieces: header, panel and tabs, map, map tools, footer    |
| `src/lib/config.ts`           | Settings: data folder, home view, town extent, default basemap       |
| `src/lib/types.ts`            | The shape of every data file (the data contract)                     |
| `src/lib/data.ts`             | Loads the JSON files                                                 |
| `src/lib/app-state.svelte.ts` | Shared state the components read (active basemap, panel tab, ...)    |
| `src/lib/basemaps.ts`         | The one place that turns a basemap entry into a map layer            |
| `src/lib/map.ts`              | The map controller: what each map button does                        |
| `src/lib/icons.ts`            | Icon shapes (Lucide, ISC license); add new ones here                 |
| `src/assets/`                 | Town logo                                                            |
| `public/data/sample/`         | Clearly fake sample data (`SAMPLE-0001`)                             |
| `docs/data-contract.md`       | Plain-language description of the data files                         |

## Data

The app reads files from `public/data/sample/` (see `DATA_BASE` in `src/lib/config.ts`).
Real exports go in a different folder under `public/data/`, which git ignores. Never commit real
data, dumps, `.env` files or credentials. See `docs/data-contract.md` for the exact fields.

### Sample tile files

The `.pmtiles` files in `public/data/sample/` are invented and tiny. To rebuild them:
`pip install pmtiles mapbox-vector-tile shapely numpy`, then `python scripts/make-sample-tiles.py`
from this folder. Real exports are never committed; the real tile files go in `public/data/` (git
ignores everything there except `sample/`).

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

The Streets and Plain basemaps still use the public OpenStreetMap tile server, for development
only. Its usage policy does not allow heavy production traffic, so the real basemap (a self-hosted
PMTiles file) must be in place before launch. Which basemap each button shows is set in
`layers.json`, and `src/lib/basemaps.ts` is the only code that draws them, so the swap is small.
Plain is the same tiles shown in grays until then. Aerial uses the state imagery service; its
usage terms are still to be confirmed with the state before launch.

The credit line in the footer is built from `layers.json` (the basemap on screen plus each visible
layer), so keep `attribution` filled in for every entry.

## Fonts and icons

Public Sans is bundled with the app (`@fontsource-variable/public-sans`), so the site makes no
requests to font servers. Icons are inline SVG from `src/lib/icons.ts`; no icon package is needed.
