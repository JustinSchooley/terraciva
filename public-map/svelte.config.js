import { vitePreprocess } from '@sveltejs/vite-plugin-svelte';

export default {
  // Lets <script lang="ts"> and <style> work inside .svelte files.
  preprocess: vitePreprocess(),
};
