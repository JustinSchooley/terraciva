import { defineConfig } from 'vite';
import { svelte } from '@sveltejs/vite-plugin-svelte';

export default defineConfig({
  plugins: [svelte()],
  // Relative asset paths let the built folder be dropped on any static host,
  // at the site root or in a sub-folder, without rebuilding.
  base: './',
});
