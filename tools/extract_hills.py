#!/usr/bin/env python3
"""Writes assets/maps/hills/climb.json: one real hill road and the ground around it.

Road: OpenStreetMap way 222678352, near Vagamon. Heights: AWS Terrain Tiles
(SRTM at this place). Real size, not the home map's 0.365, because hairpins would
become tighter than a car can turn.
Usage: tools/extract_hills.py   (needs curl-like network access and ImageMagick)
"""
import json, math, pathlib, subprocess, urllib.parse, urllib.request

WAY, START, LENGTH = 222678352, 6240.0, 2300.0
AGENT = {"User-Agent": "ptkr-map-tools/0.1", "Accept": "*/*"}
TILES = "https://s3.amazonaws.com/elevation-tiles-prod/terrarium/{}/{}/{}.png"
OUT = pathlib.Path(__file__).parent.parent / "assets/maps/hills/climb.json"


def fetch(url):
    return urllib.request.urlopen(urllib.request.Request(url, headers=AGENT), timeout=60).read()


class Heights:
    def __init__(self, zoom):
        self.zoom, self.tiles = zoom, {}

    def pixel(self, x, y):
        key = x // 256, y // 256
        if key not in self.tiles:
            png = fetch(TILES.format(self.zoom, *key))
            self.tiles[key] = subprocess.run(["magick", "png:-", "-depth", "8", "rgb:-"], input=png, capture_output=True, check=True).stdout
        data, at = self.tiles[key], ((y % 256) * 256 + x % 256) * 3
        return data[at] * 256 + data[at + 1] + data[at + 2] / 256 - 32768

    def at(self, lat, lon):
        size = 256 << self.zoom
        x = (lon + 180) / 360 * size - 0.5
        y = (1 - math.asinh(math.tan(math.radians(lat))) / math.pi) / 2 * size - 0.5
        i, j, u, v = int(x), int(y), x % 1, y % 1
        p = self.pixel
        return (p(i, j) * (1 - u) + p(i + 1, j) * u) * (1 - v) + (p(i, j + 1) * (1 - u) + p(i + 1, j + 1) * u) * v


def main():
    query = urllib.parse.urlencode({"data": f"[out:json];way({WAY});out geom;"})
    line = json.loads(fetch("https://overpass-api.de/api/interpreter?" + query))["elements"][0]["geometry"]
    lat0, lon0 = line[0]["lat"], line[0]["lon"]
    east = 111320 * math.cos(math.radians(lat0))
    points = [((p["lon"] - lon0) * east, (p["lat"] - lat0) * -110600) for p in line]
    road, walked = [], 0.0
    for a, b in zip(points, points[1:]):
        if START <= walked <= START + LENGTH:
            road.append(a)
        walked += math.dist(a, b)
    centre = [(min(p[k] for p in road) + max(p[k] for p in road)) / 2 for k in (0, 1)]
    road = [[round(p[0] - centre[0], 2), round(p[1] - centre[1], 2)] for p in road]
    result = {"attribution": "Road © OpenStreetMap contributors, ODbL. Heights: AWS Terrain Tiles, SRTM data courtesy of the U.S. Geological Survey.", "way": WAY, "road": road}
    reach = max(max(abs(p[0]), abs(p[1])) for p in road)
    for name, zoom, step, half in (("near", 14, 10.0, reach + 260.0), ("far", 11, 120.0, 9000.0)):
        source, count = Heights(zoom), int(half * 2 / step) + 1
        rows = [[source.at(lat0 - (centre[1] - half + j * step) / 110600, lon0 + (centre[0] - half + i * step) / east) for i in range(count)] for j in range(count)]
        result[name] = {"step": step, "half": half, "count": count, "decimetres": [round(h * 10) for row in rows for h in row]}
        print(name, count, "square,", round(min(map(min, rows))), "to", round(max(map(max, rows))), "m")
    OUT.parent.mkdir(parents=True, exist_ok=True)
    OUT.write_text(json.dumps(result, separators=(",", ":")))
    print(len(road), "road points,", OUT.stat().st_size // 1024, "KB")


main()
