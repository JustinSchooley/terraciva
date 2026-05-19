# Local Government Information Model (LGIM)
## Design & Infrastructure Reference for PostGIS Migration

> **Purpose:** This document maps out the schema design, feature datasets, and infrastructure
> patterns of ESRI's Local Government Information Model (LGIM) as a reference for migrating
> to an open-source PostGIS database for local government GIS use.

---

## 1. What Is the LGIM?

The **Local Government Information Model (LGIM)** is a harmonized GIS data schema developed
by Esri that provides a standardized architecture for managing city and county geographic data.
It is organized around the concept of **"harmonization"** — meaning all departments share a
single authoritative source for common datasets (e.g., parcels, addresses, streets) rather than
each maintaining redundant copies.

### Core Design Philosophy
- **One authoritative source** per dataset (e.g., Land Records owns parcels; others reference it)
- **Cross-department integration** without duplication
- **Scalable and customizable** — designed as a starting point, not a rigid standard
- **Operational data for one department = base data for another**

---

## 2. High-Level Schema Architecture

The LGIM is organized into **Feature Datasets** (logical groupings of related feature classes).
Each dataset maps to a functional domain within local government.

```
LocalGovernment.gdb
├── LandRecords            ← Parcels, ownership, legal boundaries
├── Base                   ← Streets, addresses, boundaries (shared base data)
├── Structure              ← Buildings, facilities
├── CitizenService         ← Service requests, permits
├── PublicSafety           ← Fire, police, emergency management
├── Environment            ← Floodplains, soils, natural features
├── Transportation         ← Roads, signs, signals
├── UtilitiesAndCommunication ← Utilities (formerly included water/sewer)
└── ParksAndRecreation     ← Parks, trails, recreation assets
```

---

## 3. Key Feature Datasets and Their Contents

### 3.1 LandRecords (Core Dataset)
The most foundational dataset. Drives parcel-based operations.

| Feature Class / Table | Geometry | Description |
|---|---|---|
| `TaxParcel` | Polygon | Tax parcels — primary land unit |
| `TaxParcelCondo` | Table | Condominium units (related to TaxParcel) |
| `ParcelLine` | Polyline | Parcel boundary lines |
| `ControlPoint` | Point | Survey control points |
| `PLSSFirstDivision` | Polygon | Township/Range |
| `PLSSSecondDivision` | Polygon | Section |
| `PLSSTownship` | Polygon | Township boundary |

**Key Parcel Attributes:**
- `PARCELID` — Unique parcel identifier (APN / PIN)
- `OWNERNME1`, `OWNERNME2` — Owner names
- `SITEADDRESS` — Site address
- `LEGALDESC` — Legal description
- `LOTSIZE` — Lot area
- `TAXYEAR`, `IMPROVVAL`, `LANDVAL` — Assessment data
- `RECAREANO` — Record area
- `SHAPE_Area`, `SHAPE_Length` — Geometry fields

---

### 3.2 Base (Shared Reference Data)
Used as base data by all other departments.

| Feature Class | Geometry | Description |
|---|---|---|
| `SiteAddress` | Point | Address points (authoritative) |
| `StreetCenterline` | Polyline | Road centerlines |
| `Boundary` | Polygon | Municipal/jurisdictional boundaries |
| `ZipCode` | Polygon | ZIP code boundaries |
| `Neighborhood` | Polygon | Neighborhood boundaries |
| `Ward` | Polygon | Voting ward boundaries |
| `VotingPrecinct` | Polygon | Voting precincts |

**Key Address Attributes (`SiteAddress`):**
- `ADDRNUM` — Address number
- `ADDRNUMSUF` — Address number suffix
- `PREFIX` — Street prefix direction
- `STREETNAME` — Street name
- `STREETTYPE` — Street type (St, Ave, Blvd)
- `SUFFIX` — Post-directional suffix
- `UNIT` — Unit/suite number
- `CITY`, `STATE`, `ZIP`
- `PARCELID` — Foreign key to TaxParcel

---

### 3.3 Structure
| Feature Class | Geometry | Description |
|---|---|---|
| `BuildingFootprint` | Polygon | Building outlines |
| `BuildingInterior` | Polygon | Interior floor space |
| `BuildingFloor` | Table | Floor levels |

---

### 3.4 CitizenService
| Feature Class | Geometry | Description |
|---|---|---|
| `ServiceRequest` | Point | Citizen-submitted service requests |
| `Permit` | Point | Building/activity permits |

---

### 3.5 PublicSafety
| Feature Class | Geometry | Description |
|---|---|---|
| `EmergencyFacility` | Point | Fire stations, police stations |
| `HydrantPoint` | Point | Fire hydrants |
| `ResponseZone` | Polygon | Emergency response zones |

