"""
TerraCiv — GIS Data Inventory Script
=====================================
Walks a directory tree and prints metadata for every spatial file found.
Designed to be run before data migration so Claude can see what needs cleaning.

Supported formats:
  - Shapefile (.shp)
  - GeoPackage (.gpkg)
  - GeoJSON / GeoJSONSeq (.geojson, .json)
  - FileGDB (.gdb)         — requires fiona built with ESRI driver
  - KML / KMZ (.kml, .kmz)
  - CSV with geometry columns (.csv)
  - DXF (.dxf)

Usage:
  python inventory_gis.py <path_to_gis_root>
  python inventory_gis.py "C:\\Users\\you\\OneDrive - TOWN OF GREENEVILLE\\GIS"

Output goes to stdout so you can pipe it or copy-paste it to Claude.
A summary table is printed at the end.

Requirements (install once):
  pip install fiona geopandas pyproj shapely tabulate
"""

import sys
import os
import json
import zipfile
import traceback
from pathlib import Path
from datetime import datetime

# --- dependency check -----------------------------------------------------------
MISSING = []
try:
    import fiona
except ImportError:
    MISSING.append("fiona")
try:
    import geopandas as gpd
except ImportError:
    MISSING.append("geopandas")
try:
    from pyproj import CRS
except ImportError:
    MISSING.append("pyproj")
try:
    from tabulate import tabulate
    HAS_TABULATE = True
except ImportError:
    HAS_TABULATE = False  # graceful fallback

if MISSING:
    print(f"[ERROR] Missing packages: {', '.join(MISSING)}")
    print("Install with:  pip install fiona geopandas pyproj shapely tabulate")
    sys.exit(1)

# --- constants ------------------------------------------------------------------

# Extensions that can contain spatial data
SPATIAL_EXTENSIONS = {
    ".shp", ".gpkg", ".geojson", ".json", ".kml", ".kmz", ".dxf", ".gdb"
}

# Extensions to skip even if encountered (sidecar / index files)
SKIP_EXTENSIONS = {
    ".dbf", ".shx", ".prj", ".cpg", ".sbn", ".sbx", ".fbn", ".fbx",
    ".ain", ".aih", ".atx", ".ixs", ".mxs", ".xml", ".qmd",
    ".lock", ".ovr", ".aux",
}

SEPARATOR = "=" * 80


# --- helpers --------------------------------------------------------------------

def human_size(n_bytes: int) -> str:
    """Return a human-readable file size."""
    for unit in ("B", "KB", "MB", "GB"):
        if abs(n_bytes) < 1024.0:
            return f"{n_bytes:.1f} {unit}"
        n_bytes /= 1024.0
    return f"{n_bytes:.1f} TB"


def describe_crs(crs_wkt_or_obj) -> dict:
    """Return a dict of CRS details from a WKT string, dict, or pyproj CRS."""
    if crs_wkt_or_obj is None:
        return {"epsg": None, "name": "UNKNOWN — no CRS defined", "units": None, "type": None}
    try:
        if isinstance(crs_wkt_or_obj, dict):
            # fiona returns a dict like {"init": "epsg:4326"} for older drivers
            crs_obj = CRS.from_dict(crs_wkt_or_obj)
        elif isinstance(crs_wkt_or_obj, str):
            crs_obj = CRS.from_wkt(crs_wkt_or_obj)
        else:
            crs_obj = CRS(crs_wkt_or_obj)

        epsg = crs_obj.to_epsg()
        name = crs_obj.name
        units = crs_obj.axis_info[0].unit_name if crs_obj.axis_info else "unknown"
        crs_type = crs_obj.type_name
        return {"epsg": epsg, "name": name, "units": units, "type": crs_type}
    except Exception as e:
        return {"epsg": None, "name": f"Parse error: {e}", "units": None, "type": None}


def flag_crs(epsg: int | None) -> str:
    """Return a cleaning note about the CRS."""
    if epsg is None:
        return "⚠️  NO CRS — must define before migration"
    if epsg == 4326:
        return "✅ WGS 84 (storage CRS target)"
    if epsg == 6576:
        return "✅ NAD83(2011) TN State Plane (working CRS)"
    if epsg in (2274, 32136):
        return "⚠️  Old TN State Plane — reproject to EPSG:6576"
    if str(epsg).startswith("269") or str(epsg).startswith("326"):
        return "ℹ️  UTM zone — check if intentional"
    return f"ℹ️  EPSG:{epsg} — verify if correct for this layer"


