<script lang="ts">
  import { app } from '../lib/app-state.svelte';
  import type { MapController } from '../lib/map';
  import Icon from './Icon.svelte';

  let { controller }: { controller: MapController } = $props();
</script>

<!-- Every button has a text name. On phones the words are hidden visually (icons only)
     but screen readers still read them. -->
<div class="map-card tools" role="group" aria-label="Map tools">
  <button type="button" onclick={() => controller.zoomIn()}>
    <Icon name="plus" /><span class="label">Zoom in</span>
  </button>
  <button type="button" onclick={() => controller.zoomOut()}>
    <Icon name="minus" /><span class="label">Zoom out</span>
  </button>
  <button type="button" onclick={() => controller.fullExtent()}>
    <Icon name="full-extent" /><span class="label">Full extent</span>
  </button>
  <button type="button" disabled={!app.canBack} onclick={() => controller.previousExtent()}>
    <Icon name="arrow-left" /><span class="label">Previous view</span>
  </button>
  <button type="button" disabled={!app.canForward} onclick={() => controller.nextExtent()}>
    <Icon name="arrow-right" /><span class="label">Next view</span>
  </button>
  <button type="button" onclick={() => controller.locate()}>
    <Icon name="locate" /><span class="label">My location</span>
  </button>
  <button type="button" onclick={() => controller.resetNorth()}>
    <!-- The arrow turns with the map; "N" marks north so it is not color or shape alone. -->
    <span class="north" style:transform="rotate({app.rotation}rad)"><Icon name="north" /></span>
    <span class="label">North up</span>
  </button>
</div>

<style>
  .tools {
    display: flex;
    flex-direction: column;
    padding: var(--space-1);
  }

  button {
    display: flex;
    align-items: center;
    gap: var(--space-3);
    min-width: var(--tap-min);
    min-height: var(--tap-min);
    padding: 0 var(--space-3);
    background: transparent;
    border: 0;
    border-radius: var(--radius-sm);
    font-size: var(--text-sm);
    text-align: left;
    cursor: pointer;
  }

  button:hover:not(:disabled) {
    background: var(--color-primary-tint);
  }

  /* Disabled buttons are dimmed and the pointer says so. Text exemption applies in WCAG. */
  button:disabled {
    color: var(--color-text-muted);
    opacity: 0.45;
    cursor: not-allowed;
  }

  .north {
    display: inline-flex;
  }

  /* Phone: icons only. Same technique as .visually-hidden in app.css. */
  .label {
    position: absolute;
    width: 1px;
    height: 1px;
    margin: -1px;
    overflow: hidden;
    clip: rect(0 0 0 0);
    white-space: nowrap;
  }

  /* Desktop: show the words next to the icons, as in the mockup. */
  @media (min-width: 48rem) {
    .label {
      position: static;
      width: auto;
      height: auto;
      margin: 0;
      overflow: visible;
      clip: auto;
    }

    button {
      min-width: 9.5rem;
    }
  }
</style>
