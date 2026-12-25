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

if len(sys.argv) > 5:
    # Small roads in the finished areas, cut at every junction so joins are always ends.
    AREAS = [(76.3880, 9.2935, 76.3995, 9.3050), (76.3795, 9.3045, 76.3901, 9.3161), (76.3901, 9.2972, 76.4345, 9.3158)]
    SCALE = 0.365

    def in_areas(point):
        return any(a[0] < point[0] < a[2] and a[1] < point[1] < a[3] for a in AREAS)

    def metres(i):
        return ((nodes[i]['lon'] - 76.388063) * 109900 * SCALE, (nodes[i]['lat'] - 9.3160575) * 110600 * SCALE)

    def samples(ids):
        spots = [metres(i) for i in ids]
        result = []
        for a, b in zip(spots, spots[1:]):
            count = max(1, int(((b[0] - a[0]) ** 2 + (b[1] - a[1]) ** 2) ** 0.5 / 2.0))
            result += [(a[0] + (b[0] - a[0]) * k / count, a[1] + (b[1] - a[1]) * k / count) for k in range(count)]
        return result + [spots[-1]]

    kinds = {'residential', 'unclassified', 'living_street', 'track', 'service'}
    have = set(coast) | set(backwater) | set(highway) | set(connector) | set(coastal_pocket) | set(gravel_spur)
    taken = {799271308, 956609041, 802169798} | {road['way'] for road in side_roads}
    chosen = {}
    for ref, way in sorted(ways.items()):
        tags = way.get('tags', {})
        if tags.get('highway') not in kinds or ref in taken or tags.get('access') == 'private':
            continue
        middle = coordinates(way['nodes'])[len(way['nodes']) // 2]
        if in_areas(middle):
            chosen[ref] = way['nodes']
    # At game scale some streets run too close together for a car and a garden.
    # Longer streets win; one is dropped when much of it runs beside a road already kept.
    GAP = 17.0

    def trail(ids):
        spots = samples(ids)
        result = []
        for a, b in zip(spots, spots[1:]):
            size = ((b[0] - a[0]) ** 2 + (b[1] - a[1]) ** 2) ** 0.5 or 1.0
            result.append((a[0], a[1], (b[0] - a[0]) / size, (b[1] - a[1]) / size))
        return result

    def beside(spot, other):
        close = (spot[0] - other[0]) ** 2 + (spot[1] - other[1]) ** 2 < GAP ** 2
        # A street that carries straight on from another is not beside it.
        offset = abs((spot[0] - other[0]) * other[3] - (spot[1] - other[1]) * other[2])
        return close and offset > 4.0 and abs(spot[2] * other[2] + spot[3] * other[3]) > 0.8

    # Filed by cell, so each spot is only compared with its neighbours.
    laid = {}

    def lay(spots):
        for spot in spots:
            laid.setdefault((int(spot[0] // GAP), int(spot[1] // GAP)), []).append(spot)

    def neighbours(spot):
        x, y = int(spot[0] // GAP), int(spot[1] // GAP)
        return (other for i in (-1, 0, 1) for j in (-1, 0, 1) for other in laid.get((x + i, y + j), ()))

    def inside(spot, outline):
        result = False
        for a, b in zip(outline, outline[1:] + outline[:1]):
            if (a[1] > spot[1]) != (b[1] > spot[1]) and spot[0] < (b[0] - a[0]) * (spot[1] - a[1]) / (b[1] - a[1]) + a[0]:
                result = not result
        return result

    bank = [metres(i) for i in river]
    for road in (coast, backwater, highway, connector, coastal_pocket, gravel_spur):
        lay(trail(road))
    roomy = set()
    for ref in sorted(chosen, key=lambda ref: -len(trail(chosen[ref]))):
        spots = trail(chosen[ref])
        crowded = sum(any(beside(spot, other) for other in neighbours(spot)) for spot in spots)
        # Streets that cross the river need a bridge the game doesn't have.
        wet = sum(inside(spot, bank) for spot in spots)
        if crowded <= 0.4 * len(spots) and wet < 5:
            roomy.add(ref)
            lay(spots)
    chosen = {ref: ids for ref, ids in chosen.items() if ref in roomy}
    uses = {}
    for ids in chosen.values():
        for i in ids:
            uses[i] = uses.get(i, 0) + 1
    pieces = []
    for ref, ids in chosen.items():
        start = 0
        for k in range(1, len(ids)):
            if k == len(ids) - 1 or uses[ids[k]] > 1 or ids[k] in have:
                piece = ids[start:k + 1]
                # Parts that lie on a road the game already has are not repeated.
                if not all(i in have for i in piece):
                    pieces.append((ref, piece))
                start = k
    # Keep only what can be reached from the loop.
    reached, kept = set(have), []
    while True:
        more = [p for p in pieces if p not in kept and (p[1][0] in reached or p[1][-1] in reached)]
        if not more:
            break
        for piece in more:
            kept.append(piece)
            reached.update((piece[1][0], piece[1][-1]))
    lanes = {
        'attribution': result['attribution'],
        'license': result['license'],
        'ways': {str(ref): ways[ref]['version'] for ref in sorted({p[0] for p in kept})},
        'lanes': [{
            'way': ref,
            'dirt': ways[ref]['tags'].get('surface') in ('unpaved', 'dirt') or ways[ref]['tags']['highway'] == 'track',
            'joins': [piece[0] in have, piece[-1] in have],
            'points': coordinates(piece),
        } for ref, piece in kept],
        # Middle, longest edge direction and size of each mapped building.
        'buildings': [],
    }
    # Paddies and farmland stay open.
    lanes['fields'] = []
    for ref, way in sorted(ways.items()):
        tags = way.get('tags', {})
        if way['nodes'][0] != way['nodes'][-1] or ref in {item['way'] for item in scenery['paddies']}:
            continue
        if tags.get('landuse') in ('paddy', 'farmland', 'meadow', 'recreation_ground') or tags.get('natural') in ('grassland',):
            outline = coordinates(way['nodes'][:-1])
            if any(in_areas(p) for p in outline):
                lanes['fields'].append({'way': ref, 'wet': tags.get('landuse') == 'paddy' or tags.get('natural') == 'wetland', 'points': outline})
                lanes['ways'][str(ref)] = way['version']
    for ref, way in sorted(ways.items()):
        if 'building' not in way.get('tags', {}) or way['nodes'][0] != way['nodes'][-1]:
            continue
        outline = coordinates(way['nodes'][:-1])
        middle = [sum(p[k] for p in outline) / len(outline) for k in (0, 1)]
        if in_areas(middle):
            east, north = 109900, 110600
            edges = [((b[0] - a[0]) * east, (b[1] - a[1]) * north) for a, b in zip(outline, outline[1:] + outline[:1])]
            longest = max(edges, key=lambda e: e[0] ** 2 + e[1] ** 2)
            doubled = sum(a[0] * b[1] - b[0] * a[1] for a, b in zip([[(p[0] - middle[0]) * east, (p[1] - middle[1]) * north] for p in outline], [[(p[0] - middle[0]) * east, (p[1] - middle[1]) * north] for p in outline[1:] + outline[:1]]))
            lanes['buildings'].append({'at': [round(c, 7) for c in middle], 'edge': [round(c, 2) for c in longest], 'area': round(abs(doubled) / 2)})
    Path(sys.argv[5]).write_text(json.dumps(lanes, separators=(',', ':')) + '\n')
