"""Cut one car out of Comrade1280's Generic passenger car pack GLB.

Usage: extract_pack_car.py pack.glb "Compact Body" 1.0 out.glb [--keep-cabin]
The pack's stand-in cabin (a flat lid, seats and a left-hand wheel) is dropped so
the game can fit its own cockpit, unless --keep-cabin asks for a traffic car. The result faces +Z with Y up, stands on Y = 0 and has separate body, glass,
front and rear lamp and wheel nodes. Geometry and textures are not resampled.
"""

import json
import struct
import sys
from pathlib import Path

UNIT = 0.001  # The pack is modelled in millimetres.
FORMATS = {5121: 'B', 5123: 'H', 5125: 'I', 5126: 'f'}
WIDTH = {'SCALAR': 1, 'VEC2': 2, 'VEC3': 3, 'VEC4': 4}

source, wanted, size, output = Path(sys.argv[1]).read_bytes(), sys.argv[2], float(sys.argv[3]), Path(sys.argv[4])
length = struct.unpack('<I', source[12:16])[0]
pack = json.loads(source[20:20 + length])
blob = source[28 + length:]
nodes = pack['nodes']
parents = {child: i for i, node in enumerate(nodes) for child in node.get('children', [])}


def matrix(node):
    if 'matrix' in node:
        m = node['matrix']
        return [[m[c * 4 + r] for c in range(4)] for r in range(4)]
    x, y, z, w = node.get('rotation', [0, 0, 0, 1])
    s = node.get('scale', [1, 1, 1])
    t = node.get('translation', [0, 0, 0])
    r = [[1 - 2 * (y * y + z * z), 2 * (x * y - z * w), 2 * (x * z + y * w)],
         [2 * (x * y + z * w), 1 - 2 * (x * x + z * z), 2 * (y * z - x * w)],
         [2 * (x * z - y * w), 2 * (y * z + x * w), 1 - 2 * (x * x + y * y)]]
    return [[r[i][k] * s[k] for k in range(3)] + [t[i]] for i in range(3)] + [[0, 0, 0, 1]]


def multiply(a, b):
    return [[sum(a[i][k] * b[k][j] for k in range(4)) for j in range(4)] for i in range(4)]


def world(index):
    result = matrix(nodes[index])
    while index in parents:
        index = parents[index]
        result = multiply(matrix(nodes[index]), result)
    return result


def inverse(m):
    a = [m[i][:3] for i in range(3)]
    d = sum(a[0][i] * (a[1][(i + 1) % 3] * a[2][(i + 2) % 3] - a[1][(i + 2) % 3] * a[2][(i + 1) % 3]) for i in range(3))
    inv = [[(a[(j + 1) % 3][(i + 1) % 3] * a[(j + 2) % 3][(i + 2) % 3] - a[(j + 1) % 3][(i + 2) % 3] * a[(j + 2) % 3][(i + 1) % 3]) / d for j in range(3)] for i in range(3)]
    t = [-sum(inv[i][k] * m[k][3] for k in range(3)) for i in range(3)]
    return [inv[i] + [t[i]] for i in range(3)] + [[0, 0, 0, 1]]


def apply(m, p, w=1.0):
    return [sum(m[i][k] * p[k] for k in range(3)) + m[i][3] * w for i in range(3)]


def read(accessor):
    a = pack['accessors'][accessor]
    view = pack['bufferViews'][a['bufferView']]
    count, width, kind = a['count'], WIDTH[a['type']], FORMATS[a['componentType']]
    start = view.get('byteOffset', 0) + a.get('byteOffset', 0)
    step = view.get('byteStride') or width * struct.calcsize(kind)
    return [struct.unpack_from('<%d%s' % (width, kind), blob, start + i * step) for i in range(count)]


body = next(i for i, node in enumerate(nodes) if node.get('name') == wanted)
# The pack's cars point along their local -Y with Z up.
to_car = multiply([[size * UNIT, 0, 0, 0], [0, 0, size * UNIT, 0], [0, -size * UNIT, 0, 0], [0, 0, 0, 1]], inverse(world(body)))

out = {'asset': {'version': '2.0', 'generator': 'tools/extract_pack_car.py', 'copyright': 'Comrade1280, CC BY 4.0', 'extras': pack['asset'].get('extras', {})},
       'scene': 0, 'scenes': [{'nodes': [0]}], 'nodes': [{'name': 'Model', 'children': []}],
       'meshes': [], 'accessors': [], 'bufferViews': [], 'materials': [], 'textures': [], 'images': [], 'samplers': pack.get('samplers', [])}
