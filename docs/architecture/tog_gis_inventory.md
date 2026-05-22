**TerraCiv**

GIS Data Inventory & Metadata Summary

Town of Greeneville, Tennessee

*Phase 1 --- Existing Data Inventory \| April 2026*

  ----------------------- ----------------------- -----------------------
  **\~2,100**             **87M+**                **8**

  **Total Layers**        **Total Features**      **Departments**
  ----------------------- ----------------------- -----------------------

> **1. Inventory Overview**

Two inventory script runs were executed against the full GeoData directory, covering all locally downloaded files. The inventory was conducted using a custom Python script (inventory_gis.py) using fiona and geopandas to inspect spatial metadata without requiring ArcGIS. Combined totals across both runs: approximately 2,100 layers and over 87 million features.

Data is organized into two top-level categories:

-   Town of Greeneville --- 8 departmental folders containing operational GIS data

-   External Reference Data --- county, state, federal, and national datasets

> **1.1 Inventory Runs**

Run 1 covered the external reference data folders: (2) Greene County, (4) US Census Data, (5) USGS Data, (7) Forest Service, and (9) Export Data. Run 2 covered the Town of Greeneville departmental folders, including (4) Water Commission and (5) Fire Department GDBs that were initially locked by ArcGIS processes. Lock files were cleared and both GDBs opened successfully on the second run.

> **2. Coordinate Reference System (CRS) Landscape**

The CRS situation is the dominant data quality problem across the entire inventory. The majority of local operational layers are in EPSG:2274 --- the old NAD83 Tennessee State Plane (feet) --- which must be reprojected to the project working CRS before migration. The table below summarizes all CRS values found and the required action for each.

**CRS Target Summary:**

-   Storage CRS: EPSG:6576 (NAD83(2011) / Tennessee State Plane) --- all geometry stored in projected coordinates for high-precision local analysis

-   Web-Serving CRS: EPSG:4326 (WGS 84) --- served via _web views using ST_Transform

  -------------------------------------------------------------------------------------------------------------------------------------------------
  **EPSG**    **Name**                        **Status**                                                 **Action Required**
  ----------- ------------------------------- ---------------------------------------------------------- ------------------------------------------
  2274        NAD83 TN State Plane (old)      ⚠ Majority of local layers                                 Reproject → EPSG:6576

  8778        NAD83 NSRS2007 TN State Plane   All Water Commission data                                  Formal reprojection decision needed

  4269        NAD83 Geographic                All Census/TIGER + FEMA shapefiles                         Convert → EPSG:4326 for storage

  5498        NAD83(2011) Geographic          NHD hydrography                                            Convert → EPSG:4326 for storage

  3857        Web Mercator                    Utility poles, land use, some exports                      Reproject --- wrong for local database

  4326        WGS 84 ✓                        Novo GeoJSON exports, hydrants 2018, school demographics   Ready for storage

  6576        NAD83(2011) TN State Plane ✓    Hydrology.gdb FEMA layers, some fire/police                Target working CRS --- correct

  NONE        No CRS defined                  Dozens of layers across all depts                          CRS must be assigned before reprojection
  -------------------------------------------------------------------------------------------------------------------------------------------------

> **3. Town of Greeneville --- Departmental Data**
>
> **3.1 (10) OLD --- Archive Folder**

Contains three redundant copies of the same master GDB --- GreenevilleData.gdb, GreenevilleData_1.gdb, and OLD_12_8_22\\GreenevilleData.gdb --- with identical layer sets and nearly identical feature counts. This folder is designated as archive material with three exceptions that appear to exist only here and must be pulled forward:

-   HistoricZoning --- 1 polygon, EPSG:2274

-   NRHDB --- 1 line, EPSG:2274 (likely National Register Historic District Boundary)

-   MSPAB --- 1 polygon, no CRS defined

> *Action: Archive entire folder. Extract and validate the three unique layers above before archiving.*
>
> **3.2 (2) Public Works**

