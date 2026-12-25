extends RefCounted

const DATA := "res://assets/maps/north_alappuzha/roads.json"
const POCKET_DATA := "res://assets/maps/north_alappuzha/pocket_roads.json"
const ORIGIN_LON := 76.388063
const ORIGIN_LAT := 9.3160575
const MAP_SCALE := 0.365
const ROAD_Y := 0.12
const CONNECTOR_HALF_WIDTH := 2.35
const TARGET_SPACING := 2.2

var ring := PackedVector3Array()
var connector := PackedVector3Array()
var coastal_pocket := PackedVector3Array()
var gravel_spur := PackedVector3Array()
var pocket_junctions: Array[int] = []
var gravel_junction := 0
var shore := PackedVector2Array()
var river := PackedVector2Array()
var bridges: Array[Dictionary] = []
var junctions: Array[int] = []
var connector_junctions: Array[int] = []
var widths := PackedFloat32Array()
var kind := PackedInt32Array()
var spacing := 0.0
var length := 0.0


func load_network() -> void:
	var map: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(DATA))
	var line := PackedVector3Array()
	var starts: Array[Vector3] = []
	for road: Dictionary in map.roads:
		var points := project_line(road.points)
		starts.append(points[0])
		for i in range(0, points.size() - 1):
			line.append(points[i])
	ring = smooth_path(resample(line, true), true)
	for start in starts:
		junctions.append(nearest_index(start))
	spacing = path_length(ring, true) / ring.size()
	for bridge: Dictionary in map.bridges:
		var ends := project_line(bridge.ends)
		var index := nearest_index(ends[0].lerp(ends[1], 0.5))
		bridges.append({"name": bridge.name, "index": index, "half_span": maxf(3.0, ends[0].distance_to(ends[1]) * 0.54), "height": float(bridge.height)})
	for i in ring.size():
		var section := 0 if i < junctions[1] else (1 if i < junctions[2] else 2)
		kind.append(section)
		var width := float([3.15, 2.95, 4.5][section])
		for boundary in junctions:
			if wrapped_distance(i, boundary) < 20.0:
				width = maxf(width, 3.35 + 0.4 * (1.0 - smoothstep(3.0, 20.0, wrapped_distance(i, boundary))))
		widths.append(width)
		var height := ROAD_Y
		for bridge in bridges:
			var from_middle := wrapped_distance(i, bridge.index)
			var half_span: float = bridge.half_span
			height = maxf(height, ROAD_Y + float(bridge.height) * (1.0 - smoothstep(half_span, half_span + 36.0, from_middle)))
		ring[i].y = height
	length = path_length(ring, true)

	var side_road := project_line(map.connector)
	connector_junctions = [nearest_index(side_road[0]), nearest_index(side_road[-1])]
	side_road[0] = ring[connector_junctions[0]]
	side_road[-1] = ring[connector_junctions[1]]
	connector = smooth_path(resample(side_road, false), false)
	load_pocket_roads()
	shore = flatten(project_line(map.shore))
	river = flatten(project_line(map.river))


func load_pocket_roads() -> void:
	var data: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(POCKET_DATA))
	var coast := project_line(data.coastal_pocket)
	pocket_junctions = [nearest_index(coast[0]), nearest_index(coast[-1])]
	coast[0] = ring[pocket_junctions[0]]
	coast[-1] = ring[pocket_junctions[1]]
	coastal_pocket = smooth_path(resample(coast, false), false)
	var spur := project_line(data.unpaved_spur)
	gravel_junction = closest_index(connector, spur[0])
	spur[0] = connector[gravel_junction]
	gravel_spur = smooth_path(resample(spur, false), false)


func project_line(values: Array) -> PackedVector3Array:
	var result := PackedVector3Array()
	for pair: Array in values:
		var east := (float(pair[0]) - ORIGIN_LON) * 109_900.0 * MAP_SCALE
		var south := (float(pair[1]) - ORIGIN_LAT) * -110_600.0 * MAP_SCALE
		result.append(Vector3(east, ROAD_Y, south))
	return result


func flatten(values: PackedVector3Array) -> PackedVector2Array:
	var flat := PackedVector2Array()
	for p in values:
		flat.append(Vector2(p.x, p.z))
	return flat


func path_length(points: PackedVector3Array, closed: bool) -> float:
	var result := points[-1].distance_to(points[0]) if closed else 0.0
	for i in range(1, points.size()):
		result += points[i - 1].distance_to(points[i])
	return result


func resample(points: PackedVector3Array, closed: bool) -> PackedVector3Array:
	var span := path_length(points, closed)
	var intervals := ceili(span / TARGET_SPACING)
	var output := PackedVector3Array()
	var segment := 0
	var advanced := 0.0
	for i in intervals:
		var walk := span * float(i) / intervals
		while segment < points.size() - (1 if closed else 2):
			var segment_length := points[segment].distance_to(points[(segment + 1) % points.size()])
			if advanced + segment_length > walk:
				break
			advanced += segment_length
			segment += 1
		var a := points[segment]
		var b := points[(segment + 1) % points.size()]
		output.append(a.move_toward(b, walk - advanced))
	if not closed:
		output.append(points[-1])
	return output


func smooth_path(points: PackedVector3Array, closed: bool) -> PackedVector3Array:
	var result := points.duplicate()
	for pass_index in 2:
		var before := result.duplicate()
		for i in range(0 if closed else 1, before.size() if closed else before.size() - 1):
			var prev := before[posmod(i - 1, before.size())]
			var next := before[(i + 1) % before.size()]
			result[i] = before[i] * 0.52 + (prev + next) * 0.24
	return result


func nearest_index(point: Vector3) -> int:
	return closest_index(ring, point)


func closest_index(points: PackedVector3Array, point: Vector3) -> int:
	var closest := 0
	var lowest := INF
	for i in points.size():
		var p := points[i]
		var distance := Vector2(point.x - p.x, point.z - p.z).length_squared()
		if distance < lowest:
			lowest = distance
			closest = i
	return closest


func wrapped_distance(a: int, b: int) -> float:
	var steps := absi(a - b)
	return mini(steps, ring.size() - steps) * spacing


func lateral(points: PackedVector3Array, index: int, closed: bool) -> Vector3:
	var prev := posmod(index - 1, points.size()) if closed else maxi(0, index - 1)
	var next := (index + 1) % points.size() if closed else mini(index + 1, points.size() - 1)
	return Vector3.UP.cross(points[next] - points[prev]).normalized()


func shore_x(z: float) -> float:
	var nearest_x := shore[0].x
	var closest := INF
	for i in range(shore.size() - 1):
		var a := shore[i]
		var b := shore[i + 1]
		if z >= minf(a.y, b.y) and z <= maxf(a.y, b.y) and not is_equal_approx(a.y, b.y):
			return lerpf(a.x, b.x, (z - a.y) / (b.y - a.y))
		if absf(a.y - z) < closest:
			closest = absf(a.y - z)
			nearest_x = a.x
	return nearest_x
