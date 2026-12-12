<script lang="ts">
  import { onMount } from 'svelte';
  import 'ol/ol.css';
  import { createMap } from './lib/map';
  import { loadDataUpdated } from './lib/data';
  import { DISCLAIMER } from './lib/config';

  let mapElement: HTMLElement;
  let dataUpdated = $state('');
  let loadError = $state('');

  onMount(() => {
    const map = createMap(mapElement);

    loadDataUpdated()
      .then((date) => (dataUpdated = date))
      .catch((error: Error) => (loadError = error.message));

    // Release the map's listeners if the component is ever removed.
    return () => map.setTarget(undefined);
  });
</script>

<div class="shell">
  <header class="header">
    <h1>Greeneville Public Map</h1>
  </header>

  <main class="map" bind:this={mapElement} aria-label="Map of Greeneville"></main>

  <footer class="footer">
    {#if loadError}
      <span role="alert">{loadError}</span>
    {:else}
      <span>Data updated {dataUpdated || '…'}.</span>
    {/if}
    <span>{DISCLAIMER}</span>
  </footer>
</div>

<style>
  /* Three rows: header, map (takes the rest), footer. */
  .shell {
    display: grid;
    grid-template-rows: auto 1fr auto;
    height: 100%;
  }

  .header {
    padding: var(--space-3) var(--space-4);
    color: #ffffff;
    background: var(--color-primary);
  }

  h1 {
    font-size: var(--text-lg);
  }

  .map {
    min-height: 0; /* lets the grid row shrink instead of overflowing */
  }

  .footer {
    display: flex;
    flex-wrap: wrap;
    gap: var(--space-1) var(--space-4);
    padding: var(--space-2) var(--space-4);
    font-size: var(--text-sm);
    color: var(--color-text-muted);
    background: var(--color-surface-alt);
    border-top: 1px solid var(--color-border);
  }
</style>
