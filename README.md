# TerraCiv

A reusable, open-source GIS enterprise platform for local governments.
First deployment: **Town of Greeneville, Tennessee**.

## Repository Structure

| Folder | Contents |
|--------|----------|
| `db/` | PostgreSQL/PostGIS migrations, views, functions, seeds |
| `etl/` | Town GIS load and promote scripts, plus the Python package skeleton |
| `api/` | Backend API — Hono on Node.js LTS (TypeScript) |
| `web/` | Frontend — SvelteKit + TypeScript + OpenLayers |
| `deployments/` | Deployment-specific configuration (per municipality) |
| `docs/` | Architecture documents, design decisions, data inventory |

## Tech Stack

| Layer | Technology |
|---|---|
| Database | PostgreSQL 17 + PostGIS 3.7 |
| GIS services | pg_tileserv + pg_featureserv |
| ETL | Python (cleaners, pipelines, validators) |
| API | Hono on Node.js LTS (TypeScript) |
| Frontend | SvelteKit + TypeScript + OpenLayers |
| Reverse proxy | NGINX (planned) |
| Containerization | Docker (planned) |

## Quick Start

See `docs/architecture/tog_gis_inventory.md` for the phase 1 data inventory.

See `db/SCHEMA_NAMES.md` for the five lifecycle schemas (`staging`, `operational`, `ref`, `archive`, `web`).

## Development Status

Phase 1 (data inventory) is complete. The live schema is five lifecycle schemas in `db/migrations/001` to `011`. The old 23-schema files are in `docs/archive/23-schema/`. Dated run reports are in `docs/reports/`. Frontend and API scaffolding are placeholders.

Initial deployment target: internal read-only map viewer.