---

## 4. Domain Model (Coded Values)

The LGIM uses **attribute domains** to constrain field values — equivalent to lookup tables
or CHECK constraints in PostGIS/PostgreSQL.

### Example Domains and Their PostGIS Equivalents

| LGIM Domain | Field Example | PostGIS Implementation |
|---|---|---|
| `lrParcelType` | Parcel classification | Lookup table or ENUM type |
| `esriStreetType` | Street suffix (St, Ave) | Lookup/reference table |
| `esriDirection` | Street direction (N, S, E, W) | CHECK constraint or lookup |
| `esriAddressUnitType` | Unit type (Apt, Ste) | Reference table |
| `esriSiteAddressStatus` | Address status (Active, Retired) | ENUM or CHECK |

---

## 5. Relationship Classes

The LGIM uses **relationship classes** to link tables — equivalent to foreign keys and
JOIN relationships in PostgreSQL.

| Relationship | From Table | To Table | Type |
|---|---|---|---|
| Parcel → Address | `TaxParcel` | `SiteAddress` | One-to-Many |
| Parcel → Condo | `TaxParcel` | `TaxParcelCondo` | One-to-Many |
| Address → Street | `SiteAddress` | `StreetCenterline` | Many-to-One |
| Building → Address | `BuildingFootprint` | `SiteAddress` | Many-to-One |
| ServiceRequest → Parcel | `ServiceRequest` | `TaxParcel` | Many-to-One |

---

## 6. Translating LGIM to PostGIS Schema

### Schema Organization Strategy

Map each LGIM **Feature Dataset** → a PostgreSQL **schema**:

```sql
-- Create schemas mirroring LGIM feature datasets
CREATE SCHEMA land_records;
CREATE SCHEMA base_data;
CREATE SCHEMA structure;
CREATE SCHEMA citizen_service;
CREATE SCHEMA public_safety;
CREATE SCHEMA transportation;
CREATE SCHEMA environment;
CREATE SCHEMA parks;
```

---

### Core Table Examples in PostGIS

**Tax Parcel Table:**
```sql
CREATE TABLE land_records.tax_parcel (
    gid          SERIAL PRIMARY KEY,
    parcel_id    VARCHAR(30) UNIQUE NOT NULL,   -- APN / PIN
    owner_name1  VARCHAR(100),
    owner_name2  VARCHAR(100),
    site_address VARCHAR(200),
    legal_desc   TEXT,
    lot_size     NUMERIC(14,4),
    land_val     NUMERIC(14,2),
    improv_val   NUMERIC(14,2),
    tax_year     SMALLINT,
    parcel_type  VARCHAR(20) REFERENCES land_records.parcel_type_lkp(code),
    created_dt   TIMESTAMP DEFAULT now(),
    updated_dt   TIMESTAMP DEFAULT now(),
    geom         GEOMETRY(MULTIPOLYGON, 4326)
);
CREATE INDEX idx_tax_parcel_geom ON land_records.tax_parcel USING GIST(geom);
CREATE INDEX idx_tax_parcel_id   ON land_records.tax_parcel(parcel_id);
```

**Site Address Table:**
```sql
CREATE TABLE base_data.site_address (
    gid          SERIAL PRIMARY KEY,
    address_id   VARCHAR(30) UNIQUE NOT NULL,
    addr_num     INTEGER,
    addr_num_suf VARCHAR(10),
    prefix_dir   VARCHAR(4),
    street_name  VARCHAR(100),
    street_type  VARCHAR(10),
    suffix_dir   VARCHAR(4),
    unit_type    VARCHAR(10),
    unit_num     VARCHAR(20),
    city         VARCHAR(60),
    state        CHAR(2) DEFAULT 'TN',
    zip          VARCHAR(10),
    parcel_id    VARCHAR(30) REFERENCES land_records.tax_parcel(parcel_id),
    status       VARCHAR(20) DEFAULT 'Active',
    full_address VARCHAR(250) GENERATED ALWAYS AS (
                   TRIM(CONCAT_WS(' ',
                     addr_num::text, addr_num_suf, prefix_dir,
                     street_name, street_type, suffix_dir,
                     NULLIF(CONCAT_WS(' ', unit_type, unit_num), '')
                   ))
                 ) STORED,
    geom         GEOMETRY(POINT, 4326)
);
CREATE INDEX idx_site_address_geom     ON base_data.site_address USING GIST(geom);
CREATE INDEX idx_site_address_parcel   ON base_data.site_address(parcel_id);
```