def sample_values(series, n=3) -> list:
    """Return up to n non-null sample values from a pandas Series."""
    non_null = series.dropna()
    if hasattr(non_null, "iloc"):
        samples = non_null.iloc[:n].tolist()
    else:
        samples = list(non_null)[:n]
    return [str(v)[:60] for v in samples]  # truncate long strings


def inspect_layer(path: Path, layer_name: str | None = None) -> dict:
    """
    Open one layer with fiona + geopandas and return a metadata dict.
    layer_name is used for multi-layer formats (GPKG, GDB).
    """
    result = {
        "path": str(path),
        "layer": layer_name,
        "driver": None,
        "feature_count": None,
        "geometry_types": [],
        "crs": {},
        "fields": [],
        "bbox": None,
        "encoding": None,
        "file_size_bytes": None,
        "errors": [],
        "cleaning_flags": [],
    }

    # file size — for .gdb (a directory) sum the contents
    try:
        if path.is_dir():
            result["file_size_bytes"] = sum(
                f.stat().st_size for f in path.rglob("*") if f.is_file()
            )
        else:
            result["file_size_bytes"] = path.stat().st_size
    except Exception:
        pass

    open_path = str(path)

    try:
        fiona_kwargs = {}
        if layer_name:
            fiona_kwargs["layer"] = layer_name

        with fiona.open(open_path, **fiona_kwargs) as src:
            result["driver"] = src.driver
            result["feature_count"] = len(src)
            result["encoding"] = getattr(src, "encoding", None)

            # CRS
            raw_crs = src.crs
            result["crs"] = describe_crs(raw_crs)
            epsg = result["crs"]["epsg"]
            result["cleaning_flags"].append(flag_crs(epsg))

            # bounding box
            try:
                bounds = src.bounds
                result["bbox"] = {
                    "minx": round(bounds.left, 6),
                    "miny": round(bounds.bottom, 6),
                    "maxx": round(bounds.right, 6),
                    "maxy": round(bounds.top, 6),
                }
            except Exception:
                pass

            # geometry types
            geom_types = set()
            if src.schema and "geometry" in src.schema:
                g = src.schema["geometry"]
                if isinstance(g, str):
                    geom_types.add(g)
                elif isinstance(g, list):
                    geom_types.update(g)

            # fields from schema
            schema_props = src.schema.get("properties", {})
            result["fields"] = [
                {"name": k, "fiona_type": v} for k, v in schema_props.items()
            ]

    except Exception as e:
        result["errors"].append(f"fiona open failed: {e}")

    # --- enrich with geopandas for geometry variety + sample values ---
    try:
        gdf_kwargs = {"rows": 500}  # sample up to 500 rows for speed
        if layer_name:
            gdf_kwargs["layer"] = layer_name

        gdf = gpd.read_file(open_path, **gdf_kwargs)

        # geometry type variety (from actual data, not just schema)
        if "geometry" in gdf.columns and gdf["geometry"].notna().any():
            actual_geom_types = gdf["geometry"].dropna().geom_type.unique().tolist()
            result["geometry_types"] = sorted(actual_geom_types)

            # mixed geometry flag
            if len(result["geometry_types"]) > 1:
                result["cleaning_flags"].append(
                    f"⚠️  Mixed geometry types: {result['geometry_types']} — split or cast before load"
                )

            # null geometry check
            null_geom_count = gdf["geometry"].isna().sum()
            if null_geom_count > 0:
                result["cleaning_flags"].append(
                    f"⚠️  {null_geom_count} features have null geometry"
                )

        # field-level analysis
        enriched_fields = []
        for field in result["fields"]:
            col = field["name"]
            enriched = {**field}
            if col in gdf.columns:
                series = gdf[col]
                null_count = series.isna().sum()
                total = len(series)
                enriched["null_count"] = int(null_count)
                enriched["null_pct"] = round(null_count / total * 100, 1) if total else 0
                enriched["sample_values"] = sample_values(series)

                # dtype note
                enriched["pandas_dtype"] = str(series.dtype)

                # flag all-null columns
                if null_count == total and total > 0:
                    result["cleaning_flags"].append(
                        f"⚠️  Column '{col}' is entirely null — consider dropping"
                    )
            enriched_fields.append(enriched)
        result["fields"] = enriched_fields

    except Exception as e:
        result["errors"].append(f"geopandas enrichment failed: {e}")

    return result


