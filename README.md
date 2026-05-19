# TerraCiv

A reusable, open-source GIS enterprise platform for local governments.
First deployment: **Town of Greeneville, Tennessee**.

## Repository Structure

| Folder | Contents |
|--------|----------|
| `db/` | PostgreSQL/PostGIS migrations, views, functions, seeds |
| `etl/` | Python ETL package — data cleaning, transformation, loading |
| `api/` | Backend API — Hono on Node.js LTS (TypeScript) |
| `web/` | Frontend — SvelteKit + TypeScript + OpenLayers |
| `deployments/` | Deployment-specific configuration (per municipality) |
| `docs/` | Architecture documents, design decisions, data inventory |

## Tech Stack

| Layer | Technology |
|---|---|
| Database | PostgreSQL 16 + PostGIS 3.4 |
| GIS services | pg_tileserv + pg_featureserv |
| ETL | Python (cleaners, pipelines, validators) |
| API | Hono on Node.js LTS (TypeScript) |
| Frontend | SvelteKit + TypeScript + OpenLayers |
| Reverse proxy | NGINX (planned) |
| Containerization | Docker (planned) |

## Quick Start

See `docs/architecture/TerraCiv_Software_Manager_Status_Report.md` for current project status.

See `docs/architecture/TerraCiv_Software_Stack_Report.md` for the confirmed tech stack.

See `db/SCHEMA_NAMES.md` for the canonical 21-schema registry.

## Development Status

Phase 1 (data inventory) and Phase 2 (schema architecture) are complete.
DDL migrations 002–024 are in progress. Frontend and API scaffolding are placeholders.

Initial deployment target: internal read-only map viewer.
