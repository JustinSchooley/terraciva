# TerraCiv — Project Charter

Historical (March 2026). The core/ folder was never built; the live layout is db/, etl/, api/, web/.

## Vision

**TerraCiv** is a reusable GIS database framework for municipal governments, developed against a specific town implementation but architected so the core system applies to any small-to-mid-size municipality. Town-specific features are layered on top, never baked into the core.

## Architecture Decision: Single Repo, Clear Boundaries

**Decision:** One repository (`terraciv`) with strict internal separation between `core/` and `deployments/`.

**Rationale:** Splitting into separate framework + implementation repos before having a working system leads to premature abstraction. Instead, we build for one real town, maintain discipline about what's generic vs. specific, and split later when a second deployment reveals the true boundary.

**The Rule:** Nothing in `core/` references any specific municipality. Nothing in `deployments/[town]/` is needed by the core. When this rule is violated, refactor immediately.

---

## Tech Stack

| Component        | Choice                        | Rationale                                           |
|------------------|-------------------------------|-----------------------------------------------------|
| Database         | PostgreSQL 17 + PostGIS 3.7   | Industry standard for spatial data                  |
| File Formats     | GeoPackage (primary), Shapefile (legacy compat) | OGC standard, single-file, SQLite-based  |
| ETL Language     | Python 3.12+                  | Best GIS library ecosystem                          |
| ETL Libraries    | geopandas, fiona, shapely, pyproj | Standard spatial Python stack                  |
| Working CRS      | EPSG:6576 (NAD83(2011) / Tennessee State Plane) | State plane for Tennessee projects  |
| Storage CRS      | EPSG:6576 (NAD83(2011) / Tennessee State Plane) | Stored in the working CRS; web views can transform to 4326 |
| Version Control  | Git + GitHub                  | Code, schema, docs, configs                         |
| File Storage     | OneDrive                      | Reference library, raw data, large files            |

> **CRS Note:** Adjust the working CRS per deployment. The config system handles this — see `deployments/[town]/config.yaml`.

---

## Naming Conventions

| Context              | Format                     | Example                          |
|----------------------|----------------------------|----------------------------------|
| Display / branding   | TerraCiv                   | "Built with TerraCiv"            |
| Repository           | terraciv                   | github.com/user/terraciv         |
| Database name        | tog_gis                    | tog_gis                          |
| OneDrive root        | TerraCiv                   | OneDrive\TerraCiv                |
| Python package       | terraciv                   | from terraciv.etl import ...     |

---

## What's Core vs. What's Town-Specific

### Core (reusable across all municipalities)

- Database schema for parcels, boundaries, zoning, utilities, flood zones, addresses, roads
- Configuration table system (CRS, parcel ID format, zoning code definitions)
- ETL pipeline framework (ingest → clean → validate → load pattern)
- Data source registry templates (federal sources are the same everywhere)
- Geometry validation and cleaning utilities
- Export tooling (GeoPackage, Shapefile, GeoJSON generation)
- Documentation templates

### Town-Specific (lives in `deployments/[town]/`)

- Actual config values (which CRS, local parcel ID regex, zoning code mapping)
- Local data source URLs and access notes
- Custom fields or tables unique to that municipality's needs
- Any local ordinance or regulatory mapping
- Town-specific ETL overrides (e.g., "their parcel shapefile has columns named differently")

### The Gray Zone (starts specific, may become core)

- Custom reporting queries
- Integration with specific external systems (county assessor, state DOT)
- Specialized layers (historic districts, overlay zones)

These start in `deployments/` and get promoted to `core/` with a config flag if a second town needs the same thing.

---

## Phases

### Phase 1 — Data Source Inventory & Documentation
**Goal:** Catalog every available data source at each level of government.
**Deliverable:** Completed data source registry with URLs, formats, update frequencies, and access notes.
**Scope:** Federal → State (TN) → Regional (TPO/MPO) → Local

### Phase 2 — Schema Design
**Goal:** Design the PostgreSQL + PostGIS schema for the TerraCiv core framework.
**Deliverable:** Versioned SQL migration files and a schema design document.
**Approach:** Use database design references and PostGIS documentation to inform decisions. Design config tables first, then entity tables.

### Phase 3 — First ETL Pipeline (Parcels)
**Goal:** Build the complete ingest-clean-validate-load pipeline for parcel data.
**Deliverable:** Working Python pipeline that loads parcel shapefiles into PostGIS.
**Why parcels first:** They're the backbone — almost everything else joins to parcels.

### Phase 4 — Additional Layers
**Goal:** Repeat Phase 3 for boundaries, zoning, flood zones, utilities, roads, addresses.
**Deliverable:** One pipeline per layer, following the patterns established in Phase 3.

### Phase 5 — Documentation & Packaging
**Goal:** Document everything for reuse and create deployment tooling.
**Deliverable:** README, setup scripts, deployment guide, and a template for new municipalities.

---

## Reference Materials Strategy

### How We Use Manuals and Documentation

Reference materials serve two purposes:
1. **Schema design guidance** — database design books, PostGIS docs, OGC specs inform how we structure tables and relationships
2. **ETL pattern guidance** — Python GIS library docs, data cleaning references inform how we build pipelines

### Curation Rules

- Never upload whole books as Claude context. Extract the 10-20 pages that directly apply.
- For each reference, maintain a `[reference]-key-sections.md` summary noting what's included and why.
- Organize extracts by phase — schema design references for Phase 2, ETL references for Phase 3.
- Use Claude to help identify the most relevant sections from larger documents.

### Priority References

| Reference                          | Used For            | Key Sections to Extract               |
|------------------------------------|---------------------|---------------------------------------|
| PostGIS documentation              | Schema design       | Geometry types, spatial indexing, CRS  |
| PostgreSQL docs                    | Schema design       | Partitioning, constraints, triggers    |
| OGC Simple Features spec           | Schema design       | Geometry model, SRS definitions        |
| State GIS data standards (TN)      | Schema + data       | Required fields, naming conventions    |
| geopandas documentation            | ETL development     | I/O, spatial operations, CRS handling  |
| Fiona/Shapely docs                 | ETL development     | File reading, geometry operations      |
| Data-Intensive Applications (DDIA) | Architecture        | Schema evolution, batch processing     |

---

## Success Criteria

- [ ] A second municipality can be deployed by creating only a new `deployments/[town]/` folder and config
- [ ] All core schema migrations run without referencing any specific town
- [ ] ETL pipelines accept a config file that makes them work for different data formats
- [ ] Every data source is documented with enough detail that someone else could find and download the data
- [ ] The system handles the common municipal GIS layers: parcels, boundaries, zoning, flood zones, utilities, roads, addresses
