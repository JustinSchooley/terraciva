-- 009_roles_catalog_lookups.sql
-- Group roles, a QGIS login, catalog columns, the lookup port, and a feature_count refresh.
-- One transaction. Safe to re-run. The QGIS password is not stored in this file.
-- Does not edit migrations 001-004 and does not drop extensions.
-- The archived 002_ref_lookups.sql stays untouched and must not be run against tog_gis.
-- That file has 26 code lists plus coordinate_systems, organizations, and municipalities.

BEGIN;

SET LOCAL lock_timeout = '120s';

DO $roles$
BEGIN
    IF NOT EXISTS (SELECT 1 FROM pg_roles WHERE rolname = 'gis_read') THEN
        CREATE ROLE gis_read NOLOGIN;
    ELSE
        ALTER ROLE gis_read NOLOGIN;
    END IF;
    IF NOT EXISTS (SELECT 1 FROM pg_roles WHERE rolname = 'gis_editor') THEN
        CREATE ROLE gis_editor NOLOGIN;
    ELSE
        ALTER ROLE gis_editor NOLOGIN;
    END IF;
    IF NOT EXISTS (SELECT 1 FROM pg_roles WHERE rolname = 'gis_etl') THEN
        CREATE ROLE gis_etl NOLOGIN;
    ELSE
        ALTER ROLE gis_etl NOLOGIN;
    END IF;
    IF NOT EXISTS (SELECT 1 FROM pg_roles WHERE rolname = 'gis_admin') THEN
        CREATE ROLE gis_admin NOLOGIN;
    ELSE
        ALTER ROLE gis_admin NOLOGIN;
    END IF;
    IF NOT EXISTS (SELECT 1 FROM pg_roles WHERE rolname = 'qgis_read') THEN
        CREATE ROLE qgis_read LOGIN IN ROLE gis_read;
    ELSE
        ALTER ROLE qgis_read LOGIN;
    END IF;
END
$roles$;

GRANT gis_read TO qgis_read;

REVOKE ALL ON SCHEMA public FROM gis_read;
REVOKE ALL ON SCHEMA staging FROM gis_read;
REVOKE ALL ON SCHEMA operational FROM gis_read;
REVOKE ALL ON SCHEMA ref FROM gis_read;
REVOKE ALL ON SCHEMA archive FROM gis_read;
REVOKE ALL ON SCHEMA web FROM gis_read;
GRANT USAGE ON SCHEMA operational, ref, archive, web TO gis_read;
GRANT SELECT ON ALL TABLES IN SCHEMA operational, ref, archive, web TO gis_read;
GRANT SELECT ON ALL SEQUENCES IN SCHEMA operational, ref, archive, web TO gis_read;

ALTER DEFAULT PRIVILEGES IN SCHEMA operational GRANT SELECT ON TABLES TO gis_read;
ALTER DEFAULT PRIVILEGES IN SCHEMA ref GRANT SELECT ON TABLES TO gis_read;
ALTER DEFAULT PRIVILEGES IN SCHEMA archive GRANT SELECT ON TABLES TO gis_read;
ALTER DEFAULT PRIVILEGES IN SCHEMA web GRANT SELECT ON TABLES TO gis_read;

ALTER TABLE ref.layer_catalog
    ADD COLUMN IF NOT EXISTS is_published boolean NOT NULL DEFAULT false,
    ADD COLUMN IF NOT EXISTS web_view_name text,
    ADD COLUMN IF NOT EXISTS departments text[],
    ADD COLUMN IF NOT EXISTS is_authoritative boolean NOT NULL DEFAULT false;

-- -----------------------------------------------------------------------------
-- Entity registries
-- -----------------------------------------------------------------------------

CREATE TABLE IF NOT EXISTS ref.organizations (
    org_code   TEXT PRIMARY KEY,
    org_name   TEXT NOT NULL,
    org_kind   TEXT,
    active     BOOLEAN NOT NULL DEFAULT true
);

CREATE TABLE IF NOT EXISTS ref.municipalities (
    municipality_code TEXT PRIMARY KEY,
    name              TEXT NOT NULL,
    fips_state        CHAR(2) NOT NULL DEFAULT '47',
    fips_place        TEXT,
    active            BOOLEAN NOT NULL DEFAULT true
);

