-- =============================================================================
-- TerraCiv — 001_create_schemas.sql
-- Creates all 23 database schemas and enables required extensions
-- Idempotent: safe to run multiple times
-- Schema count: 23 — see db/SCHEMA_NAMES.md for canonical registry
-- =============================================================================

CREATE EXTENSION IF NOT EXISTS postgis;
CREATE EXTENSION IF NOT EXISTS postgis_topology;

-- Verify SRID 6576 is present (required storage CRS)
DO $$
BEGIN
    IF NOT EXISTS (SELECT 1 FROM spatial_ref_sys WHERE srid = 6576) THEN
        RAISE EXCEPTION 'SRID 6576 (NAD83(2011) Tennessee State Plane) not found in spatial_ref_sys';
    END IF;
END $$;

-- -------------------------------------------------
-- Schema creation — dependency order
-- ref must be first; cadastral second; all others follow
-- -------------------------------------------------

CREATE SCHEMA IF NOT EXISTS ref;
COMMENT ON SCHEMA ref IS
    'Shared lookup/domain tables and entity registries used across all schemas. '
    'Replaces ESRI coded value domains. Loads first — all schemas depend on it.';

CREATE SCHEMA IF NOT EXISTS cadastral;
COMMENT ON SCHEMA cadastral IS
    'Parcels, CAMA assessment data, and addresses. '
    'FK backbone: parcel_id CHAR(16) is the primary cross-schema join key.';

CREATE SCHEMA IF NOT EXISTS administrative;
COMMENT ON SCHEMA administrative IS
    'Legally binding boundaries and districts: city limits, UGB, zoning districts, '
    'overlay districts (post-ordinance), historic districts, special districts, voting districts. '
    'Rule: contains only layers whose status derives from a passed ordinance or recorded instrument.';

CREATE SCHEMA IF NOT EXISTS planning;
COMMENT ON SCHEMA planning IS
    'Proposed and draft regulatory layers: land use classifications, overlay districts '
    'under study, planning area boundaries, historic zoning archive, annexation history, plats. '
    'Rule: layers migrate to administrative when adopted; valid_to is set on the planning record.';

CREATE SCHEMA IF NOT EXISTS transportation;
COMMENT ON SCHEMA transportation IS
    'Road centerlines, maintenance overlay, edge of pavement, curb lines, '
    'sidewalks, crosswalks, traffic signals, and airport surface references.';

CREATE SCHEMA IF NOT EXISTS aeronautical;
COMMENT ON SCHEMA aeronautical IS
    'Airport operations: runways, taxiways, aprons, approach/departure zones, '
    'obstruction surfaces, noise contours, NAVAIDs, FAA airspace boundaries. '
    'Town operates Greeneville-Greene County Municipal Airport. '
    'Airport overlay district → administrative.overlay_districts once adopted by ordinance.';

CREATE SCHEMA IF NOT EXISTS hydrography;
COMMENT ON SCHEMA hydrography IS
    'Streams, water bodies, NHD water areas and water lines. NSDI standard theme.';

CREATE SCHEMA IF NOT EXISTS flood;
COMMENT ON SCHEMA flood IS
    'FEMA flood hazard areas, FIRM panels, BFE lines, and flood hazard lines. '
    'Standalone schema — distinct regulatory character from hydrography.';

CREATE SCHEMA IF NOT EXISTS environment;
COMMENT ON SCHEMA environment IS
    'Protected areas (Cherokee National Forest, conservation easements), soils (SSURGO), '
    'wetlands (NWI), brownfields, and tree canopy. Read-only regulatory reference data.';

CREATE SCHEMA IF NOT EXISTS utilities_water;
COMMENT ON SCHEMA utilities_water IS
    'GWC water distribution infrastructure: mains, hydrants, valves, laterals, pump stations. '
    'Greeneville Water Commission is authoritative. Pump stations remain here (external org).';

CREATE SCHEMA IF NOT EXISTS utilities_sewer;
COMMENT ON SCHEMA utilities_sewer IS
    'GWC wastewater collection: gravity and pressurized mains, manholes, pumps, '
    'cleanouts, and laterals. GWC owns all sewer infrastructure.';