data = bytearray()
materials, textures = {}, {}


def store(raw, **extra):
    while len(data) % 4:
        data.append(0)
    out['bufferViews'].append({'buffer': 0, 'byteOffset': len(data), 'byteLength': len(raw), **extra})
    data.extend(raw)
    return len(out['bufferViews']) - 1


def texture(index):
    if index not in textures:
        entry = dict(pack['textures'][index])
        image = pack['images'][entry['source']]
        view = pack['bufferViews'][image['bufferView']]
        start = view.get('byteOffset', 0)
        out['images'].append({'mimeType': image['mimeType'], 'name': image.get('name', ''), 'bufferView': store(blob[start:start + view['byteLength']])})
        entry['source'] = len(out['images']) - 1
        out['textures'].append(entry)
        textures[index] = len(out['textures']) - 1
    return textures[index]


def material(index):
    if index not in materials:
        def remap(value):
            if isinstance(value, dict):
                return {k: (texture(v) if k == 'index' else remap(v)) for k, v in value.items()}
            return value
        out['materials'].append(remap(pack['materials'][index]))
        materials[index] = len(out['materials']) - 1
    return materials[index]


def attribute(values, kind, bounds=False):
    raw = b''.join(struct.pack('<%df' % len(v), *v) for v in values)
    entry = {'bufferView': store(raw, target=34962), 'componentType': 5126, 'count': len(values), 'type': kind}
    if bounds:
        entry['min'] = [min(v[i] for v in values) for i in range(3)]
        entry['max'] = [max(v[i] for v in values) for i in range(3)]
    out['accessors'].append(entry)
    return len(out['accessors']) - 1


def unit(v):
    size_of = sum(c * c for c in v) ** 0.5 or 1.0
    return [c / size_of for c in v]


def load(index):
    """All primitives of a node, in car space."""
    place = multiply(to_car, world(index))
    parts = []
    for primitive in pack['meshes'][nodes[index]['mesh']]['primitives']:
        fields = primitive['attributes']
        parts.append({
            'points': [apply(place, p) for p in read(fields['POSITION'])],
            'normals': [unit(apply(place, n, 0.0)) for n in read(fields['NORMAL'])],
            'uv': read(fields['TEXCOORD_0']) if 'TEXCOORD_0' in fields else None,
            'faces': [i[0] for i in read(primitive['indices'])],
            'material': primitive['material'],
        })
    return parts


def add(name, parts, centre=(0, 0, 0), keep=lambda triangle: True):
    primitives = []
    for part in parts:
        faces = []
        for i in range(0, len(part['faces']), 3):
            triangle = part['faces'][i:i + 3]
            if keep([part['points'][k] for k in triangle]):
                faces += triangle
        if not faces:
            continue
        order = {old: new for new, old in enumerate(dict.fromkeys(faces))}
        attributes = {
            'POSITION': attribute([[part['points'][k][a] - centre[a] for a in range(3)] for k in order], 'VEC3', True),
            'NORMAL': attribute([part['normals'][k] for k in order], 'VEC3'),
        }
        if part['uv']:
            attributes['TEXCOORD_0'] = attribute([part['uv'][k] for k in order], 'VEC2')
        raw = b''.join(struct.pack('<I', order[k]) for k in faces)
        out['accessors'].append({'bufferView': store(raw, target=34963), 'componentType': 5125, 'count': len(faces), 'type': 'SCALAR'})
        primitives.append({'attributes': attributes, 'indices': len(out['accessors']) - 1, 'material': material(part['material'])})
    out['meshes'].append({'name': name, 'primitives': primitives})
    out['nodes'].append({'name': name, 'mesh': len(out['meshes']) - 1, 'translation': list(centre)})
    out['nodes'][0]['children'].append(len(out['nodes']) - 1)


pieces = {nodes[i]['name'].rsplit('_', 2)[1]: load(i) for i in nodes[body]['children']}
points = [p for part in pieces['Body'] for p in part['points']]
half = max(abs(p[0]) for p in points)
front, back = max(p[2] for p in points), min(p[2] for p in points)
wheels = {}
for i, node in enumerate(nodes):
    if not node.get('name', '').startswith('Wheel_') or 'children' not in node or 'mesh' in node:
        continue
    parts = [part for child in node['children'] if 'mesh' in nodes[child] for part in load(child)]
    if not parts:
        continue
    cloud = [p for part in parts for p in part['points']]
    middle = [(min(p[a] for p in cloud) + max(p[a] for p in cloud)) / 2 for a in range(3)]
    if abs(middle[0]) < half and back < middle[2] < front and abs(middle[1]) < 1.0:
        # +X is the car's left when it faces +Z.
        wheels[('f' if middle[2] > 0 else 'r') + ('l' if middle[0] > 0 else 'r')] = (parts, middle, min(p[1] for p in cloud))
