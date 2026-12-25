"""Extract the selected PTKR road and water outlines from an OSM API map.json snapshot."""

import json
import sys
from pathlib import Path


source = json.loads(Path(sys.argv[1]).read_text())
nodes = {item['id']: item for item in source['elements'] if item['type'] == 'node'}
ways = {item['id']: item for item in source['elements'] if item['type'] == 'way'}
used = set()


def coordinates(ids):
    return [[nodes[i]['lon'], nodes[i]['lat']] for i in ids]


def section(way, first, last):
    used.add(way)
    ids = ways[way]['nodes']
    a, b = ids.index(first), ids.index(last)
    return ids[a:b + 1] if a <= b else ids[b:a + 1][::-1]


def join(*parts):
    result = list(parts[0])
    for part in parts[1:]:
        assert result[-1] == part[0], (result[-1], part[0])
        result.extend(part[1:])
    return result


def walk(start, references):
    result = [start]
    for ref in references:
        ids = ways[ref]['nodes']
        end = ids[-1] if ids[0] == result[-1] else ids[0]
        assert end != result[-1] and result[-1] in (ids[0], ids[-1]), ref
        result = join(result, section(ref, result[-1], end))
    return result


coast = section(50924262, 649345105, 5973794358)
backwater = walk(coast[-1], [636915488, 636915486, 632716321, 622285442, 622285441, 445461321])
highway = join(
    section(254643078, backwater[-1], 12286253819),
    walk(12286253819, [1450280305, 1450280306, 622275271, 622275270, 254643076]),
    section(1183962514, 334547002, coast[0]),
)
connector = section(622283790, 5878064479, 5878076487)
assert connector[0] in backwater and connector[-1] in highway

shore = section(356571588, 3619686416, 10994955550) + walk(5820326448, [356571587, 732382722, 834317175])
used.add(332872272)
river = ways[332872272]['nodes'][:-1]

bridges = []
for ref, name, clearance in [
    (636915486, 'Kumarakodi Bridge', 3.3),
    (622285441, 'Pallana canal bridge', 1.35),
    (622275271, 'Karuvatta canal bridge', 1.35),
    (254643076, 'Thottappally Bridge', 2.8),
]:
    ids = ways[ref]['nodes']
    bridges.append({'name': name, 'ends': coordinates([ids[0], ids[-1]]), 'height': clearance})

result = {
    'attribution': '© OpenStreetMap contributors',
    'license': 'https://opendatacommons.org/licenses/odbl/1-0/',
    'bounds': source['bounds'],
    'ways': {str(ref): ways[ref]['version'] for ref in sorted(used)},
    'roads': [
        {'name': 'Coastal road', 'points': coordinates(coast)},
        {'name': 'Kumarakodi road', 'points': coordinates(backwater)},
        {'name': 'NH66 return', 'points': coordinates(highway)},
    ],
    'connector': coordinates(connector),
    'shore': coordinates(shore),
    'river': coordinates(river),
    'bridges': bridges,
}
output = Path(sys.argv[2])
output.parent.mkdir(parents=True, exist_ok=True)
output.write_text(json.dumps(result, indent=None, separators=(',', ':')) + '\n')

if len(sys.argv) > 3:
    coast_entry, coast_join, coast_exit = 649345087, 7475077308, 649345090
    spur_entry = 5878076111
    assert coast_entry in coast and coast_exit in coast and spur_entry in connector
    coastal_pocket = join(section(799271308, coast_entry, coast_join), section(956609041, coast_join, coast_exit))
    gravel_spur = section(802169798, spur_entry, 7503407571)
    branch_data = {
        'attribution': result['attribution'],
        'license': result['license'],
        'ways': {str(ref): ways[ref]['version'] for ref in (799271308, 956609041, 802169798)},
        'coastal_pocket': coordinates(coastal_pocket),
        'unpaved_spur': coordinates(gravel_spur),
    }
    Path(sys.argv[3]).write_text(json.dumps(branch_data, indent=2) + '\n')

