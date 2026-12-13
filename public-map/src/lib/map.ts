import Map from 'ol/Map';
import View from 'ol/View';
import Feature from 'ol/Feature';
import Point from 'ol/geom/Point';
import VectorLayer from 'ol/layer/Vector';
import VectorSource from 'ol/source/Vector';
import { Circle as CircleStyle, Fill, Stroke, Style } from 'ol/style';
import { fromLonLat, transformExtent } from 'ol/proj';
import VectorTileLayer from 'ol/layer/VectorTile';
import { PMTilesVectorSource } from 'ol-pmtiles';
import type BaseLayer from 'ol/layer/Base';
import { DATA_BASE, HOME_CENTER, HOME_ZOOM, LOCATE_ZOOM, MESSAGE_MS, TOWN_EXTENT } from './config';
import { app } from './app-state.svelte';
import { createBasemapLayer } from './basemaps';
import { createLayerStyle } from './layer-styles';
import type { Basemap, LayerDef, LayersFile } from './types';

/** One saved map position, for the previous / next extent buttons. */
interface ViewState {
  center: number[];
  zoom: number;
  rotation: number;
}

const MAX_HISTORY = 50;

/** Read a CSS variable from app.css so map graphics use the same tokens as the interface. */
function cssVar(name: string): string {
  return getComputedStyle(document.documentElement).getPropertyValue(name).trim();
}

/** Zero when the reader asked for reduced motion; animations then jump instead. */
function animationMs(): number {
  return window.matchMedia('(prefers-reduced-motion: reduce)').matches ? 0 : 250;
}

/**
 * Owns the OpenLayers map and everything the buttons do to it.
 * Components call these methods; the controller reports state back through `app`.
 */
export class MapController {
  readonly map: Map;

  private basemapLayer: BaseLayer | null = null;
  private readonly dataLayers = new globalThis.Map<string, VectorTileLayer>();
  private readonly failedLayers = new Set<string>();
  private readonly locationSource = new VectorSource();
  private messageTimer: number | undefined;

  // Previous / next extent
  private history: ViewState[] = [];
  private position = -1;
  private restoring = false;

  constructor(target: HTMLElement) {
    this.map = new Map({
      target,
      // Our own labeled buttons replace the default controls (see MapTools.svelte).
      controls: [],
      layers: [],
      view: new View({
        center: fromLonLat(HOME_CENTER),
        zoom: HOME_ZOOM,
        maxZoom: 19,
      }),
    });

    this.map.addLayer(
      new VectorLayer({
        source: this.locationSource,
        zIndex: 100,
        style: new Style({
          image: new CircleStyle({
            radius: 9,
            fill: new Fill({ color: cssVar('--color-primary') }),
            stroke: new Stroke({ color: '#ffffff', width: 3 }),
          }),
        }),
      }),
    );

    this.map.on('moveend', () => this.onMoveEnd());
    this.map.getView().on('change:rotation', () => {
      app.rotation = this.map.getView().getRotation();
    });
  }

  /** Release the map's listeners and canvas. */
  destroy(): void {
    window.clearTimeout(this.messageTimer);
    this.map.setTarget(undefined);
  }

  // ---- Basemap ---------------------------------------------------------------

  setBasemap(basemap: Basemap): void {
    let layer: BaseLayer;
    try {
      layer = createBasemapLayer(basemap);
    } catch (error) {
      this.say((error as Error).message);
      return;
    }
    if (this.basemapLayer) this.map.removeLayer(this.basemapLayer);
    // Index 0 keeps the basemap underneath every other layer.
    this.map.getLayers().insertAt(0, layer);
    this.basemapLayer = layer;
    app.basemapId = basemap.id;
  }

  // ---- Data layers -----------------------------------------------------------

  /**
   * Make the map match the layer menu. A layer is created the first time it is switched on,
   * so tile files nobody asks for are never downloaded.
   */
  syncLayers(file: LayersFile, visibleIds: string[], opacity: Record<string, number>): void {
    file.layers.forEach((def, index) => {
      const visible = visibleIds.includes(def.id);
      let layer = this.dataLayers.get(def.id);
      if (!layer && visible) {
        layer = this.createDataLayer(def, index);
        this.dataLayers.set(def.id, layer);
        this.map.addLayer(layer);
      }
      layer?.setVisible(visible);
      layer?.setOpacity(opacity[def.id] ?? def.opacity ?? 1);
    });
  }

