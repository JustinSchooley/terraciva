// Data contract: the shapes of the JSON files the app reads.
// Keep this file in step with docs/data-contract.md. The real export must match it.

/** How a legend swatch is filled. Every entry has a color AND a pattern (WCAG 2.1 AA: never color alone). */
export type SwatchPattern = 'solid' | 'hatch' | 'cross-hatch' | 'dots' | 'outline';

export interface LegendEntry {
  /** Attribute value this entry styles, e.g. "R1". Omit for a single-style layer. */
  value?: string;
  /** Text shown next to the swatch. */
  label: string;
  /** Optional short text drawn beside the swatch, e.g. "R1". Extra help; it does not replace the pattern. */
  code?: string;
  color: string;
  pattern: SwatchPattern;
}

export interface PopupField {
  /** Attribute name in the vector tile. */
  field: string;
  /** Label shown to the reader. */
  label: string;
  /** Optional display format. Plain text when omitted. */
  format?: 'text' | 'number' | 'currency' | 'date' | 'acres';
}

export interface LayerSource {
  type: 'pmtiles';
  /** Path to the .pmtiles file, relative to the app's data folder. */
  url: string;
  /** Name of the layer inside the tile file. */
  sourceLayer: string;
}

export interface LayerDef {
  id: string;
  title: string;
  /** Matches a LayerGroup id. */
  group: string;
  visible: boolean;
  /** 0 to 1. Defaults to 1. */
  opacity?: number;
  geometry: 'polygon' | 'line' | 'point';
  source: LayerSource;
  /** Attribute that picks the legend entry for each feature. */
  styleField?: string;
  legend: LegendEntry[];
  /** Which fields appear when the reader taps a feature. Empty means not identifiable. */
  popup: PopupField[];
  /** Credit line shown on the map while this layer is on, e.g. "Town of Greeneville". */
  attribution: string;
  /** Plain-language explanation shown under the layer's info button. */
  info?: string;
  minZoom?: number;
  maxZoom?: number;
  /** Marks the layer whose features open the parcel details sheet. */
  role?: 'parcel';
}

export interface LayerGroup {
  id: string;
  title: string;
}

export interface Basemap {
  id: string;
  title: string;
  /**
   * How the basemap is drawn:
   * - "pmtiles": self-hosted vector tiles, styled in the app (Protomaps flavor below)
   * - "arcgis-rest": a cached ArcGIS map service, such as the state aerial imagery
   * - "xyz": plain {z}/{x}/{y} image tiles (development only)
   */
  type: 'pmtiles' | 'arcgis-rest' | 'xyz';
  /** Tile file, service address or tile template, depending on `type`. */
  url: string;
  /** Protomaps color scheme for "pmtiles" basemaps, e.g. "light" or "grayscale". */
  flavor?: string;
  /** Credit line shown on the map while this basemap is on, e.g. "© OpenStreetMap contributors". */
  attribution: string;
  /** Page the credit links to (license or data provider). */
  sourceUrl: string;
}

export interface LayersFile {
  version: 1;
  basemaps: Basemap[];
  groups: LayerGroup[];
  layers: LayerDef[];
}

/**
 * Search index: one row per record, columns named once to keep the file small.
 * A value may be null where the column is optional (see docs/data-contract.md).
 */
export interface SearchIndexFile {
  version: 1;
  columns: string[];
  rows: (string | number | null)[][];
}

export interface DataUpdatedFile {
  /** ISO date, YYYY-MM-DD. */
  updated: string;
}