**Street Centerline Table:**
```sql
CREATE TABLE base_data.street_centerline (
    gid          SERIAL PRIMARY KEY,
    street_id    VARCHAR(30) UNIQUE NOT NULL,
    prefix_dir   VARCHAR(4),
    street_name  VARCHAR(100) NOT NULL,
    street_type  VARCHAR(10),
    suffix_dir   VARCHAR(4),
    l_add_from   INTEGER,
    l_add_to     INTEGER,
    r_add_from   INTEGER,
    r_add_to     INTEGER,
    city_l       VARCHAR(60),
    city_r       VARCHAR(60),
    zip_l        VARCHAR(10),
    zip_r        VARCHAR(10),
    road_class   VARCHAR(20),
    one_way      VARCHAR(5),
    speed_limit  SMALLINT,
    geom         GEOMETRY(MULTILINESTRING, 4326)
);
CREATE INDEX idx_street_geom ON base_data.street_centerline USING GIST(geom);
```

---

### Lookup Table Pattern (Replacing LGIM Domains)

```sql
-- Generic lookup table pattern
CREATE TABLE land_records.parcel_type_lkp (
    code        VARCHAR(20) PRIMARY KEY,
    description VARCHAR(100),
    active      BOOLEAN DEFAULT true
);

INSERT INTO land_records.parcel_type_lkp VALUES
    ('RESSFAM',  'Residential Single Family', true),
    ('RESMULTI', 'Residential Multi-Family',  true),
    ('COMM',     'Commercial',                true),
    ('INDUST',   'Industrial',                true),
    ('AGRIC',    'Agricultural',              true),
    ('EXEMPT',   'Tax Exempt',                true),
    ('ROW',      'Right of Way',              true),
    ('VACANT',   'Vacant Land',               true);
```

---

## 7. Spatial Reference System

The LGIM uses **WKID 4326** (WGS84) for web services and **state plane** coordinates for
precision land records work. For a Tennessee local government:

```sql
-- Tennessee State Plane East (EPSG:2274) for high-precision work
-- WGS84 (EPSG:4326) for web maps and services

-- Store in state plane, serve in WGS84 via view:
CREATE VIEW base_data.site_address_web AS
SELECT gid, address_id, full_address,
       ST_Transform(geom, 4326) AS geom
FROM base_data.site_address;
```

---

## 8. Recommended Books & Resources

### Primary Book Reference
- **"GIS and Land Records: The ArcGIS Parcel Fabric"**
  - Author: Nancy Von Meyer
  - ISBN-13: 978-1589480773
  - Publisher: Esri Press
  - *This is the definitive reference for the LGIM parcel data structure*

### Additional Esri Press Books
- **"Designing Geodatabases for Transportation"** — Arctur & Zeiler
  - Covers network dataset design patterns applicable to streets/transportation
- **"Designing Geodatabases: Case Studies in GIS Data Modeling"** — Arctur & Zeiler (ISBN: 978-1589480216)
  - Foundational geodatabase design patterns translatable to PostGIS
- **"The ArcGIS Book"** — Esri Press
  - Overview of ArcGIS Solutions including local government patterns

### Online Documentation
- LGIM Data Dictionary: https://desktop.arcgis.com/en/arcmap/latest/manage-data/editing-parcels/lgimdatadictionary.htm
- ESRI Migration Guide: https://support.esri.com/en-us/knowledge-base/how-to-migrate-data-to-the-local-government-information-000013643
- ArcGIS Solutions for Local Government: https://solutions.arcgis.com/local-government/

### PostGIS / Open Source References
- **"PostGIS in Action, 3rd Edition"** — Regina Obe & Leo Hsu (Manning Publications)
  - Best practical reference for PostGIS schema design and spatial queries
- **"Learning PostGIS"** — Mathew Forrest (YouTube + book)
- PostGIS Official Documentation: https://postgis.net/docs/

---

## 9. Migration Checklist

Use this checklist when migrating existing data into a PostGIS LGIM-inspired schema:

- [ ] Inventory all existing datasets and identify LGIM equivalent feature class
- [ ] Map existing fields to LGIM standard field names
- [ ] Identify which department "owns" each authoritative dataset
- [ ] Define lookup tables for all coded/domain fields
- [ ] Establish primary key strategy (retain existing IDs or generate new ones)
- [ ] Validate and reproject geometries to target SRID
- [ ] Migrate one dataset/department at a time
- [ ] Create spatial indexes on all geometry columns
- [ ] Create foreign key relationships between tables
- [ ] Set up views for common cross-schema joins
- [ ] Document deviations from the standard LGIM schema

---

*Document prepared as a PostGIS migration reference based on ESRI's Local Government Information Model.*
*Reference: Nancy Von Meyer, "GIS and Land Records" (Esri Press, ISBN 978-1589480773)*
