<script lang="ts">
  import { app } from '../lib/app-state.svelte';
  import { DISCLAIMER } from '../lib/config';

  /**
   * Credit lines come from layers.json: the basemap on screen plus every layer that
   * is switched on. The same credit is listed once even if several entries share it.
   */
  const credits = $derived.by(() => {
    const file = app.layers;
    if (!file) return [];
    const list: { text: string; url?: string }[] = [];
    const basemap = file.basemaps.find((b) => b.id === app.basemapId);
    if (basemap) list.push({ text: basemap.attribution, url: basemap.sourceUrl });
    for (const layer of file.layers) {
      if (app.visibleLayerIds.includes(layer.id)) list.push({ text: layer.attribution });
    }
    return list.filter((c, i) => list.findIndex((o) => o.text === c.text) === i);
  });
</script>

<footer class="footer">
  <p>
    {#if app.loadError}
      <span role="alert">{app.loadError}</span>
    {:else}
      Data updated {app.dataUpdated || '…'}.
    {/if}
    {DISCLAIMER}
  </p>
  {#if credits.length}
    <p>
      Map data:
      {#each credits as credit, i (credit.text)}
        {#if i > 0}<span class="sep" aria-hidden="true">·</span>{/if}
        {#if credit.url}
          <a href={credit.url} target="_blank" rel="noopener noreferrer">{credit.text}</a>
        {:else}
          {credit.text}
        {/if}
      {/each}
    </p>
  {/if}
</footer>

<style>
  .footer {
    display: flex;
    flex-wrap: wrap;
    gap: var(--space-1) var(--space-6);
    padding: var(--space-2) var(--space-4);
    font-size: var(--text-sm);
    color: var(--color-text-muted);
    background: var(--color-surface);
    border-top: 1px solid var(--color-border);
  }

  a {
    color: var(--color-primary);
  }

  .sep {
    margin: 0 var(--space-1);
  }
</style>
