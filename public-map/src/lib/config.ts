// App-wide settings that are not data. Change here, not inside components.

/** Where the data files live, relative to index.html. */
export const DATA_BASE = 'data/sample/';

/** Greeneville, TN. Longitude and latitude (EPSG:4326). */
export const HOME_CENTER: [number, number] = [-82.83, 36.163];
export const HOME_ZOOM = 12;

/** Wording that must stay visible on screen. Final text is an open item for the town. */
export const DISCLAIMER = 'For information only; not a legal survey.';

/** Rough town area (west, south, east, north in longitude/latitude). Placeholder until the real town boundary is exported. Used by the "Full extent" button. */
export const TOWN_EXTENT: [number, number, number, number] = [-82.89, 36.12, -82.77, 36.21];

/** Zoom level used after "My location". */
export const LOCATE_ZOOM = 17;

/** Basemap shown first. Must match an id in layers.json; the first basemap is used if it does not. */
export const DEFAULT_BASEMAP_ID = 'streets';

/** How long a status message stays on the map, in milliseconds. */
export const MESSAGE_MS = 6000;