if len(sys.argv) > 4:
    # Roads and water around the loop, so the district does not stop at its edge.
    WEST, EAST, SOUTH, NORTH = 76.366, 76.446, 9.246, 9.337
    scenery = json.loads((Path(__file__).parents[1] / 'assets/maps/north_alappuzha/kanakaalipalam_scenery.json').read_text())
    taken = {item['way'] for item in scenery['ponds'] + scenery['paddies']} | {332872272}
    used = set()

    def way_from(ref, start):
        """Follow a way from a node on the loop to the end that leaves the loop."""
        used.add(ref)
        ids = ways[ref]['nodes']
        at = ids.index(start)
        return ids[at:] if at < len(ids) - 1 else ids[::-1]

    def clip(points):
        """Cut a closed outline to the district rectangle."""
        for axis, limit, sign in [(0, WEST, 1), (0, EAST, -1), (1, SOUTH, 1), (1, NORTH, -1)]:
            result = []
            for a, b in zip(points, points[1:] + points[:1]):
                inside_a, inside_b = (a[axis] - limit) * sign >= 0, (b[axis] - limit) * sign >= 0
                if inside_a:
                    result.append(a)
                if inside_a != inside_b:
                    share = (limit - a[axis]) / (b[axis] - a[axis])
                    result.append([round(a[k] + (b[k] - a[k]) * share, 7) for k in (0, 1)])
            points = result
        return points

    def outer_rings(relation):
        parts = [ways[m['ref']]['nodes'] for m in relation['members'] if m['type'] == 'way' and m['role'] != 'inner']
        used.update(m['ref'] for m in relation['members'] if m['type'] == 'way' and m['role'] != 'inner')
        rings = []
        while parts:
            ring = list(parts.pop(0))
            while ring[0] != ring[-1]:
                part = next(p for p in parts if ring[-1] in (p[0], p[-1]))
                parts.remove(part)
                ring.extend(part[1:] if part[0] == ring[-1] else part[-2::-1])
            rings.append(ring)
        return rings

    north = join(section(1183962514, coast[0], ways[1183962514]['nodes'][-1]))
    north = join(north, walk(north[-1], [254643080, 1450002780, 1355631276]))
    exits = [
        {'name': 'NH66 north', 'junction': 0, 'highway': True, 'points': coordinates(north)},
        {'name': 'Coastal road south', 'junction': 1, 'highway': False, 'points': coordinates(way_from(50924262, coast[-1]))},
        {'name': 'NH66 south', 'junction': 2, 'highway': True, 'points': coordinates(section(254643078, backwater[-1], ways[254643078]['nodes'][0]))},
    ]
    loop_nodes = set(coast) | set(backwater) | set(highway)
    side_roads = []
    for ref in [623243168, 796371021, 621616394, 450525457]:
        start = next(i for i in ways[ref]['nodes'] if i in loop_nodes)
        nodes_out = way_from(ref, start)
        if ref == 621616394:
            nodes_out = join(nodes_out, walk(nodes_out[-1], [445421252]))
        side_roads.append({'way': ref, 'points': coordinates(nodes_out)})
    rivers = []
    for relation in source['elements']:
        if relation['type'] == 'relation' and relation['id'] in (16004176, 16004177):
            rivers += [clip(coordinates(ring[:-1])) for ring in outer_rings(relation)]
    for ref in (378864556, 378864557):
        used.add(ref)
        rivers.append(clip(coordinates(ways[ref]['nodes'][:-1])))
    ponds, streams = [], []
    for ref, way in sorted(ways.items()):
        tags = way.get('tags', {})
        points = coordinates(way['nodes'])
        if not all(WEST < x < EAST and SOUTH < y < NORTH for x, y in points):
            continue
        if tags.get('natural') == 'water' and points[0] == points[-1] and ref not in taken | used:
            ponds.append({'way': ref, 'points': points[:-1]})
            used.add(ref)
        elif tags.get('waterway') == 'stream' or ref in (1032543375, 1278686331, 1097440035):
            streams.append({'way': ref, 'points': points})
            used.add(ref)
    surroundings = {
        'attribution': result['attribution'],
        'license': result['license'],
        'ways': {str(ref): ways[ref]['version'] for ref in sorted(used)},
        'exits': exits,
        'side_roads': side_roads,
        'rivers': [ring for ring in rivers if len(ring) > 2],
        'ponds': ponds,
        'streams': streams,
    }
    Path(sys.argv[4]).write_text(json.dumps(surroundings, separators=(',', ':')) + '\n')
