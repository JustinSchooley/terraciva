"""Make the fake sample tile files in public/data/sample/.

Run from the public-map folder:
    pip install pmtiles mapbox-vector-tile shapely numpy
    python scripts/make-sample-tiles.py

Everything here is invented (SAMPLE-0001 and so on). It exists so the app can be developed and
tested before the real exports are ready. Real data is never committed; see README.md.
"""

import gzip
import math
from pathlib import Path

import mapbox_vector_tile
from pmtiles.tile import Compression, TileType, zxy_to_tileid
from pmtiles.writer import write
from shapely.geometry import box
import numpy as np
import shapely

OUT = Path(__file__).resolve().parent.parent / 'public' / 'data' / 'sample'
MIN_ZOOM, MAX_ZOOM = 10, 17
EXTENT = 4096

# ---- Invented data (longitude, latitude) --------------------------------------------------

# Parcels: a grid of 10 x 8 lots. Zoning follows the column.
PARCEL_ORIGIN = (-82.8340, 36.1600)
LOT_W, LOT_H = 0.0006, 0.00045
parcels = []
n = 0
for row in range(8):
    for col in range(10):
        n += 1
        zone = 'R1' if col < 4 else 'B2' if col < 7 else 'M1'
        use = {'R1': 'Residential', 'B2': 'Commercial', 'M1': 'Industrial'}[zone]
        x0 = PARCEL_ORIGIN[0] + col * LOT_W
        y0 = PARCEL_ORIGIN[1] + row * LOT_H
        parcels.append(
            (
                box(x0, y0, x0 + LOT_W * 0.94, y0 + LOT_H * 0.92),
                {
                    'parcel_id': f'SAMPLE-{n:04d}',
                    'address': f'{100 + n * 2} SAMPLE ST',
                    'zoning': zone,
                    'land_use': use,
                    'acres': round(0.55 + (n % 7) * 0.08, 2),
                },
            )
        )

# Zoning: three vertical bands.
zoning = [
    (box(-82.8350, 36.1595, -82.8316, 36.1645), {'zone': 'R1', 'zone_name': 'R1 Low Density Residential'}),
    (box(-82.8316, 36.1595, -82.8292, 36.1645), {'zone': 'B2', 'zone_name': 'B2 General Business'}),
    (box(-82.8292, 36.1595, -82.8270, 36.1645), {'zone': 'M1', 'zone_name': 'M1 Light Industrial'}),
]

# Wards: two halves.
wards = [
    (box(-82.8370, 36.1580, -82.8310, 36.1670), {'ward': 'Ward 1'}),
    (box(-82.8310, 36.1580, -82.8250, 36.1670), {'ward': 'Ward 2'}),
]

# Flood zones: a strip along the south edge, minimal risk everywhere else.
flood = [
    (box(-82.8370, 36.1580, -82.8250, 36.1597), {'zone': 'AE'}),
    (box(-82.8370, 36.1597, -82.8250, 36.1670), {'zone': 'X'}),
]

LAYERS = {'parcels': parcels, 'zoning': zoning, 'wards': wards, 'flood': flood}
FIELD_TYPES = {
    'parcels': {'parcel_id': 'String', 'address': 'String', 'zoning': 'String', 'land_use': 'String', 'acres': 'Number'},
    'zoning': {'zone': 'String', 'zone_name': 'String'},
    'wards': {'ward': 'String'},
    'flood': {'zone': 'String'},
}

# ---- Tile math ----------------------------------------------------------------------------


def world(lon, lat, z):
    """Longitude and latitude to fractional tile coordinates at zoom z."""
    n = 2**z
    x = (lon + 180) / 360 * n
    y = (1 - math.asinh(math.tan(math.radians(lat))) / math.pi) / 2 * n
    return x, y


def tile_range(bounds, z):
    x0, y1 = world(bounds[0], bounds[1], z)
    x1, y0 = world(bounds[2], bounds[3], z)
    return range(int(x0), int(x1) + 1), range(int(y0), int(y1) + 1)


def encode_tile(layer_name, features, z, tx, ty):
    """One layer's features, clipped to a tile and written in tile units."""

    def to_tile(coords):
        # Longitude/latitude pairs to tile units, all at once.
        count = 2**z
        x = (coords[:, 0] + 180) / 360 * count
        y = (1 - np.arcsinh(np.tan(np.radians(coords[:, 1]))) / np.pi) / 2 * count
        return np.column_stack(((x - tx) * EXTENT, (y - ty) * EXTENT))

    pad = 64  # a little overshoot keeps polygon edges clean at tile borders
    clip = box(-pad, -pad, EXTENT + pad, EXTENT + pad)
    out = []
    for geom, props in features:
        shape = shapely.transform(geom, to_tile).intersection(clip)
        if not shape.is_empty:
            out.append({'geometry': shape, 'properties': props})
    if not out:
        return None
    return mapbox_vector_tile.encode(
        [{'name': layer_name, 'features': out}],
        default_options={'y_coord_down': True, 'extents': EXTENT},
    )


def build(layer_name, features):
    bounds = [
        min(g.bounds[0] for g, _ in features),
        min(g.bounds[1] for g, _ in features),
        max(g.bounds[2] for g, _ in features),
        max(g.bounds[3] for g, _ in features),
    ]
    tiles = {}
    for z in range(MIN_ZOOM, MAX_ZOOM + 1):
        xs, ys = tile_range(bounds, z)
        for tx in xs:
            for ty in ys:
                data = encode_tile(layer_name, features, z, tx, ty)
                if data:
                    tiles[zxy_to_tileid(z, tx, ty)] = gzip.compress(data, mtime=0)

    path = OUT / f'{layer_name}.pmtiles'
    center = ((bounds[0] + bounds[2]) / 2, (bounds[1] + bounds[3]) / 2)
    with write(str(path)) as writer:
        for tile_id in sorted(tiles):  # the format needs tiles in id order
            writer.write_tile(tile_id, tiles[tile_id])
        writer.finalize(
            {
                'version': 3,
                'tile_type': TileType.MVT,
                'tile_compression': Compression.GZIP,
                'min_lon_e7': int(bounds[0] * 1e7),
                'min_lat_e7': int(bounds[1] * 1e7),
                'max_lon_e7': int(bounds[2] * 1e7),
                'max_lat_e7': int(bounds[3] * 1e7),
                'center_zoom': 15,
                'center_lon_e7': int(center[0] * 1e7),
                'center_lat_e7': int(center[1] * 1e7),
            },
            {
                'name': layer_name,
                'vector_layers': [
                    {
                        'id': layer_name,
                        'fields': FIELD_TYPES[layer_name],
                        'minzoom': MIN_ZOOM,
                        'maxzoom': MAX_ZOOM,
                    }
                ],
            },
        )
    print(f'{path.name}: {len(tiles)} tiles, {path.stat().st_size} bytes')


if __name__ == '__main__':
    for name, feats in LAYERS.items():
        build(name, feats)
