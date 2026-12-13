import { Fill, Stroke, Style } from 'ol/style';
import type { FeatureLike } from 'ol/Feature';
import type { StyleFunction } from 'ol/style/Style';
import type { LayerDef, SwatchPattern } from './types';

/** Read a CSS variable so map patterns use the same ink color as the legend swatches. */
function cssVar(name: string): string {
  return getComputedStyle(document.documentElement).getPropertyValue(name).trim();
}

/**
 * A fill for polygons: the legend color, with the legend pattern drawn on top.
 * Matches LegendSwatch.svelte, so the map and the legend look the same.
 */
function makeFill(color: string, pattern: SwatchPattern): Fill | undefined {
  if (pattern === 'outline') return undefined; // outline layers have no fill
  if (pattern === 'solid') return new Fill({ color });

  const size = 8;
  const canvas = document.createElement('canvas');
  canvas.width = canvas.height = size;
  const ctx = canvas.getContext('2d');
  if (!ctx) return new Fill({ color });

  ctx.fillStyle = color;
  ctx.fillRect(0, 0, size, size);
  ctx.strokeStyle = cssVar('--color-text');
  ctx.fillStyle = cssVar('--color-text');
  ctx.lineWidth = 1.2;

  // Extra segments past the corners make the diagonal lines meet when the tile repeats.
  const diagonal = (flip: boolean) => {
    for (const offset of [-size, 0, size]) {
      ctx.beginPath();
      if (flip) {
        ctx.moveTo(offset, 0);
        ctx.lineTo(offset + size, size);
      } else {
        ctx.moveTo(offset, size);
        ctx.lineTo(offset + size, 0);
      }
      ctx.stroke();
    }
  };

  if (pattern === 'hatch') diagonal(false);
  else if (pattern === 'cross-hatch') {
    diagonal(false);
    diagonal(true);
  } else if (pattern === 'dots') {
    ctx.beginPath();
    ctx.arc(size / 2, size / 2, 1.2, 0, Math.PI * 2);
    ctx.fill();
  }

  const fill = ctx.createPattern(canvas, 'repeat');
  return new Fill({ color: fill ?? color });
}

/**
 * Build the style for one layer from its legend in layers.json.
 * Which legend entry a feature gets is decided by the layer's `styleField`.
 */
export function createLayerStyle(def: LayerDef): StyleFunction {
  const edge = cssVar('--color-text-muted');
  const styles = new Map<string, Style>();

  for (const entry of def.legend) {
    const outline = entry.pattern === 'outline';
    styles.set(
      entry.value ?? '',
      new Style({
        fill: makeFill(entry.color, entry.pattern),
        stroke: new Stroke({ color: outline ? entry.color : edge, width: outline ? 1.5 : 0.75 }),
      }),
    );
  }

  return (feature: FeatureLike) => {
    // A tile file can hold several layers; draw only ours.
    if (feature.get('layer') !== def.source.sourceLayer) return undefined;
    const key = def.styleField ? String(feature.get(def.styleField)) : '';
    // A value with no legend entry is not drawn, so the map never shows an unexplained color.
    return styles.get(key);
  };
}