assert len(wheels) == 4, sorted(wheels)
drop = min(low for _, _, low in wheels.values())
for parts in list(pieces.values()) + [w[0] for w in wheels.values()]:
    for part in parts:
        for point in part['points']:
            point[1] -= drop


def cabin_filler(part):
    """Triangles of the stand-in cabin. They share one dark patch of the texture."""
    corner, parent = {}, []

    def root(x):
        while parent[x] != x:
            parent[x] = parent[parent[x]]
            x = parent[x]
        return x

    spots = []
    for point in part['points']:
        key = tuple(round(c, 4) for c in point)
        if key not in corner:
            corner[key] = len(parent)
            parent.append(len(parent))
        spots.append(corner[key])
    triangles = [part['faces'][i:i + 3] for i in range(0, len(part['faces']), 3)]
    for a, b, c in triangles:
        parent[root(spots[b])] = root(spots[a])
        parent[root(spots[c])] = root(spots[a])
    groups = {}
    for triangle in triangles:
        groups.setdefault(root(spots[triangle[0]]), []).append(triangle)
    inside = lambda k: abs(part['points'][k][0]) < half * 0.86 and part['points'][k][1] > top * 0.5 and back * 0.62 < part['points'][k][2] < front * 0.5
    steering = next(g for g in groups.values() if len(g) == 60 and all(inside(k) for t in g for k in t))
    patch = [sum(part['uv'][k][a] for t in steering for k in t) / (3 * len(steering)) for a in (0, 1)]
    dark = lambda k: all(abs(part['uv'][k][a] - patch[a]) < 0.06 for a in (0, 1))
    shell = max(groups.values(), key=len)
    dropped = set()
    for group in groups.values():
        for t in group:
            if group is shell:
                if all(dark(k) and part['points'][k][1] < top * 0.72 for k in t):
                    normal = sum(part['normals'][k][1] for k in t) / 3
                    middle = [sum(part['points'][k][a] for k in t) / 3 for a in range(3)]
                    if normal > 0.35 and middle[1] > top * 0.45 and back * 0.9 < middle[2] < front * 0.75:
                        dropped.add(tuple(t))
            elif len(group) <= 60 and all(inside(k) and dark(k) for g in group for k in g):
                dropped.add(tuple(t))
    return dropped


top = max(p[1] for p in points)
for part in pieces['Body']:
    filler = set() if '--keep-cabin' in sys.argv else cabin_filler(part)
    kept = [part['faces'][i:i + 3] for i in range(0, len(part['faces']), 3)]
    print('dropped', len(filler), 'of', len(kept), 'triangles')
    part['faces'] = [k for t in kept if tuple(t) not in filler for k in t]
add('body', pieces['Body'])
add('glass', pieces['Glass'])
add('lamps_front', pieces['Optics'], keep=lambda t: sum(p[2] for p in t) > 0)
add('lamps_rear', pieces['Optics'], keep=lambda t: sum(p[2] for p in t) <= 0)
for name, (parts, middle, _) in sorted(wheels.items()):
    add('wheel_' + name, parts, (middle[0], middle[1] - drop, middle[2]))

out['buffers'] = [{'byteLength': len(data)}]
text = json.dumps(out, separators=(',', ':')).encode()
text += b' ' * (-len(text) % 4)
data += b'\0' * (-len(data) % 4)
output.parent.mkdir(parents=True, exist_ok=True)
output.write_bytes(struct.pack('<4sII', b'glTF', 2, 28 + len(text) + len(data)) + struct.pack('<I4s', len(text), b'JSON') + text + struct.pack('<I4s', len(data), b'BIN\0') + data)
print(output.name, 'size %.2f x %.2f x %.2f' % (half * 2, max(p[1] for p in points), front - back), {n: [round(c, 3) for c in w[1]] for n, w in wheels.items()}, 'MB %.1f' % (output.stat().st_size / 1e6), [i['name'] for i in out['images']])
