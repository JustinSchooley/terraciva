# Data contract (proposal, milestone 1)

These are the files the map reads. The real export should match these field names. The matching
TypeScript types are in `src/lib/types.ts`; change both together.

All files live in one data folder. Sample versions are in `public/data/sample/` and are clearly fake.

## layers.json

```
{ version, basemaps[], groups[], layers[] }
```

| Level   | Field                | Meaning                                                                                                                                                   |
| ------- | -------------------- | --------------------------------------------------------------------------------------------------------------------------------------------------------- |
| basemap | `id`, `title`        | Basemap choices (Streets, Plain)                                                                                                                          |
|         | `type`               | `pmtiles` (self-hosted vector), `arcgis-rest` (cached ArcGIS service, e.g. state aerial) or `xyz` (dev only)                                              |
|         | `url`                | Tile file, service address or tile template, depending on `type`                                                                                          |
|         | `flavor`             | Optional. Protomaps color scheme for `pmtiles` basemaps (`light`, `grayscale`, ...). While a basemap is still `xyz`, `grayscale` draws the tiles in grays |
|         | `attribution`        | Credit text shown on the map while it is on (required)                                                                                                    |
|         | `sourceUrl`          | Page the credit links to, e.g. the license page (required)                                                                                                |
| group   | `id`, `title`        | Panel headings: Base, Planning, Districts, Hazards                                                                                                        |
| layer   | `id`                 | Unique, lowercase, hyphenated                                                                                                                             |
|         | `title`              | Name shown in the panel                                                                                                                                   |
|         | `group`              | A group `id`                                                                                                                                              |
|         | `visible`            | On at first load                                                                                                                                          |
|         | `opacity`            | 0 to 1, default 1                                                                                                                                         |
|         | `geometry`           | `polygon`, `line` or `point`                                                                                                                              |
|         | `source`             | `{ type: "pmtiles", url, sourceLayer }`                                                                                                                   |
|         | `styleField`         | Attribute that selects the legend entry for each feature                                                                                                  |
|         | `legend[]`           | `{ value, label, code, color, pattern }`                                                                                                                  |
|         | `popup[]`            | `{ field, label, format }`: fields shown on tap. Empty = not identifiable                                                                                 |
|         | `attribution`        | Credit text shown on the map while the layer is on (required)                                                                                             |
|         | `info`               | Plain-language note under the info button                                                                                                                 |
|         | `minZoom`, `maxZoom` | Optional visibility limits                                                                                                                                |
|         | `role`               | `"parcel"` on the one layer that opens the parcel details sheet                                                                                           |

Legend `pattern` is one of `solid`, `hatch`, `cross-hatch`, `dots`, `outline`. Every entry needs
both a `color` and a `pattern`, so meaning never depends on color alone. `code` is optional extra text.

Attribution text is collected from the active basemap and active layers and shown on the map at all
times. Basemap data from OpenStreetMap must carry "© OpenStreetMap contributors".

Popup `format` is one of `text` (default), `number`, `currency`, `date`, `acres`.
Parcel owner, mailing address, sale price and appraisal values are public and may be listed here.
Add or remove them in `popup`; no code change is needed.

### Basemap notes

- The sample `xyz` basemaps use the public OpenStreetMap server for development only. Production
  Streets and Plain will be `pmtiles` entries reading one self-hosted file with two flavors.
- Aerial uses the state TNMap imagery service (TDOT orthoimagery, Web Mercator). Its credit line is
  "TDOT Aerial Surveys". Confirm usage terms with the state (STS GIS) before launch.

## Vector tiles (`*.pmtiles`)

One file per layer, Web Mercator. The layer name inside the file must equal `source.sourceLayer`.
Attribute names must match `styleField` and the popup `field` values. Parcel layer fields in the
sample: `parcel_id`, `address`, `zoning`, `land_use`, `acres`.

## search-address.json and search-parcel.json

```
{ version, columns[], rows[][] }
```

Rows are arrays in the order given by `columns`, so the file stays small.
Coordinates are longitude and latitude in EPSG:4326.

| File                  | Columns                           |
| --------------------- | --------------------------------- |
| `search-address.json` | `label`, `lon`, `lat`, `parcelId` |
| `search-parcel.json`  | `parcelId`, `label`, `lon`, `lat` |

In the address index, `parcelId` is optional and always the last column: address points do not map
one-to-one to parcels (condos, several addresses on one parcel, points with no parcel match). Use
`null` when there is no match. `label`, `lon` and `lat` are required. In the parcel index every column
is required.

Owner-name search needs a small backend and is not part of the static version.

## data-updated.json

```
{ "updated": "2026-12-01" }
```

ISO date. Shown on screen as `12/01/26`.

## Open questions for the town

- Final attribute list for parcel details.
- Whether layers need `minZoom` rules beyond the flood example.
- Which basemap tiles to use in production (see the README note on basemaps).
