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
