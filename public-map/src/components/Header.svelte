<script lang="ts">
  import logoUrl from '../assets/greeneville-logo.svg';
</script>

<header class="header">
  <img class="logo" src={logoUrl} alt="Town of Greeneville" />
  <h1>Public Map</h1>
</header>

<style>
  .header {
    display: flex;
    align-items: center;
    gap: var(--space-3);
    padding: var(--space-2) var(--space-4);
    background: var(--color-surface);
    border-bottom: 1px solid var(--color-border);
  }

  .logo {
    height: 2.25rem; /* logo is wide; height sets the size, width follows */
    width: auto;
  }

  h1 {
    padding-left: var(--space-3);
    font-size: var(--text-lg);
    font-weight: var(--weight-bold);
    color: var(--color-primary);
    border-left: 1px solid var(--color-border);
  }

  @media (min-width: 48rem) {
    .header {
      padding: var(--space-3) var(--space-6);
    }

    .logo {
      height: 2.75rem;
    }
  }
</style>
