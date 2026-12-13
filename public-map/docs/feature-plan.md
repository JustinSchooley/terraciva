# Feature plan: KGIS Maps parity

Goal: match the features of KGIS Maps (Knox County), adapted to a static site. Sources: the KGIS Maps
page and help documents, plus Justin's screenshots of KGIS Maps, TLCGIS "Land Information Public" and the
TLCGIS home page. KGIS lists several Launch-menu items as "Coming Soon"; those are noted at the bottom.

"Static" means it works from files only. Anything that needs a database query at the moment of use needs
a small backend, which is outside the first version.

## Navigation and map controls

| KGIS feature                    | Plan                                                    | Milestone | Notes                                    |
| ------------------------------- | ------------------------------------------------------- | --------- | ---------------------------------------- |
| Zoom in/out, drag-a-box zoom    | Buttons plus Shift-drag box zoom                        | 2         | Static                                   |
| Pan, full extent                | Drag or arrow keys; Full extent button                  | 2         | Static                                   |
| Zoom previous / next            | Previous and Next extent buttons                        | 2         | Not in the original brief; added         |
| Scale bar, north arrow          | Own components                                          | 2         | Static                                   |
| Basemaps: standard, aerial      | Streets, Plain, Aerial (state imagery)                  | 2         | Aerial licensing to confirm with STS GIS |
| Historical aerials back to 1935 | Extra aerial basemaps by year, if the state serves them | 3         | Static; depends on state services        |
| My location                     | Button                                                  | 2         | Static                                   |
| Preset scale list               | Scale chooser                                           | 6         | Nice to have                             |

## Layers and legend

| KGIS feature                                              | Plan                                         | Milestone | Notes                          |
| --------------------------------------------------------- | -------------------------------------------- | --------- | ------------------------------ |
| Grouped layer lists (planning, political, schools, other) | Groups and layers from `layers.json`         | 3         | Static                         |
| Legend tab                                                | Legend under each active layer               | 3         | Color plus pattern             |
| Buffers, topography, hazards                              | Ordinary layers in `layers.json`             | 3         | Data export needed             |
| Per-layer options (TLCGIS)                                | Opacity, info, zoom to layer in a layer menu | 3         | Reordering by drag is optional |

## Search

| KGIS feature                         | Plan                                         | Milestone | Notes                                |
| ------------------------------------ | -------------------------------------------- | --------- | ------------------------------------ |
| Address, Address Builder (advanced)  | Search box plus street, number, unit pickers | 4         | Static; builder needs a street index |
| Parcel ID                            | Parcel index                                 | 4         | Static                               |
| Place name (begins, contains, exact) | New `search-place.json`                      | 4         | Needs a places export                |
| Subdivision                          | New `search-subdivision.json`                | 4         | Needs an export                      |
| Intersection                         | New `search-intersection.json`               | 4         | Derived from street centerlines      |
| City block                           | Decide with Justin                           | 4         | May be Knoxville-specific            |
| Owner name                           | Later, small backend                         | After 7   | Not static; matches the brief        |
| Zoom to XY                           | Locate by coordinates tool                   | 6         | See Tools                            |

## Click details and reports

| KGIS feature                              | Plan                                           | Milestone | Notes                                |
| ----------------------------------------- | ---------------------------------------------- | --------- | ------------------------------------ |
| Parcel identify with data bubble          | Popup with fields from `layers.json`           | 5         | Static                               |
| View parcel details panel                 | Parcel details (panel or sheet)                | 5         | Includes "layers turned on here"     |
| Owner card and property reports           | Printable report page for one parcel           | 5         | Browser print to PDF; no new library |
| Clear graphics                            | Clear selection button                         | 5         | Static                               |
| Map link                                  | Share link with position and layers in the URL | 5         | Static                               |
| Street View (picture viewer)              | Link out to Google Street View at the location | 5         | Link only; no API key                |
| Launch Google Maps or Bing at this extent | Links out                                      | 5         | Link only; no API key                |

## Tools

| KGIS feature                                                                 | Plan                              | Milestone | Notes                                                        |
| ---------------------------------------------------------------------------- | --------------------------------- | --------- | ------------------------------------------------------------ |
| Measure (distance, area)                                                     | Measure tool                      | 6         | Static                                                       |
| Print: title, subtitle, notes, template, PDF or JPG, current scale or extent | Print dialog                      | 6         | Likely needs a PDF library; will ask first                   |
| Coordinates: State Plane, lat/lon (DMS or decimal), Locate Point             | Coordinates tool and live readout | 6         | Needs `proj4` for TN State Plane (EPSG:2274); will ask first |
| Bookmarks, filters                                                           | As listed in the brief            | 6         | Static                                                       |
| Selection by box or shape, selected count (TLCGIS)                           | Select tool and counter           | 6         | Static, for layers carrying the needed fields                |

## Help and trust

Help page and getting-started guide, disclaimer link, feedback email, "Data updated" date: Milestone 7 (the
disclaimer and date are already on screen). Keyboard use, screen-reader labels and contrast apply to all of it.

## Not planned unless the town asks

- Oblique aerial imagery (Pictometry or similar). It is licensed; only worth it if the town already subscribes.
- Launch-menu items KGIS lists as "Coming Soon" (Planning Cases, City Control Points, Mobile Maps, and so on).
- Anything needing live database queries (owner search, planning cases) until the backend exists.

## Related: map hub

A TLCGIS-style landing page with a gallery of maps is a separate small site, planned after Milestone 3. It
would be driven by a `maps.json` file, with cards for each map.