The most layered department with three data tiers stacked on top of each other:

-   Public Works.gdb --- working GDB, mixed CRS and some no-CRS layers

-   Novo Export\\ --- shapefiles of same data in EPSG:2274

-   Novo Export GeoJSON\\ --- same data in EPSG:4326 --- cleanest tier and recommended migration source for all public works layers

Key migration layers (all from Novo Export GeoJSON unless noted):

-   Greeneville_911Centerlines --- 1,758 road centerlines (town network)

-   greeneville_rds_maintenance --- 1,758 lines (maintenance attributes on same geometry)

-   EOP / curb --- 1,148 lines each (edge of pavement and curb lines)

-   Storm_Drains --- 1,635 lines

-   Storm_Structure --- 1,453 points

-   Culverts --- 103 points

-   Ditches --- 1,103 lines

-   Sidewalks --- 204 lines \| Crosswalks --- 5 lines

-   Pump_Stations --- 9 points \| Sanitary_Lines --- 184 lines

-   TrafficLights --- 33 points \| Recycling_Centers --- 7 points

> *Exclude: sanlines_ImportCAD.gdb (raw CAD import, no CRS, generic layer names --- evaluate separately). Exclude 911_Centerlines_2024.shp (566,951 features --- statewide, clip to AOI only).*
>
> **3.3 (3) Hydrology**

Two tiers. The raw FEMA shapefile set (Greene County FEMA\\) contains the full FIRM dataset in EPSG:4269. Hydrology.gdb contains the processed version with selected layers already reprojected to EPSG:6576. Use Hydrology.gdb as the migration source.

FEMA layers in Hydrology.gdb (EPSG:6576 ✓ --- migration ready):

-   s_fld_haz_ar --- 210 flood hazard area polygons

-   s_firm_pan --- 44 FIRM panel polygons

-   s_bfe --- 79 base flood elevation lines

-   s_wtr_ar --- 6,967 water area polygons

-   s_wtr_ln --- 3,229 water lines

-   s_fld_haz_ln --- 607 flood hazard lines

Local hydrology layers in Hydrology.gdb (EPSG:2274 → reproject):

-   TOG_Streams --- 211 lines \| Nolichucky --- 1 polygon \| Richland_Creek --- 10 polygons

> *Note: USA_Detailed_Streams (1,067,918 lines at EPSG:4326) is a national dataset --- clip to AOI before any consideration for load.*
>
> **3.4 (4) Water Commission**

The most operationally complete and consistently structured department. All data consistently at EPSG:8778. Three tiers: GWC.gdb (authoritative current GDB), gwc_3_25\\ (March 2025 shapefile export --- same data), and Old GWC Data\\ (2023 vintage). Use GWC.gdb as the single migration source.

Current GWC.gdb layers:

-   Water_Mains --- 2,408 lines

-   Water_Hydrants --- 1,166 points

-   WaterValves --- 2,216 points (+ 738-record attachment table)

-   Sewer_Gravity_Mains --- 3,459 lines

-   Sewer_Pressurized_Mains --- 24 lines

-   Sanitary_Sewer_Manholes --- 3,462 points

-   Sanitary_Sewer_Pumps --- 55 points

-   ssCleanOut --- 51 points \| ssLateralLine --- 29 lines

-   wLateralLine_Merge --- 144 lines (+ 14-record attachment table)

-   Water_Network_Structures --- 6 points \| Pump_stations --- 25 polygons

> *Critical: Three \_\_ATTACH tables contain binary attachments (photos/documents linked to field assets). These cannot be loaded as geometry and require a separate storage and ETL strategy.*
>
> *EPSG:8778 decision required: All GWC data uses NAD83 NSRS2007 TN State Plane. A formal reprojection decision to EPSG:6576 is needed before schema design for utilities.*
>
> **3.5 (5) Fire Department**

