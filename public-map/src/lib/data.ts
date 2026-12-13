import { DATA_BASE } from './config';
import type { DataUpdatedFile, LayersFile } from './types';

/** Fetch one JSON file from the data folder. Throws a readable error on failure. */
export async function loadJson<T>(name: string): Promise<T> {
  const response = await fetch(DATA_BASE + name);
  if (!response.ok) {
    throw new Error(`Could not load ${name} (HTTP ${response.status})`);
  }
  return (await response.json()) as T;
}

/** "2026-12-01" becomes "12/01/26" to match the wording on the wireframes. */
export function formatShortDate(iso: string): string {
  const [year, month, day] = iso.split('-');
  return `${month}/${day}/${year.slice(2)}`;
}

export async function loadDataUpdated(): Promise<string> {
  const file = await loadJson<DataUpdatedFile>('data-updated.json');
  return formatShortDate(file.updated);
}

export async function loadLayers(): Promise<LayersFile> {
  return loadJson<LayersFile>('layers.json');
}
