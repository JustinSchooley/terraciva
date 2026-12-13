// Shared state the components read. Components read these values and Svelte redraws
// whatever depends on them. Change values through the helpers in this folder, not
// from random places, so it stays easy to follow.
import type { LayersFile } from './types';

export type PanelTab = 'search' | 'parcel' | 'layers' | 'help';

export const app = $state({
  /** layers.json, once loaded. */
  layers: null as LayersFile | null,
  /** Id of the basemap on screen. Empty until layers.json has loaded. */
  basemapId: '',
  /** Ids of layers switched on. Milestone 3 will change this from the layer menu. */
  visibleLayerIds: [] as string[],
  /** Opacity per layer id, 0 to 1. Starts from layers.json; the layer menu changes it. */
  layerOpacity: {} as Record<string, number>,

  /** Left panel (desktop) or bottom sheet (phone). */
  tab: 'search' as PanelTab,
  sheetOpen: false,

  /** Previous / next extent buttons. */
  canBack: false,
  canForward: false,
  /** Map rotation in radians, for the north arrow. */
  rotation: 0,

  /** Short status text shown on the map and read aloud, e.g. location results. */
  message: '',

  /** "12/01/26" style date from data-updated.json. */
  dataUpdated: '',
  loadError: '',
});
