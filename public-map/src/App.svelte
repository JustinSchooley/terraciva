<script lang="ts">
  import { onMount } from 'svelte';
  import { app } from './lib/app-state.svelte';
  import { loadDataUpdated, loadLayers } from './lib/data';
  import Header from './components/Header.svelte';
  import Panel from './components/Panel.svelte';
  import MapView from './components/MapView.svelte';
  import Footer from './components/Footer.svelte';

  // Load the two small JSON files the shell needs. Everything else waits for later milestones.
  onMount(() => {
    loadLayers()
      .then((file) => {
        app.layers = file;
        app.visibleLayerIds = file.layers.filter((l) => l.visible).map((l) => l.id);
        app.layerOpacity = Object.fromEntries(file.layers.map((l) => [l.id, l.opacity ?? 1]));
      })
      .catch((error: Error) => (app.loadError = error.message));

    loadDataUpdated()
      .then((date) => (app.dataUpdated = date))
      .catch((error: Error) => (app.loadError = error.message));
  });
</script>

<a class="skip-link" href="#map">Skip to map</a>

<div class="shell">
  <Header />
  <div class="workspace">
    <Panel />
    <MapView />
  </div>
  <Footer />
</div>

<style>
  /* Three rows: header, workspace (takes the rest), footer. */
  .shell {
    display: grid;
    grid-template-rows: auto 1fr auto;
    height: 100%;
  }

  /* Phone: panel and map share one cell; the panel is a sheet laid over the map's bottom edge.
     Desktop: panel in the first column, map in the second. */
  .workspace {
    position: relative;
    display: grid;
    grid-template-columns: 1fr;
    min-height: 0;
  }

  @media (min-width: 48rem) {
    .workspace {
      grid-template-columns: var(--panel-width) 1fr;
    }
  }
</style>
