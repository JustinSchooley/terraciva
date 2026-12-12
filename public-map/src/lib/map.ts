import Map from 'ol/Map';
import View from 'ol/View';
import TileLayer from 'ol/layer/Tile';
import OSM from 'ol/source/OSM';
import { fromLonLat } from 'ol/proj';
import { HOME_CENTER, HOME_ZOOM } from './config';

/**
 * Build the OpenLayers map inside the given element.
 * Controls are left off on purpose: Svelte components draw our own labeled buttons (milestone 2).
 */
export function createMap(target: HTMLElement): Map {
  return new Map({
    target,
    controls: [],
    layers: [new TileLayer({ source: new OSM() })],
    view: new View({
      center: fromLonLat(HOME_CENTER),
      zoom: HOME_ZOOM,
    }),
  });
}