CREATE TABLE IF NOT EXISTS ref.coordinate_systems (
    crs_alias   TEXT PRIMARY KEY,
    srid        INTEGER NOT NULL,
    description TEXT NOT NULL,
    active      BOOLEAN NOT NULL DEFAULT true
);

-- -----------------------------------------------------------------------------
-- Lookup tables (code / description / active)
-- -----------------------------------------------------------------------------

CREATE TABLE IF NOT EXISTS ref.street_types (
    code        TEXT PRIMARY KEY,
    description TEXT NOT NULL,
    active      BOOLEAN NOT NULL DEFAULT true
);

CREATE TABLE IF NOT EXISTS ref.street_directions (
    code        TEXT PRIMARY KEY,
    description TEXT NOT NULL,
    active      BOOLEAN NOT NULL DEFAULT true
);

CREATE TABLE IF NOT EXISTS ref.road_class (
    code        TEXT PRIMARY KEY,
    description TEXT NOT NULL,
    active      BOOLEAN NOT NULL DEFAULT true
);

CREATE TABLE IF NOT EXISTS ref.pipe_materials (
    code        TEXT PRIMARY KEY,
    description TEXT NOT NULL,
    active      BOOLEAN NOT NULL DEFAULT true
);

CREATE TABLE IF NOT EXISTS ref.zoning_codes (
    code        TEXT PRIMARY KEY,
    description TEXT NOT NULL,
    active      BOOLEAN NOT NULL DEFAULT true
);

CREATE TABLE IF NOT EXISTS ref.overlay_types (
    code        TEXT PRIMARY KEY,
    description TEXT NOT NULL,
    active      BOOLEAN NOT NULL DEFAULT true
);

CREATE TABLE IF NOT EXISTS ref.flood_zones (
    code        TEXT PRIMARY KEY,
    description TEXT NOT NULL,
    active      BOOLEAN NOT NULL DEFAULT true
);

CREATE TABLE IF NOT EXISTS ref.parcel_class (
    code        TEXT PRIMARY KEY,
    description TEXT NOT NULL,
    active      BOOLEAN NOT NULL DEFAULT true
);

CREATE TABLE IF NOT EXISTS ref.unit_types (
    code        TEXT PRIMARY KEY,
    description TEXT NOT NULL,
    active      BOOLEAN NOT NULL DEFAULT true
);

CREATE TABLE IF NOT EXISTS ref.feature_status (
    code        TEXT PRIMARY KEY,
    description TEXT NOT NULL,
    active      BOOLEAN NOT NULL DEFAULT true
);

CREATE TABLE IF NOT EXISTS ref.boundary_types (
    code        TEXT PRIMARY KEY,
    description TEXT NOT NULL,
    active      BOOLEAN NOT NULL DEFAULT true
);

CREATE TABLE IF NOT EXISTS ref.district_types (
    code        TEXT PRIMARY KEY,
    description TEXT NOT NULL,
    active      BOOLEAN NOT NULL DEFAULT true
);

CREATE TABLE IF NOT EXISTS ref.facility_types (
    code        TEXT PRIMARY KEY,
    description TEXT NOT NULL,
    active      BOOLEAN NOT NULL DEFAULT true
);

CREATE TABLE IF NOT EXISTS ref.facility_area_types (
    code        TEXT PRIMARY KEY,
    description TEXT NOT NULL,
    active      BOOLEAN NOT NULL DEFAULT true
);

CREATE TABLE IF NOT EXISTS ref.staffing_types (
    code        TEXT PRIMARY KEY,
    description TEXT NOT NULL,
    active      BOOLEAN NOT NULL DEFAULT true
);

CREATE TABLE IF NOT EXISTS ref.pipe_conditions (
    code        TEXT PRIMARY KEY,
    description TEXT NOT NULL,
    active      BOOLEAN NOT NULL DEFAULT true
);

CREATE TABLE IF NOT EXISTS ref.ownership_types (
    code        TEXT PRIMARY KEY,
    description TEXT NOT NULL,
    active      BOOLEAN NOT NULL DEFAULT true
);

CREATE TABLE IF NOT EXISTS ref.land_use_codes (
    code        TEXT PRIMARY KEY,
    description TEXT NOT NULL,
    active      BOOLEAN NOT NULL DEFAULT true
);

CREATE TABLE IF NOT EXISTS ref.school_types (
    code        TEXT PRIMARY KEY,
    description TEXT NOT NULL,
    active      BOOLEAN NOT NULL DEFAULT true
);