GFD.gdb contains two categories of data --- real operational layers and Network Analyst solver scratch outputs that must be excluded.

Operational layers (migrate):

-   fire_hyrdants_2023 --- 1,086 points, EPSG:2274 (note: layer name contains typo \'hyrdants\')

-   fire_hydrants_2018 --- 1,085 points, EPSG:4326 ✓ (older vintage, superseded by 2023)

-   GFD_Zones --- 51 polygons, EPSG:2274

-   gfd_facilities --- 5 points, EPSG:2274

-   volunteer_stations --- 15 points, EPSG:2274

Station Data\\ folder contains 14 shapefiles (c1_Alpha through c4_Charlie, \~83-92 points each) in EPSG:4269 --- fire station response coverage point analyses from an older study. Evaluate before migrating.

> *Exclude from migration: All SA Lines, Barriers, Facilities, DemandPoints, LA Lines, SA Polygons layers with alphanumeric suffixes --- these are Network Analyst solver scratch outputs with no operational value. Delete from source GDB before migration.*
>
> **3.6 (6) Energy Authority**

GEA.gdb contains the town\'s electrical infrastructure data. This department was only discoverable after the full OneDrive download completed.

-   Lights --- 11,190 points, EPSG:2274 (primary street light layer)

-   G_Lights --- 2,942 points, EPSG:2274 (possibly different category or vintage)

-   Lights_Clip --- 4,769 points, EPSG:2274 (subset --- likely redundant)

-   poles_tog --- 7,732 points, EPSG:3857 (requires reprojection)

-   GLPSsubstations --- 25 points \| Substation_Fenced --- 25 polygons, EPSG:2274

-   Fiber_Cable --- 45 lines, EPSG:2274

-   LEDindex --- 133 polygons, EPSG:2274 (LED upgrade tracking areas)

Several layers have no CRS or are empty: pohelec, pohelectric, pohtelecom, TOG_Fiber, ppoles, putils, TB_Poles, xohelec, xohtelecom. Evaluate before migrating.

> *Note: Poles and Lights\\Ligth Poles 2023\\ subfolder contains a typo in the folder name (\'Ligth\'). Two small shapefiles with no CRS --- likely a field collection export.*
>
> **3.7 (7) Police Department**

Small and well-structured. GPD.gdb contains all operational layers.

-   GPD_Dispatch_Zones --- 3 polygons, EPSG:2274

-   LawEnforcementSectors --- 11 polygons, EPSG:2274 (current version)

-   LawEnforcementSectors_Original --- 14 polygons (prior version --- archive)

-   PoliceDepartment_Locations --- 2 points, EPSG:6576 ✓

-   Road_Boundaries --- 218 lines, EPSG:2274

> *Exclude: scratch.gdb contains three single-feature road boundary spatial join outputs --- working scratch files only.*
>
> **3.8 (8) City Schools**

Schools.gdb contains school locations and zone boundaries. Student demographics data appears in three separate GDBs --- p12, p20, and Schools 2016 Data --- all containing Sheet2_XYTableToPoint with approximately 2,923 geocoded student points at EPSG:4326.

-   City_Schools --- 7 points \| County_Schools --- 13 points \| High_Schools --- 5 points \| Other_schools --- 21 points

-   SchoolZones --- 4 polygons, EPSG:2274

-   Property boundaries (Doak, GAA, GHS Parking) --- no CRS defined

> *PII Consideration: The student demographics geocoded point layers are likely sensitive. A formal decision is needed on whether to include this data in the database and what access controls apply.*
>
> **4. External Reference Data**
>
> **4.1 (2) Greene County**

Two current county GDBs: Greene_County.gdb and greenecounty_1_29_25.gdb. The January 2025 version is current and is the authoritative source for parcels. Both share the same layer structure at EPSG:2274.

Key layers in greenecounty_1_29_25.gdb:

-   Parcels --- 43,134 MultiPolygons (backbone layer --- everything joins to this)

-   Parcels_CAMA_A --- 43,134 MultiPolygons (assessor attribute join --- separate refresh cycle)

-   Streets --- 5,762 MultiLineStrings

-   HydroP --- 8,103 polygons \| Admin --- 7 polygons \| City --- 6 polygons

> *Exclude from migration: Text_General, Text_Parcel, Other, PointSymbols, Index, Index100 --- cartographic annotation and map index layers, not data.*

Greene Shapefiles (OLD)\\ --- August 2023 vintage shapefiles, mostly EPSG:2274 or no CRS. Archive material. Notable: Meterbases (39,077 points, no CRS) and Poles (59,135 points, no CRS) --- large datasets of unclear origin.

Greeneville Redistricting Data Jan2024\\Greene.gdb --- complete redistricting dataset with census blocks, voting precincts, county commission districts, ward boundaries, and polling locations. Relevant for the governmental units schema.

> **4.2 (4) US Census Data**

Three primary datasets:

-   Partnership Shapefiles Greene 2023\\ --- comprehensive Census partnership shapefile set covering county, tract, block group, block, place, MCD, edges, faces, school districts, legislative districts, and more. All EPSG:4269. Clip to AOI for load.

-   tlgdb_2022_a_47_tn.gdb --- Tennessee statewide TIGER GDB with incorporated places, counties, census tracts, block groups, blocks. EPSG:4269. Clip to AOI.

-   tlgdb_2022_a_47_tn_edges.gdb --- Tennessee statewide road edges, 1,247,163 features. Reference only, do not load statewide.

-   tlgdb_2022_a_us_roads.gdb --- National roads GDB, 17,979,848 features. DO NOT LOAD --- reference only. This caused the OneDrive mass download.

-   NHD_H_Tennessee_State_GDB.gdb --- duplicate copy also present in USGS Data folder. Use one copy only.

> **4.3 (5) USGS Data**

Gazetteer_TN_GDB.gdb --- Tennessee geographic names database. Contains populated places (7,187 points), historical features (1,924 points), domestic names (33,520 points), and supporting lookup tables. Reference dataset.

Shapefiles\\ --- Mix of USGS national datasets at EPSG:4269. All require clipping to AOI before any load consideration:

-   Struct_Poly_FEMA (6 shapefiles, \~550,000 polygons each) --- national building footprint dataset

-   Trans_RoadSegment (2 shapefiles, \~680,000 total lines) --- national road segments

-   Trans_RailFeature, Trans_TrailSegment, Trans_AirportPoint, Trans_AirportRunway

> **4.4 (7) Forest Service**

Cherokee_National_Forest.shp --- 2 polygons at EPSG:3857. The Cherokee National Forest boundary for the Greene County area. Small, simple, requires reprojection.

> **4.5 (9) Export Data**

landUseMappingGdb\\ --- collection of export-format shapefiles assembled for land use mapping work. Key layers:

-   Addresses_911 --- 1,027,012 points, EPSG:2274 (county-wide; clip to city limits before load)

-   Parcels_and_Zoning_Districts --- 42,511 polygons, EPSG:2274

-   Zoning_Districts --- 125 polygons, EPSG:2274

-   GreeneCo_LandUse_08_2023 --- 43,253 polygons, EPSG:3857

-   Greeneville_Centerlines --- 2,284 lines, EPSG:2274

-   Gateway_Overlay_Districts / Proposed_Gateway_Overlay_Districts --- planning overlay lines

-   Municipal boundaries --- Greeneville, Baileyton, Mosheim, Tusculum polygons

-   park_facilities --- 3 polygons \| airport area --- 2 polygons

hardin_park.gdb --- Small project GDB: one parcel selection polygon and hardin_2ft_cont (440 contour lines, EPSG:6576 ✓). Park-specific project dataset.

> **5. Department & Folder Summary**

  -------------------------------------------------------------------------------------------------
  **Department / Folder**   **Layers**   **Features**   **Primary Source for Migration**
  ------------------------- ------------ -------------- -------------------------------------------
  \(10\) OLD --- Archive    \~300+       \~47M          HistoricZoning, NRHDB, MSPAB only

  \(2\) Public Works        \~80         \~600K         Novo Export GeoJSON folder (EPSG:4326)

  \(3\) Hydrology           \~25         \~1.1M         Hydrology.gdb (already at EPSG:6576)

  \(4\) Water Commission    \~30         \~17K          GWC.gdb --- current authoritative GDB

  \(5\) Fire Department     \~50         \~2.3K         GFD.gdb --- operational layers only

  \(6\) Energy Authority    \~20         \~24K          GEA.gdb --- lights, poles, substations

  \(7\) Police Department   \~10         \~235          GPD.gdb --- zones, sectors, facilities

  \(8\) City Schools        \~15         \~6K           Schools.gdb + demographics GDBs

  \(2\) Greene County       \~60         \~1.5M         greenecounty_1_29_25.gdb (Jan 2025)

  \(4\) US Census Data      \~80         \~20M          Partnership Shapefiles 2023 (clip to AOI)

  \(5\) USGS Data           \~40         \~5M           Hydrology.gdb NHD (clip to HUC)

  \(7\) Forest Service      1            2              Cherokee NF boundary shapefile

  \(9\) Export Data         \~30         \~1.1M         landUseMappingGdb + hardin_park.gdb
  -------------------------------------------------------------------------------------------------

> **6. Authoritative Migration Sources by Layer Category**

The table below identifies the single authoritative source file for each layer category to be migrated into terraciv_greeneville. Where multiple vintages or copies exist, this table resolves which one to use.

  ----------------------------------------------------------------------------------------------------------------------------------------------
  **Layer Category**           **Authoritative Source**                              **CRS**           **Notes**
  ---------------------------- ----------------------------------------------------- ----------------- -----------------------------------------
  Parcels                      greenecounty_1_29_25.gdb --- Parcels                  2274 → 6576       43,134 features; Jan 2025 vintage

  Parcels (CAMA Join)          greenecounty_1_29_25.gdb --- Parcels_CAMA_A           2274 → 6576       43,134 features; separate refresh cycle

  City Limits                  GreenevilleData.gdb --- City_Limits_TOG               2274 → 6576       1 polygon

  Urban Growth Boundaries      GreenevilleData.gdb --- \*\_UGB layers                2274 → 6576       Baileyton, Tusculum, Mosheim

  Zoning Districts             GreenevilleData.gdb --- Zoning                        2274 → 6576       131 polygons

  Historic Zoning              GreenevilleData.gdb --- HistoricZoning                2274 → 6576       Only copy --- in OLD folder

  Historic District Boundary   GreenevilleData.gdb --- NRHDB                         2274 → 6576       Only copy --- in OLD folder

  Road Centerlines             Novo Export GeoJSON --- Greeneville_911Centerlines    4326 ✓            1,758 lines; town network

  Road Maintenance             Novo Export GeoJSON --- greeneville_rds_maintenance   4326 ✓            1,758 lines; operational overlay

  Edge of Pavement             Novo Export GeoJSON --- EOP.geojson                   4326 ✓            1,148 lines

  Curb Lines                   Novo Export GeoJSON --- curb.geojson                  4326 ✓            1,148 lines

  Sidewalks                    Novo Export GeoJSON --- Sidewalks.geojson             4326 ✓            204 lines

  Flood Hazard Areas           Hydrology.gdb --- s_fld_haz_ar                        6576 ✓            210 polygons; clipped to area

  FIRM Panels                  Hydrology.gdb --- s_firm_pan                          6576 ✓            44 polygons

  Base Flood Elevations        Hydrology.gdb --- s_bfe                               6576 ✓            79 lines

  Water Areas                  Hydrology.gdb --- s_wtr_ar                            6576 ✓            6,967 polygons

  Local Streams                Hydrology.gdb --- TOG_Streams                         2274 → 6576       211 lines

  Water Mains                  GWC.gdb --- Water_Mains                               8778 → decision   2,408 lines

  Water Hydrants               GWC.gdb --- Water_Hydrants                            8778 → decision   1,166 points

  Water Valves                 GWC.gdb --- WaterValves                               8778 → decision   2,216 points; 738 attachments

  Sewer Gravity Mains          GWC.gdb --- Sewer_Gravity_Mains                       8778 → decision   3,459 lines

  Sewer Pressurized Mains      GWC.gdb --- Sewer_Pressurized_Mains                   8778 → decision   24 lines

  Sewer Manholes               GWC.gdb --- Sanitary_Sewer_Manholes                   8778 → decision   3,462 points

  Sewer Pumps                  GWC.gdb --- Sanitary_Sewer_Pumps                      8778 → decision   55 points

  Storm Drains                 Novo Export GeoJSON --- Storm_Drains.geojson          4326 ✓            1,635 lines

  Storm Structures             Novo Export GeoJSON --- Storm_Structure.geojson       4326 ✓            1,453 points

  Culverts                     Novo Export GeoJSON --- Culverts.geojson              4326 ✓            103 points

  Ditches                      Novo Export GeoJSON --- Ditches.geojson               4326 ✓            1,103 lines

  Fire Hydrants (current)      GFD.gdb --- fire_hyrdants_2023                        2274 → 6576       1,086 pts; note name typo in source

  Fire Zones                   GFD.gdb --- GFD_Zones                                 2274 → 6576       51 polygons

  Fire Stations                GFD.gdb --- gfd_facilities                            2274 → 6576       5 points

  Volunteer Stations           GFD.gdb --- volunteer_stations                        2274 → 6576       15 points

  Street Lights                GEA.gdb --- Lights                                    2274 → 6576       11,190 points

  Utility Poles                GEA.gdb --- poles_tog                                 3857 → 6576       7,732 points

  Substations                  GEA.gdb --- GLPSsubstations                           2274 → 6576       25 points

  Dispatch Zones               GPD.gdb --- GPD_Dispatch_Zones                        2274 → 6576       3 polygons

  Law Enforcement Sectors      GPD.gdb --- LawEnforcementSectors                     2274 → 6576       11 polygons (current version)

  Census Boundaries            Partnership Shapefiles Greene 2023                    4269 → 4326       Clip to AOI before load

  NHD Hydrography              Hydrology.gdb + NHD_H_Tennessee GDB                   Various           Clip to Greene County HUC

  911 Addresses                landUseMappingGdb --- Addresses_911                   2274 → 6576       1,027,012 pts; clip to city limits
  ----------------------------------------------------------------------------------------------------------------------------------------------

> **7. Items Requiring Special Decisions or Handling**

  ---------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------
  **Item**                                                 **Action Required**
  -------------------------------------------------------- ------------------------------------------------------------------------------------------------------------------------------------------------------------
  GWC \_\_ATTACH Tables (738 valve + 14 lateral records)   Binary attachments (photos/documents) --- cannot load as geometry. Requires a file storage strategy and a relational link table in the database.

  sanlines_ImportCAD.gdb                                   Raw DWG-to-GDB conversion, no CRS, generic layer names (Area, Line, Point). Evaluate against current GWC sewer layers before migrating.

  GFD Network Analyst Scratch Layers (30+ layers)          SA Lines, Barriers, Facilities, DemandPoints with alphanumeric suffixes --- solver outputs, not operational data. Delete from source GDB before migration.

  911_Centerlines_2024.shp (566,951 features)              Statewide 911 centerline dataset. Clip to AOI before any consideration for load. Not a town-specific layer.

  National Roads GDB (17.9M features)                      Do not load. Reference only. This was the large download that triggered OneDrive mass sync.

  Student Demographics (geocoded point data)               PII-sensitive --- \~2,923 geocoded student points appearing in 3 separate GDBs. Decision needed on whether to include and what access controls apply.

  MSPAB, NRHDB, HistoricZoning                             Exist only in (10) OLD folder. Confirm as still-current before migrating. Possibly unique layers with no current equivalent.

  GreenevilleData.gdb duplicates                           GreenevilleData.gdb, GreenevilleData_1.gdb, and OLD_12_8_22 copy are identical. Only pull unique layers (above); archive the rest.

  fire_hyrdants_2023 layer name typo                       Layer name in GFD.gdb contains a typo (\'hyrdants\'). Correct to \'fire_hydrants_2023\' in the database schema.

  Ligth Poles 2023 folder typo                             Subfolder name in Energy Authority has typo (\'Ligth\'). No CRS on contents. Verify source before migrating.

  poles_tog EPSG:3857                                      7,732 utility poles in Web Mercator --- wrong CRS for a local database. Requires reprojection to EPSG:6576.

  Text_General / Text_Parcel layers                        Cartographic label/annotation layers (hundreds of thousands of polygon features). Not data --- exclude from migration entirely.

  NHD duplicate copies                                     NHD_H_Tennessee_State_GDB.gdb exists in both (4) US Census Data and (5) USGS Data folders. Same dataset. Use one copy only.
  ---------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------

> **8. Proposed Schema Architecture**
>
> **8.1 NSDI / FGDC Alignment**

The schema design aligns to FGDC National Spatial Data Infrastructure (NSDI) Framework Data Content Standards. The seven NSDI framework themes --- geodetic control, orthoimagery, elevation, transportation, hydrography, governmental units, and cadastral --- map directly to the existing data inventory. Aligning now ensures compatibility with federal and state data exchange standards and simplifies future ingestion of external data updates.

> **8.2 Core vs. Deployment Architecture**

Per the TerraCiv project charter, the schema separates into two tiers:

-   core/ --- NSDI Framework tables: parcels, road centerlines, hydrography, flood zones, governmental boundaries, addresses. Reusable across any municipality. Follows FGDC field naming conventions.

-   deployments/greeneville/ --- Operational tables: fire hydrants, GFD zones, utility networks, dispatch sectors, street lights, school demographics. Join to framework tables via parcel ID or spatial relationship.

> **8.3 Schema Domain Map** (Updated 2026-05-09 — 23 schemas as of May 2026, see `db/SCHEMA_NAMES.md`)

  ---------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------
  **Schema (PostgreSQL)**     **Core Tables (core/)**                                       **Greeneville Tables (deployments/)**
  --------------------------- ------------------------------------------------------------- ---------------------------------------------------------------------------------------------------------------------------
  ref                         organizations, municipalities, coordinate_systems, lookups      (seed data only — no geometry)

  cadastral                   parcels, parcels_cama, addresses                               parcel_zoning_join

  administrative              boundaries, zoning_districts, overlay_districts                historic_districts, voting_districts

  planning                    land_use_classifications, overlay_districts (proposed)         historic_zoning, annexations, plats

  transportation              road_centerlines, road_maintenance, edge_of_pavement           curb_lines, sidewalks, crosswalks, traffic_signals

  aeronautical                airport_boundary, runways, taxiways                            approach_zones, airspace_boundaries, navaids

  hydrography                 water_areas, water_lines, streams                              nolichucky, richland_creek, tog_streams

  flood                       flood_hazard_areas, firm_panels, bfe_lines, flood_haz_lines    (local FIRM amendments if any)

  environment                 protected_areas (Cherokee NF), soils, wetlands                 brownfields, tree_canopy (future)

  utilities_water             --- (utility networks are deployment-specific)                 water_mains, water_hydrants, water_valves, water_network_structures, water_laterals, pump_stations

  utilities_sewer             ---                                                            gravity_mains, pressurized_mains, manholes, pumps, cleanouts, laterals

  utilities_storm             ---                                                            storm_drains, storm_structures, culverts, ditches, pump_stations

  utilities_electric          ---                                                            street_lights, utility_poles, substations, substation_areas, fiber_cable, led_index

  public_safety               fire_zones, dispatch_zones, law_enforcement_sectors            fire_hydrants, fire_stations (FK→facilities), fire_station_reports, police_facilities (FK→facilities)

  emergency_management        evacuation_routes, hazmat_routes                               shelter_locations (FK→facilities), critical_infrastructure

  facilities                  facilities (POINT anchor), facility_areas (MULTIPOLYGON)       (all domain schemas extend via facility_id FK)

  education                   ---                                                            school_locations, school_zones

  recreation                  ---                                                            parks, trails, open_space

  solid_waste                 ---                                                            landfill_boundary, disposal_cells, leachate_collection, monitoring_wells, recycling_centers

  census                      census_tracts, census_block_groups, census_blocks              redistricting_layers

  basemap                     building_footprints, contours, lidar_tiles (catalog), elevation_surfaces  ---
  ---------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------

> **8.4 Required Columns on All Tables**

Every table in both core and deployment schemas must include the following standard columns to support provenance tracking, temporal versioning, and data lineage:

-   source_agency --- originating organization (e.g., \'Greeneville Water Commission\')

-   source_dataset --- source file or GDB name

-   source_crs --- original CRS EPSG code before reprojection

-   source_date --- date of the source data

-   valid_from --- when this record became current

-   valid_to --- when this record was superseded (NULL if still current)

-   updated_at --- timestamp of last modification in this database

Note: `geometry` is NOT an audit column. Every spatial table also includes a typed
geometry column (MULTIPOLYGON, MULTILINESTRING, or POINT) with SRID 6576, but this
is a domain column, not part of the 7 standard audit/provenance columns.

> **8.5 Spatial Indexing Strategy**

-   Every geometry column: GiST index

-   Parcel ID and foreign key join columns: B-tree index

-   Road name and address fields: B-tree index sized for parcel-to-road spatial join patterns

-   Geometry type enforcement: each table declares a specific type --- no mixed geometry allowed

> **9. Recommended Next Steps**

Phase 1 is now complete. The recommended sequence for Phase 2 schema design is:

-   **Step 1 --- Resolve EPSG:8778 CRS decision for all Water Commission data before writing utility schema DDL.**

-   **Step 2 --- Confirm MSPAB, NRHDB, and HistoricZoning are still current and pull from OLD folder.**

-   **Step 3 --- Determine storage strategy for GWC \_\_ATTACH binary attachment tables.**

-   **Step 4 --- Make PII decision on student demographics geocoded point data.**

-   **Step 5 --- Delete Network Analyst scratch layers from GFD.gdb before migration.**

-   **Step 6 --- Design parcel schema first (FGDC Cadastral Standard) --- backbone for all joins.**

-   **Step 7 --- Design transportation schema (FGDC Transportation Standard) --- road centerlines and operational overlays.**

-   **Step 8 --- Design hydrography and FEMA schema --- s\_\* layers already correctly projected.**

-   **Step 9 --- Design governmental units and boundary schema --- city limits, UGBs, redistricting layers.**

-   **Step 10 --- Design utility network schemas (water, sewer, stormwater, energy) using GWC data as primary model.**

-   **Step 11 --- Write deployments/greeneville/config.yaml with confirmed CRS, parcel ID format, and authoritative source per layer.**

-   **Step 12 --- Begin ETL pipeline development starting with parcels (Phase 3 of project charter).**

*Document generated from TerraCiv inventory script output. Source data located on Town of Greeneville OneDrive --- TOWN OF GREENEVILLE\\GeoData. Repository: OneDrive - TOWN OF GREENEVILLE\\code\\repos\\terraciv.*