def get_layers(path: Path) -> list[str | None]:
    """
    Return a list of layer names for multi-layer formats,
    or [None] for single-layer formats.
    """
    multi_layer_exts = {".gpkg", ".gdb"}
    if path.suffix.lower() in multi_layer_exts or (path.is_dir() and path.suffix.lower() == ".gdb"):
        try:
            layers = fiona.listlayers(str(path))
            return layers if layers else [None]
        except Exception:
            return [None]
    return [None]


def find_spatial_files(root: Path) -> list[Path]:
    """Walk the directory tree and return all spatial file paths."""
    found = []
    seen_shp_stems = set()  # avoid double-counting .shp sidecar files

    for item in sorted(root.rglob("*")):
        ext = item.suffix.lower()

        # skip sidecar files
        if ext in SKIP_EXTENSIONS:
            continue

        # .gdb is a directory — detect it by suffix on the dir itself
        if item.is_dir() and ext == ".gdb":
            found.append(item)
            continue

        if item.is_file() and ext in SPATIAL_EXTENSIONS:
            # deduplicate shapefiles — skip if we already queued the .shp
            if ext == ".shp":
                if item.stem in seen_shp_stems:
                    continue
                seen_shp_stems.add(item.stem)
            found.append(item)

    return found


# --- KMZ helper -----------------------------------------------------------------

def extract_kmz(kmz_path: Path, tmp_dir: Path) -> Path | None:
    """Extract KMZ to tmp_dir and return the .kml path, or None on failure."""
    try:
        with zipfile.ZipFile(kmz_path, "r") as z:
            kml_names = [n for n in z.namelist() if n.lower().endswith(".kml")]
            if not kml_names:
                return None
            z.extractall(tmp_dir)
            return tmp_dir / kml_names[0]
    except Exception:
        return None


# --- printing -------------------------------------------------------------------

def print_layer_report(meta: dict, indent: str = "  ") -> None:
    """Pretty-print one layer's metadata."""
    crs = meta["crs"]
    epsg_str = f"EPSG:{crs['epsg']}" if crs.get("epsg") else "NO EPSG"
    print(f"{indent}Driver      : {meta['driver']}")
    print(f"{indent}Features    : {meta['feature_count']}")
    print(f"{indent}Geom types  : {', '.join(meta['geometry_types']) or '(unknown)'}")
    print(f"{indent}CRS         : {epsg_str} — {crs.get('name', '')}")
    print(f"{indent}             ({crs.get('type', '')} | units: {crs.get('units', '')})")

    if meta["bbox"]:
        b = meta["bbox"]
        print(f"{indent}Extent      : ({b['minx']}, {b['miny']}) → ({b['maxx']}, {b['maxy']})")

    if meta["encoding"]:
        print(f"{indent}Encoding    : {meta['encoding']}")

    if meta["file_size_bytes"] is not None:
        print(f"{indent}File size   : {human_size(meta['file_size_bytes'])}")

    # fields
    if meta["fields"]:
        print(f"\n{indent}Fields ({len(meta['fields'])}):")
        header = f"{'Name':<30} {'Type':<15} {'Nulls':>6}  {'Sample values'}"
        print(f"{indent}  {header}")
        print(f"{indent}  {'-'*80}")
        for f in meta["fields"]:
            name = f["name"][:29]
            ftype = f.get("fiona_type", "")[:14]
            null_info = f"{f.get('null_pct', '?')}%" if "null_pct" in f else "?"
            samples = " | ".join(f.get("sample_values", []))[:60]
            print(f"{indent}  {name:<30} {ftype:<15} {null_info:>6}  {samples}")

    # cleaning flags
    if meta["cleaning_flags"]:
        print(f"\n{indent}Cleaning notes:")
        for flag in meta["cleaning_flags"]:
            print(f"{indent}  {flag}")

    # errors
    if meta["errors"]:
        print(f"\n{indent}⛔ Errors:")
        for err in meta["errors"]:
            print(f"{indent}  {err}")