CREATE TABLE IF NOT EXISTS ref.airport_surface_types (
    code        TEXT PRIMARY KEY,
    description TEXT NOT NULL,
    active      BOOLEAN NOT NULL DEFAULT true
);

CREATE TABLE IF NOT EXISTS ref.waste_cell_status (
    code        TEXT PRIMARY KEY,
    description TEXT NOT NULL,
    active      BOOLEAN NOT NULL DEFAULT true
);

CREATE TABLE IF NOT EXISTS ref.hydrant_types (
    code        TEXT PRIMARY KEY,
    description TEXT NOT NULL,
    active      BOOLEAN NOT NULL DEFAULT true
);

CREATE TABLE IF NOT EXISTS ref.valve_types (
    code        TEXT PRIMARY KEY,
    description TEXT NOT NULL,
    active      BOOLEAN NOT NULL DEFAULT true
);

CREATE TABLE IF NOT EXISTS ref.structure_types (
    code        TEXT PRIMARY KEY,
    description TEXT NOT NULL,
    active      BOOLEAN NOT NULL DEFAULT true
);

CREATE TABLE IF NOT EXISTS ref.signal_types (
    code        TEXT PRIMARY KEY,
    description TEXT NOT NULL,
    active      BOOLEAN NOT NULL DEFAULT true
);

CREATE TABLE IF NOT EXISTS ref.material_types (
    code        TEXT PRIMARY KEY,
    description TEXT NOT NULL,
    active      BOOLEAN NOT NULL DEFAULT true
);

-- -----------------------------------------------------------------------------
-- Seed: organizations (authoritative sources for Greeneville deployment)
-- -----------------------------------------------------------------------------

INSERT INTO ref.organizations (org_code, org_name, org_kind, active) VALUES
    ('TOG', 'Town of Greeneville', 'MUNICIPAL', true),
    ('GWC', 'Greeneville Water Commission', 'UTILITY', true),
    ('GEA', 'Greeneville Electric System', 'UTILITY', true),
    ('GFD', 'Greeneville Fire Department', 'MUNICIPAL', true),
    ('GPD', 'Greeneville Police Department', 'MUNICIPAL', true),
    ('GREENE_COUNTY', 'Greene County Government', 'COUNTY', true),
    ('USCB', 'U.S. Census Bureau', 'FEDERAL', true),
    ('FEMA', 'Federal Emergency Management Agency', 'FEDERAL', true),
    ('TDEC', 'Tennessee Department of Environment and Conservation', 'STATE', true),
    ('USFS', 'U.S. Forest Service', 'FEDERAL', true),
    ('USGS', 'U.S. Geological Survey', 'FEDERAL', true),
    ('USFWS', 'U.S. Fish and Wildlife Service', 'FEDERAL', true),
    ('EPA', 'U.S. Environmental Protection Agency', 'FEDERAL', true),
    ('NRCS', 'Natural Resources Conservation Service', 'FEDERAL', true),
    ('FAA', 'Federal Aviation Administration', 'FEDERAL', true),
    ('UNKNOWN', 'Unknown / to be classified', NULL, true)
ON CONFLICT (org_code) DO NOTHING;

-- -----------------------------------------------------------------------------
-- Seed: municipalities (address / boundary context)
-- -----------------------------------------------------------------------------

INSERT INTO ref.municipalities (municipality_code, name, fips_state, fips_place, active) VALUES
    ('GREENEVILLE_TN', 'Greeneville', '47', '31280', true),
    ('BAILEYTON_TN', 'Baileyton', '47', NULL, true),
    ('MOSHEIM_TN', 'Mosheim', '47', NULL, true),
    ('TUSCULUM_TN', 'Tusculum', '47', NULL, true),
    ('GREENE_COUNTY_TN', 'Greene County', '47', '059', true)
ON CONFLICT (municipality_code) DO NOTHING;

-- -----------------------------------------------------------------------------
-- Seed: coordinate systems (align with core/SCHEMA_NAMES.md aliases)
-- -----------------------------------------------------------------------------