CREATE SCHEMA IF NOT EXISTS utilities_storm;
COMMENT ON SCHEMA utilities_storm IS
    'Stormwater infrastructure: storm drains, structures, culverts, ditches, '
    'and stormwater pump stations. Public Works source data.';

CREATE SCHEMA IF NOT EXISTS utilities_electric;
COMMENT ON SCHEMA utilities_electric IS
    'GEA electrical infrastructure: street lights, utility poles, substations, '
    'substation fenced areas, fiber cable, and LED upgrade index. '
    'Architecture lock (May 2026). A peer utilities_gas schema would hold gas data if acquired.';

CREATE SCHEMA IF NOT EXISTS public_safety;
COMMENT ON SCHEMA public_safety IS
    'Fire and police operational data: response zones, station locations (FK to facilities), '
    'fire station attributes, fire station periodic reports, dispatch zones, '
    'law enforcement sectors, police facilities.';

CREATE SCHEMA IF NOT EXISTS emergency_management;
COMMENT ON SCHEMA emergency_management IS
    'Emergency preparedness layers: evacuation routes, public shelter locations '
    '(FK to facilities), hazmat transport routes, and critical infrastructure sites. '
    'Distinct from public_safety — preparedness and planning, not day-to-day operations.';

CREATE SCHEMA IF NOT EXISTS facilities;
COMMENT ON SCHEMA facilities IS
    'Physical asset anchor for all town-managed facilities. '
    'facilities.facilities: POINT — location anchor, FK target for all domain extension tables. '
    'facilities.facility_areas: MULTIPOLYGON — property boundaries and building footprints. '
    'No geometry in extension tables — they FK to facilities.facilities for location.';

CREATE SCHEMA IF NOT EXISTS finance;
COMMENT ON SCHEMA finance IS
    'Fiscal geography owned by the Finance Department. '
    'Holds spatially-significant fiscal features: tax districts, special assessment districts, '
    'TIF (Tax Increment Financing) zones, Capital Improvement Program (CIP) project locations, '
    'and utility billing service areas. Spatial representation only — no individual tax bills, '
    'payment records, GL codes, fund balances, or accounting/ERP data.';

CREATE SCHEMA IF NOT EXISTS education;
COMMENT ON SCHEMA education IS
    'Schools, school zones, and future educational facilities. '
    'Architecture lock (May 2026). Expandable to libraries, vocational campuses, higher education.';

CREATE SCHEMA IF NOT EXISTS economic;
COMMENT ON SCHEMA economic IS
    'Economic development geography owned by the Planning / Economic Development Department. '
    'Holds business locations, commercial corridors, enterprise and opportunity zones, '
    'downtown development authority districts, and tourism districts. '
    'Distinct from planning schema (draft/proposed layers) and administrative schema '
    '(adopted regulatory boundaries) — holds active economic development program geography.';

CREATE SCHEMA IF NOT EXISTS recreation;
COMMENT ON SCHEMA recreation IS
    'Parks (polygon boundaries), trails, greenways, and open space. '
    'Architecture lock (May 2026). Recycling centers moved to solid_waste schema.';

CREATE SCHEMA IF NOT EXISTS solid_waste;
COMMENT ON SCHEMA solid_waste IS
    'Landfill enterprise and waste infrastructure: landfill boundary, disposal cells, '
    'leachate collection, gas collection, groundwater monitoring wells, buffer zones, '
    'TDEC permit areas, and recycling centers (moved from recreation).';

CREATE SCHEMA IF NOT EXISTS census;
COMMENT ON SCHEMA census IS
    'US Census Bureau geographies: tracts, block groups, blocks, redistricting layers. '
    'Clipped to Greene County AOI before load. USCB is authoritative.';

CREATE SCHEMA IF NOT EXISTS basemap;
COMMENT ON SCHEMA basemap IS
    'Derived spatial reference layers: building footprints (Struct_Poly_FEMA and local LiDAR), '
    'elevation contours, LiDAR tile catalog (file paths — raw point clouds NOT stored in PostGIS), '
    'and elevation surfaces. Reference data, not operational municipal data.';