  private createDataLayer(def: LayerDef, index: number): VectorTileLayer {
    const source = new PMTilesVectorSource({
      url: new URL(DATA_BASE + def.source.url, document.baseURI).href,
    });
    source.on('tileloaderror', () => {
      // Say it once per layer, not once per tile.
      if (this.failedLayers.has(def.id)) return;
      this.failedLayers.add(def.id);
      this.say(`The ${def.title} layer could not be loaded.`);
    });
    return new VectorTileLayer({
      source,
      style: createLayerStyle(def),
      // Parcel lines stay on top so they remain visible over area layers;
      // the others stack in layers.json order.
      zIndex: def.role === 'parcel' ? 50 : 10 + index,
      minZoom: def.minZoom !== undefined ? def.minZoom - 0.001 : undefined,
      maxZoom: def.maxZoom,
    });
  }

  // ---- Buttons ---------------------------------------------------------------

  zoomIn(): void {
    this.zoomBy(1);
  }

  zoomOut(): void {
    this.zoomBy(-1);
  }

  /** Show the whole town again. */
  fullExtent(): void {
    const extent = transformExtent(TOWN_EXTENT, 'EPSG:4326', 'EPSG:3857');
    this.map.getView().fit(extent, { duration: animationMs(), size: this.map.getSize() });
  }

  previousExtent(): void {
    this.goTo(this.position - 1);
  }

  nextExtent(): void {
    this.goTo(this.position + 1);
  }

  /** Turn the map so north is up again. */
  resetNorth(): void {
    this.map.getView().animate({ rotation: 0, duration: animationMs() });
  }

  /** Ask the browser for the reader's position and show it. Nothing is sent anywhere. */
  locate(): void {
    if (!('geolocation' in navigator)) {
      this.say('This browser cannot share your location.');
      return;
    }
    this.say('Finding your location…');
    navigator.geolocation.getCurrentPosition(
      (position) => {
        const center = fromLonLat([position.coords.longitude, position.coords.latitude]);
        this.locationSource.clear();
        this.locationSource.addFeature(new Feature(new Point(center)));
        const view = this.map.getView();
        view.animate({
          center,
          zoom: Math.max(view.getZoom() ?? 0, LOCATE_ZOOM),
          duration: animationMs(),
        });
        this.say('Your location is marked on the map.');
      },
      (error) => {
        this.say(
          error.code === error.PERMISSION_DENIED
            ? 'Location is turned off for this site. Allow it in your browser settings to use this button.'
            : 'Your location could not be found. Try again outdoors or with a better signal.',
        );
      },
      { enableHighAccuracy: true, timeout: 10000, maximumAge: 60000 },
    );
  }

  // ---- Internals -------------------------------------------------------------

  private zoomBy(delta: number): void {
    const view = this.map.getView();
    view.animate({ zoom: (view.getZoom() ?? HOME_ZOOM) + delta, duration: animationMs() });
  }

  /** Show a short message on the map (and to screen readers), then clear it. */
  private say(text: string): void {
    window.clearTimeout(this.messageTimer);
    app.message = text;
    this.messageTimer = window.setTimeout(() => (app.message = ''), MESSAGE_MS);
  }

  private currentView(): ViewState {
    const view = this.map.getView();
    return {
      center: view.getCenter() ?? fromLonLat(HOME_CENTER),
      zoom: view.getZoom() ?? HOME_ZOOM,
      rotation: view.getRotation(),
    };
  }

  /** Save each settled map position so Previous / Next can walk back through them. */
  private onMoveEnd(): void {
    if (this.restoring) {
      // This move came from Previous / Next; do not record it as a new stop.
      this.restoring = false;
    } else {
      const now = this.currentView();
      const last = this.history[this.position];
      const unchanged =
        last &&
        last.zoom === now.zoom &&
        last.rotation === now.rotation &&
        last.center[0] === now.center[0] &&
        last.center[1] === now.center[1];
      if (!unchanged) {
        // A new move ends the "forward" trail, like a browser's back button.
        this.history = this.history.slice(0, this.position + 1);
        this.history.push(now);
        if (this.history.length > MAX_HISTORY) this.history.shift();
        this.position = this.history.length - 1;
      }
    }
    app.canBack = this.position > 0;
    app.canForward = this.position < this.history.length - 1;
  }

  private goTo(index: number): void {
    const target = this.history[index];
    if (!target) return;
    this.position = index;
    this.restoring = true;
    const view = this.map.getView();
    view.setCenter(target.center);
    view.setZoom(target.zoom);
    view.setRotation(target.rotation);
    app.canBack = this.position > 0;
    app.canForward = this.position < this.history.length - 1;
  }
}