INSERT INTO ref.coordinate_systems (crs_alias, srid, description, active) VALUES
    ('STORAGE', 6576, 'NAD83(2011) / Tennessee State Plane — database storage CRS', true),
    ('WEB', 4326, 'WGS 84 — API / web views (via ST_Transform from storage)', true),
    ('SOURCE_GWC', 8778, 'GWC source CRS — reproject to STORAGE (6576) during ETL', true),
    ('SOURCE_GEA_3857', 3857, 'GEA poles / web tiles in Web Mercator — reproject to STORAGE in ETL', true),
    ('SOURCE_OLD', 2274, 'Legacy NAD83 / Tennessee State Plane (feet) — historical datasets only', true)
ON CONFLICT (crs_alias) DO NOTHING;

-- -----------------------------------------------------------------------------
-- Seed: lookups (minimal starter rows; expand during ETL / domain review)
-- -----------------------------------------------------------------------------

INSERT INTO ref.street_types (code, description, active) VALUES
    ('ST', 'Street', true),
    ('AVE', 'Avenue', true),
    ('RD', 'Road', true),
    ('DR', 'Drive', true),
    ('LN', 'Lane', true),
    ('CT', 'Court', true),
    ('BLVD', 'Boulevard', true),
    ('HWY', 'Highway', true),
    ('PKWY', 'Parkway', true),
    ('PL', 'Place', true)
ON CONFLICT (code) DO NOTHING;

INSERT INTO ref.street_directions (code, description, active) VALUES
    ('N', 'North', true),
    ('S', 'South', true),
    ('E', 'East', true),
    ('W', 'West', true),
    ('NE', 'Northeast', true),
    ('NW', 'Northwest', true),
    ('SE', 'Southeast', true),
    ('SW', 'Southwest', true)
ON CONFLICT (code) DO NOTHING;

INSERT INTO ref.road_class (code, description, active) VALUES
    ('LOCAL', 'Local street', true),
    ('COLLECTOR', 'Collector', true),
    ('ARTERIAL', 'Arterial', true),
    ('HIGHWAY', 'Highway', true),
    ('INTERSTATE', 'Interstate', true)
ON CONFLICT (code) DO NOTHING;

INSERT INTO ref.pipe_materials (code, description, active) VALUES
    ('PVC', 'Polyvinyl chloride', true),
    ('DI', 'Ductile iron', true),
    ('CI', 'Cast iron', true),
    ('AC', 'Asbestos cement', true),
    ('CL', 'Clay', true),
    ('HDPE', 'High-density polyethylene', true),
    ('VCP', 'Vitrified clay pipe', true),
    ('CONC', 'Concrete', true),
    ('UNKNOWN', 'Unknown material', true)
ON CONFLICT (code) DO NOTHING;

INSERT INTO ref.zoning_codes (code, description, active) VALUES
    ('R1', 'Residential — placeholder; replace with adopted Greeneville codes', true),
    ('R2', 'Residential — placeholder', true),
    ('C1', 'Commercial — placeholder', true),
    ('I1', 'Industrial — placeholder', true)
ON CONFLICT (code) DO NOTHING;

INSERT INTO ref.overlay_types (code, description, active) VALUES
    ('GATEWAY', 'Gateway overlay', true),
    ('AIRPORT', 'Airport overlay', true),
    ('HISTORIC', 'Historic overlay', true),
    ('FLOOD', 'Flood-related overlay', true),
    ('CORRIDOR', 'Corridor overlay', true)
ON CONFLICT (code) DO NOTHING;

INSERT INTO ref.flood_zones (code, description, active) VALUES
    ('AE', 'AE — base flood elevation determined', true),
    ('X', 'X — minimal flood hazard', true),
    ('AH', 'AH — shallow ponding', true),
    ('AO', 'AO — sheet flow', true),
    ('VE', 'VE — coastal high hazard', true),
    ('X500', '0.2% annual chance flood', true),
    ('FLOODWAY', 'Regulatory floodway', true)
ON CONFLICT (code) DO NOTHING;

INSERT INTO ref.parcel_class (code, description, active) VALUES
    ('RES_SF', 'Residential single-family', true),
    ('RES_MF', 'Residential multi-family', true),
    ('COMMERCIAL', 'Commercial', true),
    ('INDUSTRIAL', 'Industrial', true),
    ('AGRICULTURAL', 'Agricultural', true),
    ('EXEMPT', 'Tax exempt', true),
    ('ROW', 'Right-of-way', true),
    ('VACANT', 'Vacant', true)
ON CONFLICT (code) DO NOTHING;

