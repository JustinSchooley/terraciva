<script lang="ts">
  import { onMount } from 'svelte';
  import 'ol/ol.css';
  import ScaleLine from 'ol/control/ScaleLine';
  import { MapController } from '../lib/map';
  import { app } from '../lib/app-state.svelte';
  import { DEFAULT_BASEMAP_ID } from '../lib/config';
  import MapTools from './MapTools.svelte';
  import BasemapSwitcher from './BasemapSwitcher.svelte';

  let mapElement: HTMLElement;
  let scaleElement: HTMLElement;
  // $state.raw: the controller is a class holding the OpenLayers map, so Svelte must not wrap it.
  let controller = $state.raw<MapController | null>(null);

  onMount(() => {
    const created = new MapController(mapElement);
    // Scale bar draws into our own card so it matches the rest of the interface.
    created.map.addControl(new ScaleLine({ target: scaleElement, units: 'us', minWidth: 80 }));
    controller = created;
    // Release the map's listeners if the component is ever removed.
    return () => created.destroy();
  });

  // Show the first basemap once layers.json and the map are both ready.
  $effect(() => {
    if (controller && app.layers && !app.basemapId) {
      const basemaps = app.layers.basemaps;
      const first = basemaps.find((b) => b.id === DEFAULT_BASEMAP_ID) ?? basemaps[0];
      if (first) controller.setBasemap(first);
    }
  });

  // Keep the drawn layers in step with the layer menu (on/off and opacity).
  $effect(() => {
    if (controller && app.layers) {
      controller.syncLayers(
        app.layers,
        $state.snapshot(app.visibleLayerIds),
        $state.snapshot(app.layerOpacity),
      );
    }
  });
</script>

<main class="map-area">
  <!-- tabindex lets keyboard users focus the map and pan with arrow keys, zoom with + and -. -->
  <!-- svelte-ignore a11y_no_noninteractive_tabindex -->
  <div
    id="map"
    class="map"
    role="application"
    aria-label="Map of Greeneville. Arrow keys pan the map. Plus and minus keys zoom."
    tabindex="0"
    bind:this={mapElement}
  ></div>

  {#if controller}
    <div class="corner top-left"><BasemapSwitcher {controller} /></div>
    <div class="corner top-right"><MapTools {controller} /></div>
  {/if}

  <div class="corner bottom-left">
    <div class="map-card scale" bind:this={scaleElement}></div>
  </div>

  <!-- Always in the page so screen readers announce changes. -->
  <div class="status" role="status">
    {#if app.message}<p class="map-card">{app.message}</p>{/if}
  </div>
</main>

<style>
  .map-area {
    grid-area: 1 / 1; /* phone: shares the cell with the bottom sheet */
    position: relative;
    min-height: 0; /* lets the grid row shrink instead of overflowing */
    min-width: 0;
  }

  .map {
    position: absolute;
    inset: 0;
  }

  /* Floating cards sit in the map's corners. */
  .corner {
    position: absolute;
    z-index: 1;
  }

  .top-left {
    top: var(--space-3);
    left: var(--space-3);
  }

  .top-right {
    top: var(--space-3);
    right: var(--space-3);
  }

  /* On phones the bottom sheet's tab bar covers the bottom edge, so lift these clear of it. */
  .bottom-left {
    bottom: calc(var(--sheet-peek) + var(--space-3));
    left: var(--space-3);
  }

  .status {
    position: absolute;
    z-index: 1;
    right: var(--space-3);
    left: var(--space-3);
    bottom: calc(var(--sheet-peek) + var(--space-3) + 3rem);
    display: flex;
    justify-content: center;
    pointer-events: none;
  }

  .status p {
    max-width: 28rem;
    padding: var(--space-2) var(--space-4);
    font-size: var(--text-sm);
  }

  .scale {
    padding: var(--space-1) var(--space-3);
    min-height: 2rem;
  }

  /* OpenLayers draws the scale bar; these rules restyle it with our tokens. */
  .scale :global(.ol-scale-line) {
    position: static;
    padding: 0;
    background: transparent;
  }

  .scale :global(.ol-scale-line-inner) {
    margin: 0;
    font-size: var(--text-sm);
    color: var(--color-text);
    border-color: var(--color-text);
  }

  @media (min-width: 48rem) {
    .map-area {
      grid-area: 1 / 2; /* desktop: second column, beside the panel */
    }

    .bottom-left {
      bottom: var(--space-3);
    }

    .status {
      bottom: var(--space-3);
    }
  }
</style>
