<script lang="ts">
  import type { SwatchPattern } from '../lib/types';

  let { color, pattern }: { color: string; pattern: SwatchPattern } = $props();

  // Each swatch needs its own pattern id, because SVG ids are shared across the whole page.
  const id = `swatch-${Math.random().toString(36).slice(2, 9)}`;
</script>

<!-- Color AND pattern: the pattern lines are drawn in the text color so they stay visible
     whatever the fill, and carry the meaning for readers who cannot tell the colors apart. -->
<svg class="swatch" width="28" height="18" viewBox="0 0 28 18" aria-hidden="true" focusable="false">
  {#if pattern === 'hatch'}
    <defs>
      <pattern
        {id}
        width="6"
        height="6"
        patternUnits="userSpaceOnUse"
        patternTransform="rotate(45)"
      >
        <line x1="0" y1="0" x2="0" y2="6" stroke="var(--color-text)" stroke-width="1.5" />
      </pattern>
    </defs>
  {:else if pattern === 'cross-hatch'}
    <defs>
      <pattern
        {id}
        width="6"
        height="6"
        patternUnits="userSpaceOnUse"
        patternTransform="rotate(45)"
      >
        <line x1="0" y1="0" x2="0" y2="6" stroke="var(--color-text)" stroke-width="1.2" />
        <line x1="0" y1="0" x2="6" y2="0" stroke="var(--color-text)" stroke-width="1.2" />
      </pattern>
    </defs>
  {:else if pattern === 'dots'}
    <defs>
      <pattern {id} width="6" height="6" patternUnits="userSpaceOnUse">
        <circle cx="3" cy="3" r="1.2" fill="var(--color-text)" />
      </pattern>
    </defs>
  {/if}

  {#if pattern === 'outline'}
    <rect x="1.5" y="1.5" width="25" height="15" fill="none" stroke={color} stroke-width="3" />
  {:else}
    <rect x="0.5" y="0.5" width="27" height="17" fill={color} />
    {#if pattern !== 'solid'}
      <rect x="0.5" y="0.5" width="27" height="17" fill="url(#{id})" />
    {/if}
    <rect x="0.5" y="0.5" width="27" height="17" fill="none" stroke="var(--color-text-muted)" />
  {/if}
</svg>

<style>
  .swatch {
    flex: none;
  }
</style>