INSERT INTO ref.unit_types (code, description, active) VALUES
    ('APT', 'Apartment', true),
    ('STE', 'Suite', true),
    ('UNIT', 'Unit', true),
    ('BLDG', 'Building', true),
    ('FL', 'Floor', true),
    ('RM', 'Room', true),
    ('LOT', 'Lot', true),
    ('SPC', 'Space', true)
ON CONFLICT (code) DO NOTHING;

INSERT INTO ref.feature_status (code, description, active) VALUES
    ('ACTIVE', 'Active / in service', true),
    ('INACTIVE', 'Inactive', true),
    ('ABANDONED', 'Abandoned', true),
    ('PROPOSED', 'Proposed', true),
    ('RETIRED', 'Retired', true),
    ('DEMOLISHED', 'Demolished', true)
ON CONFLICT (code) DO NOTHING;

INSERT INTO ref.boundary_types (code, description, active) VALUES
    ('CITY_LIMITS', 'Municipal corporate limits', true),
    ('UGB', 'Urban growth boundary', true),
    ('COUNTY', 'County boundary', true),
    ('STATE', 'State boundary', true),
    ('FEDERAL', 'Federal boundary / reservation', true)
ON CONFLICT (code) DO NOTHING;

INSERT INTO ref.district_types (code, description, active) VALUES
    ('VOTING_WARD', 'Voting ward', true),
    ('PRECINCT', 'Election precinct', true),
    ('COMMISSION', 'Commission district', true),
    ('SCHOOL', 'School district', true),
    ('FIRE', 'Fire response district', true),
    ('POLICE', 'Police sector / district', true)
ON CONFLICT (code) DO NOTHING;

INSERT INTO ref.facility_types (code, description, active) VALUES
    ('FIRE_STATION', 'Fire station', true),
    ('POLICE_STATION', 'Police station', true),
    ('TOWN_HALL', 'Town hall / municipal admin', true),
    ('MAINTENANCE_YARD', 'Public works / maintenance yard', true),
    ('PARK_STRUCTURE', 'Park structure', true),
    ('PUBLIC_RESTROOM', 'Public restroom', true),
    ('MONUMENT', 'Monument / memorial', true),
    ('STREET_FURNITURE', 'Street furniture', true)
ON CONFLICT (code) DO NOTHING;

INSERT INTO ref.facility_area_types (code, description, active) VALUES
    ('PROPERTY_BOUNDARY', 'Property boundary', true),
    ('BUILDING_FOOTPRINT', 'Building footprint', true),
    ('PARKING_LOT', 'Parking lot', true),
    ('FENCED_PERIMETER', 'Fenced perimeter', true)
ON CONFLICT (code) DO NOTHING;

INSERT INTO ref.staffing_types (code, description, active) VALUES
    ('CAREER', 'Career staffing', true),
    ('VOLUNTEER', 'Volunteer staffing', true),
    ('COMBINATION', 'Combination career / volunteer', true)
ON CONFLICT (code) DO NOTHING;

INSERT INTO ref.pipe_conditions (code, description, active) VALUES
    ('GOOD', 'Good condition', true),
    ('FAIR', 'Fair condition', true),
    ('POOR', 'Poor condition', true),
    ('FAILED', 'Failed / not serviceable', true),
    ('UNKNOWN', 'Unknown condition', true)
ON CONFLICT (code) DO NOTHING;

INSERT INTO ref.ownership_types (code, description, active) VALUES
    ('TOWN', 'Town-owned', true),
    ('COUNTY', 'County-owned', true),
    ('STATE', 'State-owned', true),
    ('FEDERAL', 'Federal-owned', true),
    ('PRIVATE', 'Private', true),
    ('UTILITY', 'Utility-owned', true),
    ('UNKNOWN', 'Unknown ownership', true)
ON CONFLICT (code) DO NOTHING;

INSERT INTO ref.land_use_codes (code, description, active) VALUES
    ('LU_TBD', 'Placeholder — populate from Greene County land use source', true)
ON CONFLICT (code) DO NOTHING;

INSERT INTO ref.school_types (code, description, active) VALUES
    ('ELEMENTARY', 'Elementary', true),
    ('MIDDLE', 'Middle school', true),
    ('HIGH', 'High school', true),
    ('VOCATIONAL', 'Vocational', true),
    ('PRIVATE', 'Private school', true),
    ('UNIVERSITY', 'University / college', true)
ON CONFLICT (code) DO NOTHING;

