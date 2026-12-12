<script lang="ts">
  import { app, type PanelTab } from '../lib/app-state.svelte';
  import { DISCLAIMER } from '../lib/config';
  import Icon from './Icon.svelte';
  import type { IconName } from '../lib/icons';

  const tabs: { id: PanelTab; label: string; icon: IconName }[] = [
    { id: 'search', label: 'Search', icon: 'search' },
    { id: 'parcel', label: 'Parcel', icon: 'parcel' },
    { id: 'layers', label: 'Layers', icon: 'layers' },
    { id: 'help', label: 'Help', icon: 'info' },
  ];

  function select(id: PanelTab) {
    app.tab = id;
    app.sheetOpen = true; // phone: choosing a tab raises the sheet
  }

  /** Arrow keys move between tabs, as screen reader users expect from a tab list. */
  function onKeydown(event: KeyboardEvent, index: number) {
    let next: number;
    if (event.key === 'ArrowRight') next = (index + 1) % tabs.length;
    else if (event.key === 'ArrowLeft') next = (index - 1 + tabs.length) % tabs.length;
    else if (event.key === 'Home') next = 0;
    else if (event.key === 'End') next = tabs.length - 1;
    else return;
    event.preventDefault();
    select(tabs[next].id);
    document.getElementById(`tab-${tabs[next].id}`)?.focus();
  }
</script>

<!-- Desktop: a left panel. Phone: a bottom sheet that rises from the tab bar. -->
<section class="panel" class:open={app.sheetOpen} aria-label="Map panel">
  <div class="tabbar">
    <div class="tablist" role="tablist" aria-label="Map panel sections">
      {#each tabs as tab, i (tab.id)}
        <button
          type="button"
          role="tab"
          id="tab-{tab.id}"
          aria-selected={app.tab === tab.id}
          aria-controls="tabpanel"
          tabindex={app.tab === tab.id ? 0 : -1}
          onclick={() => select(tab.id)}
          onkeydown={(e) => onKeydown(e, i)}
        >
          <Icon name={tab.icon} />
          <span>{tab.label}</span>
        </button>
      {/each}
    </div>
    <!-- Phone only: raise or lower the sheet. -->
    <button
      type="button"
      class="toggle"
      aria-expanded={app.sheetOpen}
      aria-controls="tabpanel"
      onclick={() => (app.sheetOpen = !app.sheetOpen)}
    >
      <Icon name={app.sheetOpen ? 'chevron-down' : 'chevron-up'} />
      <span class="visually-hidden">{app.sheetOpen ? 'Close panel' : 'Open panel'}</span>
    </button>
  </div>

  <div class="body" id="tabpanel" role="tabpanel" aria-labelledby="tab-{app.tab}" tabindex="0">
    {#if app.tab === 'search'}
      <h2>Search</h2>
      <p class="note">Address and parcel number search is coming in a later update.</p>
    {:else if app.tab === 'parcel'}
      <h2>Parcel</h2>
      <p class="note">Select a parcel on the map to see its details here.</p>
    {:else if app.tab === 'layers'}
      <h2>Layers</h2>
      <p class="note">The layer list and legend are coming in a later update.</p>
    {:else}
      <h2>Help</h2>
      <p>
        Drag the map to move it. Use the buttons on the map to zoom, return to the whole town, or
        step back to a previous view. Choose Streets, Plain or Aerial to change the background.
      </p>
      <p>
        The My location button asks your browser for your position. Your location stays on your
        device; this site does not store or send it.
      </p>
      <p class="note">{DISCLAIMER}</p>
    {/if}
  </div>
</section>

<style>
  /* ---- Phone (default): bottom sheet ---- */
  .panel {
    grid-area: 1 / 1;
    align-self: end;
    z-index: 2;
    display: flex;
    flex-direction: column;
    max-height: 55dvh;
    background: var(--color-surface);
    border-radius: var(--radius-lg) var(--radius-lg) 0 0;
    box-shadow: var(--shadow-card);
  }

  .tabbar {
    display: flex;
    align-items: stretch;
    min-height: var(--sheet-peek);
    border-bottom: 1px solid var(--color-border);
  }

  .tablist {
    display: flex;
    flex: 1;
  }

  .tablist button,
  .toggle {
    background: transparent;
    border: 0;
    cursor: pointer;
  }

  /* Phone tabs: icon above label. */
  .tablist button {
    display: flex;
    flex: 1;
    flex-direction: column;
    align-items: center;
    justify-content: center;
    gap: var(--space-1);
    min-height: var(--tap-min);
    padding: var(--space-1);
    font-size: var(--text-sm);
    color: var(--color-text-muted);
    border-bottom: 3px solid transparent;
  }

  /* Selected tab: heavier text AND a bar under it, not color alone. */
  .tablist button[aria-selected='true'] {
    font-weight: var(--weight-bold);
    color: var(--color-primary);
    border-bottom-color: var(--color-primary);
  }

  .tablist button:hover {
    background: var(--color-primary-tint);
  }

  .toggle {
    width: var(--tap-min);
    display: flex;
    align-items: center;
    justify-content: center;
  }

  .body {
    flex: 1;
    min-height: 0;
    padding: var(--space-4);
    overflow-y: auto;
  }

  /* Closed sheet shows only the tab bar. display:none also hides it from screen readers. */
  .panel:not(.open) .body {
    display: none;
  }

  h2 {
    margin-bottom: var(--space-3);
    font-size: var(--text-lg);
    color: var(--color-primary);
  }

  .body p + p {
    margin-top: var(--space-3);
  }

  .note {
    color: var(--color-text-muted);
  }

  /* ---- Desktop: left panel ---- */
  @media (min-width: 48rem) {
    .panel {
      grid-area: 1 / 1;
      align-self: stretch;
      width: var(--panel-width);
      max-height: none;
      border-radius: 0;
      border-right: 1px solid var(--color-border);
      box-shadow: none;
    }

    .tabbar {
      min-height: 0;
    }

    .tablist button {
      flex-direction: row;
      gap: var(--space-2);
      padding: var(--space-3) var(--space-2);
    }

    .toggle {
      display: none;
    }

    /* The panel is always open on desktop. */
    .panel:not(.open) .body {
      display: block;
    }
  }
</style>
