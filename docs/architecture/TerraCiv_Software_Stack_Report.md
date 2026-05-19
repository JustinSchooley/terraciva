# TerraCiv — Software Stack Reference

> **Status:** Confirmed and locked as of 2026-05-17.
> **Audience:** Developers, contractors, IT staff, AI development agents.

## Confirmed Stack

| Layer | Technology | Notes |
|---|---|---|
| Database | PostgreSQL 16 + PostGIS 3.4 | On-premise |
| GIS tile service | pg_tileserv | Vector tiles direct from PostGIS |
| GIS feature service | pg_featureserv | OGC API – Features direct from PostGIS |
| API runtime | Node.js LTS | Long-term support release |
| API framework | Hono (TypeScript) | Lightweight, standard-compliant |
| Frontend framework | SvelteKit (TypeScript) | File-based routing, SSR-capable |
| Map library | OpenLayers | Mature projection support, government use |
| Reverse proxy | NGINX | Planned — not yet configured |
| Containerization | Docker | Planned later — not yet configured |
| Authentication | None | Not required at this time |

## Key Design Principles

- **Longevity over novelty:** All runtime choices use LTS or mature releases.
- **Open standards:** OGC-compliant services, vendor-neutral stack throughout.
- **Read-first:** Initial deployment is internal read-only, then external read-only.
  Write/edit features and authentication are future phases.
- **No Bun:** Bun is not used as the production runtime. Node.js LTS is the
  standard. Bun may be used only for internal developer tooling if needed.

## Deferred Decisions

| Decision | Status |
|---|---|
| Authentication / SSO | Deferred — not required for read-only deployment |
| Docker containerization | Planned for a future deployment phase |
| NGINX configuration | Planned — configure when deploying to server |
| RBAC model | Deferred — not required until write features are added |