INSERT INTO ref.airport_surface_types (code, description, active) VALUES
    ('RUNWAY', 'Runway', true),
    ('TAXIWAY', 'Taxiway', true),
    ('APRON', 'Apron / ramp', true),
    ('HELIPAD', 'Helipad', true)
ON CONFLICT (code) DO NOTHING;

INSERT INTO ref.waste_cell_status (code, description, active) VALUES
    ('ACTIVE', 'Active cell', true),
    ('CLOSED', 'Closed cell', true),
    ('FUTURE', 'Planned future cell', true),
    ('CAPPED', 'Capped / closed with cap', true)
ON CONFLICT (code) DO NOTHING;

INSERT INTO ref.hydrant_types (code, description, active) VALUES
    ('WET_BARREL', 'Wet barrel hydrant', true),
    ('DRY_BARREL', 'Dry barrel hydrant', true),
    ('WALL', 'Wall hydrant', true)
ON CONFLICT (code) DO NOTHING;

INSERT INTO ref.valve_types (code, description, active) VALUES
    ('GATE', 'Gate valve', true),
    ('BUTTERFLY', 'Butterfly valve', true),
    ('CHECK', 'Check valve', true),
    ('BALL', 'Ball valve', true),
    ('PRV', 'Pressure reducing valve', true),
    ('AIR_RELEASE', 'Air release valve', true)
ON CONFLICT (code) DO NOTHING;

INSERT INTO ref.structure_types (code, description, active) VALUES
    ('INLET', 'Inlet', true),
    ('MANHOLE', 'Manhole', true),
    ('JUNCTION', 'Junction structure', true),
    ('OUTFALL', 'Outfall', true),
    ('HEADWALL', 'Headwall', true)
ON CONFLICT (code) DO NOTHING;

INSERT INTO ref.signal_types (code, description, active) VALUES
    ('TRAFFIC_SIGNAL', 'Traffic signal', true),
    ('PEDESTRIAN_SIGNAL', 'Pedestrian signal', true),
    ('SCHOOL_FLASHER', 'School zone flasher', true),
    ('RAILROAD', 'Railroad crossing signal', true)
ON CONFLICT (code) DO NOTHING;

INSERT INTO ref.material_types (code, description, active) VALUES
    ('BRASS', 'Brass fitting / trim', true),
    ('CAST_IRON', 'Cast iron body', true),
    ('DUCTILE_IRON', 'Ductile iron body', true),
    ('STAINLESS', 'Stainless steel', true),
    ('UNKNOWN', 'Unknown material', true)
ON CONFLICT (code) DO NOTHING;

DO $counts$
DECLARE
    r record;
    n bigint;
    v_note constant text := '2026-12-11 post-clip: rows outside the county envelope plus 1 mile were copied to staging.<table>__outside and removed. feature_count is the count after that clip.';
BEGIN
    FOR r IN
        SELECT table_name
        FROM ref.layer_catalog
        WHERE schema_name = 'operational'
        ORDER BY table_name
    LOOP
        IF to_regclass('operational.' || r.table_name) IS NULL THEN
            CONTINUE;
        END IF;
        EXECUTE format('SELECT count(*) FROM operational.%I', r.table_name) INTO n;
        UPDATE ref.layer_catalog
           SET feature_count = n
         WHERE table_name = r.table_name
           AND schema_name = 'operational';
    END LOOP;

    UPDATE ref.layer_catalog
       SET known_issues = CASE
               WHEN known_issues IS NULL OR btrim(known_issues) = '' THEN v_note
               WHEN position(v_note IN known_issues) > 0 THEN known_issues
               ELSE known_issues || E'\n' || v_note
           END
     WHERE schema_name = 'operational'
       AND table_name IN (
           'hydro_nhd_flowline',
           'hydro_nhd_waterbody',
           'hydro_nhd_area',
           'road_airport_runway'
       );
END
$counts$;

INSERT INTO ref.etl_run_log (
    run_id, manifest_id, step, source, target, status, message
) VALUES (
    'cleanup_20261211',
    '009',
    'roles_catalog_lookups',
    'docs/archive/23-schema/002_ref_lookups.sql',
    'ref',
    'ok',
    'NOLOGIN groups gis_read, gis_editor, gis_etl, gis_admin; LOGIN qgis_read inherits gis_read; catalog columns; lookup port; feature_count refresh with a post-clip note on the four clipped layers. QGIS password is set outside this file.'
);

COMMIT;
