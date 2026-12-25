extends RefCounted

# Taxi stops for career fares, named after mapped junctions and landmarks.
# A stop is a widened bay on the loop, or the edge of a small street.
const LIST: Array[Dictionary] = [
	{"name": "Thottappally Coast", "ring": 78},
	{"name": "Thottappally Lane", "pocket": true},
	{"name": "Kumarakodi West", "ring": 383},
	{"name": "Kumarakodi Road", "ring": 566},
	{"name": "Pallana East", "ring": 742},
	{"name": "Thyveedu Junction", "ring": 903},
	{"name": "High School Junction", "ring": 1177},
	{"name": "Kaduvankulangara", "ring": 1276},
	{"name": "Karuvatta", "ring": 1470},
	{"name": "Vazhiyambalam", "ring": 1542},
	{"name": "Kannukalipalam", "ring": 1806},
	{"name": "Thottappally NH66", "ring": 1919},
	{"name": "Kalpakavadi", "ring": 1990},
	{"name": "Kanakaalipalam", "near": Vector2(773, 341)},
	{"name": "Kumaranasan Memorial", "near": Vector2(350, 597)},
	{"name": "Karakkadu", "near": Vector2(1112, 514)},
	{"name": "Karuvatta Health Centre", "near": Vector2(1541, 330)},
	{"name": "Karuvatta East", "near": Vector2(1869, 273)},
]


static func ring_stops() -> Array[int]:
	var found: Array[int] = []
	for stop in LIST:
		if stop.has("ring"):
			found.append(stop.ring)
	return found


# Bays face along the road with the kerb on their -X side.
static func bays(world: Node3D) -> Array[Transform3D]:
	var result: Array[Transform3D] = []
	for stop in LIST:
		if stop.has("ring"):
			result.append(world.bay_at(stop.ring))
		elif stop.has("pocket"):
			result.append(world.pocket_dropoff_bay())
		else:
			result.append(street_bay(world.layout, stop.near))
	return result


static func street_bay(layout: RefCounted, near: Vector2) -> Transform3D:
	var best := INF
	var road := PackedVector3Array()
	var half := 0.0
	var index := 0
	var streets: Array = [[layout.connector, layout.CONNECTOR_HALF_WIDTH]]
	for lane: Dictionary in layout.lanes:
		streets.append([lane.points, layout.LANE_HALF_WIDTH])
	for street: Array in streets:
		var points: PackedVector3Array = street[0]
		for i in range(2, points.size() - 2):
			var gap := near.distance_squared_to(Vector2(points[i].x, points[i].z))
			if gap < best:
				best = gap
				road = points
				half = street[1]
				index = i
	var across: Vector3 = layout.lateral(road, index, false)
	return Transform3D(Basis(across, Vector3.UP, across.cross(Vector3.UP)), road[index] - across * (half - 1.0))
