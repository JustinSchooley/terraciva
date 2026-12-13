<script lang="ts">
  import { app } from '../lib/app-state.svelte';
  import LegendSwatch from './LegendSwatch.svelte';

  function setVisible(id: string, on: boolean) {
    app.visibleLayerIds = on
      ? [...app.visibleLayerIds, id]
      : app.visibleLayerIds.filter((v) => v !== id);
  }

  function setOpacity(id: string, percent: number) {
    app.layerOpacity[id] = percent / 100;
  }
</script>

{#if app.layers}
  {#each app.layers.groups as group (group.id)}
    {@const layers = app.layers.layers.filter((l) => l.group === group.id)}
    {#if layers.length}
      <section class="group" aria-labelledby="group-{group.id}">
        <h3 id="group-{group.id}">{group.title}</h3>
        <ul>
          {#each layers as layer (layer.id)}
            {@const on = app.visibleLayerIds.includes(layer.id)}
            <li class="layer">
              <label class="toggle">
                <input
                  type="checkbox"
                  checked={on}
                  onchange={(e) => setVisible(layer.id, e.currentTarget.checked)}
                />
                <span>{layer.title}</span>
              </label>

              {#if on}
                <!-- Legend: every entry has a swatch (color + pattern) and its words. -->
                <ul class="legend" aria-label="{layer.title} legend">
                  {#each layer.legend as entry (entry.label)}
                    <li>
                      <LegendSwatch color={entry.color} pattern={entry.pattern} />
                      <span>
                        {#if entry.code}<strong class="code">{entry.code}</strong>{/if}
                        {entry.label}
                      </span>
                    </li>
                  {/each}
                </ul>

                <div class="opacity">
                  <label for="opacity-{layer.id}">Opacity</label>
                  <input
                    id="opacity-{layer.id}"
                    type="range"
                    min="0"
                    max="100"
                    step="5"
                    value={Math.round((app.layerOpacity[layer.id] ?? 1) * 100)}
                    oninput={(e) => setOpacity(layer.id, e.currentTarget.valueAsNumber)}
                  />
                  <span class="percent">
                    {Math.round((app.layerOpacity[layer.id] ?? 1) * 100)}%
                  </span>
                </div>
              {/if}

              {#if layer.info}
                <details class="info">
                  <summary>About this layer</summary>
                  <p>{layer.info}</p>
                </details>
              {/if}
            </li>
          {/each}
        </ul>
      </section>
    {/if}
  {/each}
{:else}
  <p class="note">Loading layers…</p>
{/if}

<style>
  ul {
    padding: 0;
    list-style: none;
  }

  .group + .group {
    margin-top: var(--space-6);
  }

  h3 {
    margin-bottom: var(--space-2);
    font-size: var(--text-sm);
    font-weight: var(--weight-bold);
    letter-spacing: 0.04em;
    text-transform: uppercase;
    color: var(--color-accent); /* brown: small labels */
  }

  .layer {
    padding: var(--space-1) 0 var(--space-3);
    border-bottom: 1px solid var(--color-border);
  }

  .toggle {
    display: flex;
    align-items: center;
    gap: var(--space-3);
    min-height: var(--tap-min);
    font-weight: var(--weight-medium);
    cursor: pointer;
  }

  input[type='checkbox'] {
    flex: none;
    width: 1.375rem;
    height: 1.375rem;
    accent-color: var(--color-primary);
  }

  .legend {
    display: grid;
    gap: var(--space-2);
    margin: 0 0 var(--space-3) calc(1.375rem + var(--space-3));
    font-size: var(--text-sm);
  }

  .legend li {
    display: flex;
    align-items: center;
    gap: var(--space-2);
  }

  .code {
    margin-right: var(--space-1);
    color: var(--color-primary);
  }

  .opacity {
    display: flex;
    align-items: center;
    gap: var(--space-3);
    margin-left: calc(1.375rem + var(--space-3));
    font-size: var(--text-sm);
  }

  .opacity input {
    flex: 1;
    min-width: 0;
    accent-color: var(--color-primary);
  }

  .percent {
    min-width: 2.5rem;
    text-align: right;
    color: var(--color-text-muted);
  }

  .info {
    margin: var(--space-2) 0 0 calc(1.375rem + var(--space-3));
    font-size: var(--text-sm);
  }

  summary {
    cursor: pointer;
    color: var(--color-primary);
  }

  .info p {
    margin-top: var(--space-1);
    color: var(--color-text-muted);
  }

  .note {
    color: var(--color-text-muted);
  }
</style>
