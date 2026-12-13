import TileLayer from 'ol/layer/Tile';
import type BaseLayer from 'ol/layer/Base';
import XYZ from 'ol/source/XYZ';
import TileArcGISRest from 'ol/source/TileArcGISRest';
import type { Basemap } from './types';

/**
 * Turn one basemap entry from layers.json into an OpenLayers layer.
 * This is the single place that knows how each basemap type is drawn, so swapping
 * the basemap later (for example to a self-hosted PMTiles file) only touches this file.
 *
 * Credit lines are NOT drawn by OpenLayers; our Attribution component reads them
 * from layers.json instead.
 */
export function createBasemapLayer(basemap: Basemap): BaseLayer {
  switch (basemap.type) {
    case 'xyz':
      return new TileLayer({
        // "grayscale" is a development stand-in for the Plain basemap (see app.css).
        className: basemap.flavor === 'grayscale' ? 'basemap-grayscale' : undefined,
        source: new XYZ({ url: basemap.url, maxZoom: 19 }),
      });

    case 'arcgis-rest':
      // The state aerial service. Tiles are requested as map images, which works
      // whether or not the service is cached.
      return new TileLayer({
        source: new TileArcGISRest({ url: basemap.url, params: { FORMAT: 'jpg' } }),
      });

    case 'pmtiles':
      // Planned for production (self-hosted Protomaps extract). Needs new dependencies
      // that are waiting on approval, so it is not built yet.
      throw new Error(`The "${basemap.title}" basemap type (pmtiles) is not built yet.`);
  }
}
