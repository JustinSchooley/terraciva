<script lang="ts">
  import { app } from '../lib/app-state.svelte';
  import type { MapController } from '../lib/map';
  import Icon from './Icon.svelte';

  let { controller }: { controller: MapController } = $props();
</script>

{#if app.layers}
  <div class="map-card switcher" role="group" aria-label="Basemap">
    {#each app.layers.basemaps as basemap (basemap.id)}
      <button
        type="button"
        class:active={basemap.id === app.basemapId}
        aria-pressed={basemap.id === app.basemapId}
        onclick={() => controller.setBasemap(basemap)}
      >
        <!-- Selected state shows a check mark and bold text, not color alone. -->
        {#if basemap.id === app.basemapId}<Icon name="check" size={16} />{/if}
        {basemap.title}
      </button>
    {/each}
  </div>
{/if}

<style>
  .switcher {
    display: flex;
    padding: var(--space-1);
    gap: var(--space-1);
  }

  button {
    display: inline-flex;
    align-items: center;
    justify-content: center;
    gap: var(--space-1);
    min-height: var(--tap-min);
    padding: 0 var(--space-3);
    background: transparent;
    border: 1px solid transparent;
    border-radius: var(--radius-sm);
    font-size: var(--text-sm);
    cursor: pointer;
  }

  button:hover {
    background: var(--color-page);
  }

  button.active {
    font-weight: var(--weight-bold);
    color: var(--color-primary);
    background: var(--color-primary-tint);
    border-color: var(--color-primary);
  }
</style>