def print_summary_table(summary_rows: list[dict]) -> None:
    """Print a compact summary table at the end."""
    print("\n" + SEPARATOR)
    print("SUMMARY TABLE")
    print(SEPARATOR)

    if not summary_rows:
        print("No spatial files found.")
        return

    if HAS_TABULATE:
        headers = ["File", "Layer", "Features", "Geometry", "EPSG", "CRS Flag"]
        rows = [
            [
                r["short_path"],
                r["layer"] or "",
                r["feature_count"] if r["feature_count"] is not None else "ERR",
                ", ".join(r["geometry_types"])[:30] or "?",
                r["crs"].get("epsg") or "NONE",
                next((f for f in r["cleaning_flags"] if "CRS" in f or "EPSG" in f or "reproject" in f or "NO CRS" in f), ""),
            ]
            for r in summary_rows
        ]
        print(tabulate(rows, headers=headers, tablefmt="simple"))
    else:
        for r in summary_rows:
            epsg = r["crs"].get("epsg") or "NONE"
            geom = ", ".join(r["geometry_types"])[:25] or "?"
            feat = r["feature_count"] if r["feature_count"] is not None else "ERR"
            layer = f" [{r['layer']}]" if r["layer"] else ""
            print(f"  {r['short_path']}{layer}  |  {feat} features  |  {geom}  |  EPSG:{epsg}")

    total_features = sum(r["feature_count"] or 0 for r in summary_rows)
    print(f"\nTotal layers inspected : {len(summary_rows)}")
    print(f"Total features         : {total_features:,}")


# --- main -----------------------------------------------------------------------

def main(root_path: str) -> None:
    root = Path(root_path).expanduser().resolve()

    if not root.exists():
        print(f"[ERROR] Path does not exist: {root}")
        sys.exit(1)

    print(SEPARATOR)
    print("TerraCiv — GIS Data Inventory")
    print(f"Root      : {root}")
    print(f"Timestamp : {datetime.now().strftime('%Y-%m-%d %H:%M:%S')}")
    print(f"Fiona     : {fiona.__version__}")
    print(f"GeoPandas : {gpd.__version__}")
    print(SEPARATOR)

    spatial_files = find_spatial_files(root)

    if not spatial_files:
        print("No spatial files found. Check the path and file extensions.")
        return

    print(f"Found {len(spatial_files)} spatial file(s) / geodatabase(s).\n")

    summary_rows = []
    tmp_dir = root / "_terraciv_tmp_kmz"  # cleaned up at end

    for file_path in spatial_files:
        rel_path = file_path.relative_to(root)

        # KMZ: extract to temp KML first
        working_path = file_path
        if file_path.suffix.lower() == ".kmz":
            tmp_dir.mkdir(exist_ok=True)
            kml_path = extract_kmz(file_path, tmp_dir / file_path.stem)
            if kml_path:
                working_path = kml_path
            else:
                print(f"\n{SEPARATOR}")
                print(f"FILE: {rel_path}")
                print("  ⛔ Could not extract KML from KMZ")
                continue

        layers = get_layers(working_path)

        for layer_name in layers:
            layer_label = f" [{layer_name}]" if layer_name else ""
            print(f"\n{SEPARATOR}")
            print(f"FILE: {rel_path}{layer_label}")
            print(SEPARATOR)

            try:
                meta = inspect_layer(working_path, layer_name)
                meta["short_path"] = str(rel_path)
                print_layer_report(meta)
                summary_rows.append(meta)
            except Exception as e:
                print(f"  ⛔ Unexpected error: {e}")
                traceback.print_exc()

    # cleanup temp dir
    if tmp_dir.exists():
        import shutil
        shutil.rmtree(tmp_dir, ignore_errors=True)

    print_summary_table(summary_rows)
    print(f"\nDone. Copy this output and paste it to Claude.")


if __name__ == "__main__":
    if len(sys.argv) < 2:
        print(__doc__)
        print("\nUsage: python inventory_gis.py <path_to_gis_root>")
        print('Example: python inventory_gis.py "C:\\GIS\\Greeneville"')
        sys.exit(0)

    main(sys.argv[1])