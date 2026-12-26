extends RefCounted

const DATA := "res://assets/maps/north_alappuzha/roads.json"
const POCKET_DATA := "res://assets/maps/north_alappuzha/pocket_roads.json"
const ORIGIN_LON := 76.388063
const ORIGIN_LAT := 9.3160575
const MAP_SCALE := 0.365
const ROAD_Y := 0.12
const CONNECTOR_HALF_WIDTH := 2.35
const TARGET_SPACING := 2.2
const EDGE_DATA := "res://assets/maps/north_alappuzha/surroundings.json"
const EDGE_MARGIN := 70.0
const LANE_DATA := "res://assets/maps/north_alappuzha/lanes.json"
const LANE_HALF_WIDTH := 1.95
const LANE_Y := ROAD_Y
const HUMP_HEIGHT := 0.055
const HUMP_LENGTH := 1.3
const SPILLWAY_DECK := 1.7
# Shops and houses between the road and the estuary need this much ground.
const ESTUARY_SETBACK := 24.0
const HIGHWAY_HALF_WIDTH := 8.2
const OLD_HIGHWAY_HALF := 3.9 # The two-lane road still in use through the works.

var ring := PackedVector3Array()
var connector := PackedVector3Array()
var coastal_pocket := PackedVector3Array()
var gravel_spur := PackedVector3Array()
var pocket_junctions: Array[int] = []
var gravel_junction := 0
var shore := PackedVector2Array()
var river := PackedVector2Array()
var river_cells := {}
var bridges: Array[Dictionary] = []
var junctions: Array[int] = []
var connector_junctions: Array[int] = []
var widths := PackedFloat32Array() # Everything cleared for the road.
var paved := PackedFloat32Array() # The asphalt within it.
var kind := PackedInt32Array()
var exits: Array[Dictionary] = []
var side_roads: Array[Dictionary] = []
var lanes: Array[Dictionary] = []
var lane_cells := {}
var lane_mouths := {}
var humps := {} # Inverse frames by 12 m square; +Z runs along the road.
var sites: Array[Dictionary] = [] # Plots kept for landmarks, pumps and the dealer.
var backwaters: Array[PackedVector2Array] = []
var shallows: Array[PackedVector2Array] = []
var boundary := PackedVector2Array()
var backwater_bounds: Array[Rect2] = []
var shallow_bounds: Array[Rect2] = []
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
	paved = widths.duplicate()

	var side_road := project_line(map.connector)
	connector_junctions = [nearest_index(side_road[0]), nearest_index(side_road[-1])]
	side_road[0] = ring[connector_junctions[0]]
	side_road[-1] = ring[connector_junctions[1]]
	connector = smooth_path(resample(side_road, false), false)
	load_pocket_roads()
	shore = flatten(project_line(map.shore))
	river = flatten(project_line(map.river))
	# Squares within reach of a bank, so most lane points skip the search.
	for i in river.size():
		var near := Rect2(river[i], Vector2.ZERO).expand(river[i - 1]).grow(4.5)
		for x in range(floori(near.position.x / 16.0), floori(near.end.x / 16.0) + 1):
			for y in range(floori(near.position.y / 16.0), floori(near.end.y / 16.0) + 1):
				river_cells[Vector2i(x, y)] = true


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


func load_surroundings() -> void:
	load_lanes()
	var data: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(EDGE_DATA))
	var outline := PackedVector2Array()
	for i in range(0, ring.size(), 6):
		outline.append(Vector2(ring[i].x, ring[i].z))
	for candidate in Geometry2D.offset_polygon(outline, EDGE_MARGIN, Geometry2D.JOIN_ROUND):
		if candidate.size() > boundary.size():
			boundary = candidate
	# NH66 is a divided road. It narrows at both ends to meet the two-lane junctions.
	for i in range(junctions[2], ring.size()):
		var from_end := mini(i - junctions[2], ring.size() - i)
		widths[i] = maxf(widths[i], lerpf(widths[i], HIGHWAY_HALF_WIDTH, smoothstep(6.0, 26.0, from_end)))
	widen_boundary()
	for exit: Dictionary in data.exits:
		exits.append(continuation(exit.name, exit.points, junctions[int(exit.junction)], 4.5 if exit.highway else 3.15, true))
	for road: Dictionary in data.side_roads:
		var points := project_line(road.points)
		side_roads.append(continuation("Side road %d" % int(road.way), road.points, nearest_index(points[0]), 2.35, false))
	# The coastline in the snapshot stops here. Carry it on at the same distance from NH66.
	var north: PackedVector3Array = exits[0].points
	var gap := shore[0].x - north[closest_z(north, shore[0].y)].x
	for point in north:
		if point.z < shore[0].y - 8.0:
			shore.insert(0, Vector2(point.x + gap, point.z))
	var coast := PackedVector2Array()
	for i in range(0, junctions[1], 3):
		coast.append(Vector2(ring[i].x, ring[i].z))
	var land := Geometry2D.offset_polyline(coast, ESTUARY_SETBACK, Geometry2D.JOIN_ROUND, Geometry2D.END_ROUND)
	for ring_data: Array in data.rivers:
		var pieces: Array[PackedVector2Array] = [flatten(project_line(ring_data))]
		for dry in land:
			var kept: Array[PackedVector2Array] = []
			for piece in pieces:
				for part in Geometry2D.clip_polygons(piece, dry):
					if not Geometry2D.is_polygon_clockwise(part):
						kept.append(part)
			pieces = kept
		backwaters.append_array(pieces)
	for pond: Dictionary in data.ponds:
		add_shallow(flatten(project_line(pond.points)))
	for stream: Dictionary in data.streams:
		add_stream(flatten(project_line(stream.points)))
	sites = preload("res://scenes/world/site_plan.gd").plots(self)
	lay_old_highway()
	backwater_bounds = bounds_of(backwaters)
	shallow_bounds = bounds_of(shallows)


func load_lanes() -> void:
	var data: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(LANE_DATA))
	for lane: Dictionary in data.lanes:
		var line := project_line(lane.points)
		var joins: Array[int] = [-1, -1]
		for end in 2:
			var tip := line[0] if end == 0 else line[-1]
			var i := nearest_index(tip)
			# Where the bridge is overhead, the lane stays on the ground and passes under it.
			if lane.joins[end] and ring[i].y < 0.4 and Vector2(ring[i].x - tip.x, ring[i].z - tip.z).length() < 4.0:
				joins[end] = i
				line[0 if end == 0 else line.size() - 1] = ring[i]
		var points := resample(line, false)
		for i in range(1, points.size() - 1):
			points[i] = off_river(points[i])
		points = smooth_path(points, false)
		for i in points.size():
			points[i].y = LANE_Y
		if meets_ramp(points):
			continue
		var index := lanes.size()
		lanes.append({"points": points, "dirt": lane.dirt, "joins": joins, "way": int(lane.way)})
		for end in 2:
			for k in (6 if joins[end] >= 0 else 0):
				var mouth := points[mini(k, points.size() - 1)] if end == 0 else points[maxi(0, points.size() - 1 - k)]
				lane_mouths.get_or_add(Vector2i(floori(mouth.x / 12.0), floori(mouth.z / 12.0)), []).append(mouth)
		for point in points:
			var cell := Vector2i(floori(point.x / 12.0), floori(point.z / 12.0))
			for x in range(-1, 2):
				for z in range(-1, 2):
					var key := cell + Vector2i(x, z)
					if not lane_cells.has(key):
						lane_cells[key] = PackedVector3Array()
					lane_cells[key].append(point)


# A few streets run into the slope of a bridge, where there is no room beneath.
func meets_ramp(points: PackedVector3Array) -> bool:
	for point in points:
		# Slopes end 36 m beyond a bridge's span, so skip everything else.
		if not bridges.any(func(bridge: Dictionary) -> bool: return Vector2(ring[bridge.index].x - point.x, ring[bridge.index].z - point.z).length() < bridge.half_span + 50.0):
			continue
		var i := nearest_index(point)
		if ring[i].y > 0.3 and ring[i].y < 2.7 and Vector2(ring[i].x - point.x, ring[i].z - point.z).length() < widths[i] + LANE_HALF_WIDTH + 0.6:
			return true
	return false


# Real lanes hug the bank. Ours are wider for their scale, so step back a little.
func off_river(point: Vector3) -> Vector3:
	var flat := Vector2(point.x, point.z)
	var wet := Geometry2D.is_point_in_polygon(flat, river)
	if not wet and not river_cells.has(Vector2i(floori(flat.x / 16.0), floori(flat.y / 16.0))):
		return point
	var bank := river[0]
	for i in river.size():
		var near := Geometry2D.get_closest_point_to_segment(flat, river[i - 1], river[i])
		if near.distance_squared_to(flat) < bank.distance_squared_to(flat):
			bank = near
	var gap := bank.distance_to(flat)
	if gap > 4.2 and not wet:
		return point
	var away := (bank - flat if wet else flat - bank).normalized()
	flat = bank + away * 4.2
	return Vector3(flat.x, point.y, flat.y)


# Distance from a lane's centre line, for points within about 12 m of one.
func lane_gap(site: Vector3) -> float:
	var closest := INF
	for point: Vector3 in lane_cells.get(Vector2i(floori(site.x / 12.0), floori(site.z / 12.0)), PackedVector3Array()):
		closest = minf(closest, Vector2(site.x - point.x, site.z - point.z).length())
	return closest


# NH66 keeps its old two lanes through the works. Bridges are finished to full
# width, and so is the road where others join it.
func lay_old_highway() -> void:
	paved = widths.duplicate()
	var joins: Array[int] = connector_junctions.duplicate()
	for road: Dictionary in side_roads:
		joins.append(nearest_index(road.points[0]))
	for i in range(junctions[2], ring.size()):
		var works := smoothstep(14.0, 34.0, mini(i - junctions[2], ring.size() - i)) * (1.0 - smoothstep(ROAD_Y + 0.02, ROAD_Y + 0.5, ring[i].y))
		for join in joins:
			works *= smoothstep(20.0, 34.0, wrapped_distance(i, join))
		paved[i] = lerpf(widths[i], OLD_HIGHWAY_HALF, works)


func on_site(point: Vector3, padding: float) -> bool:
	for site in sites:
		var local: Vector3 = site.inverse * point
		if absf(local.x) < site.width * 0.5 + padding and local.z < 1.0 + padding and local.z > -site.depth - padding:
			return true
	return false


# Lanes flare by 1.6 m where they meet the loop.
func at_lane_mouth(site: Vector3, padding: float) -> bool:
	var cell := Vector2i(floori(site.x / 12.0), floori(site.z / 12.0))
	for x in range(-1, 2):
		for z in range(-1, 2):
			for mouth: Vector3 in lane_mouths.get(cell + Vector2i(x, z), []):
				if Vector2(site.x - mouth.x, site.z - mouth.z).length() < LANE_HALF_WIDTH + 2.5 + padding:
					return true
	return false


func hump_shape(along: float) -> float:
	return HUMP_HEIGHT * maxf(0.0, cos(along / HUMP_LENGTH * PI)) if absf(along) < HUMP_LENGTH * 0.5 else 0.0


# How far a speed hump lifts whatever stands here.
func hump_lift(point: Vector3) -> float:
	var cell := Vector2i(floori(point.x / 12.0), floori(point.z / 12.0))
	for x in range(-1, 2):
		for z in range(-1, 2):
			for frame: Transform3D in humps.get(cell + Vector2i(x, z), []):
				var local := frame * point
				if absf(local.x) < 3.4 and absf(local.z) < HUMP_LENGTH * 0.5:
					return hump_shape(local.z)
	return 0.0


# Lanes that leave the loop carry the playable area with them.
func widen_boundary() -> void:
	# Some lanes only touch the area through others, so go round until none is left out.
	for turn in 6:
		var grew := false
		for lane in lanes:
			var leaves := false
			for point in lane.points:
				leaves = leaves or not Geometry2D.is_point_in_polygon(Vector2(point.x, point.z), boundary)
			if not leaves:
				continue
			for part in Geometry2D.offset_polyline(flatten(lane.points), 42.0, Geometry2D.JOIN_ROUND, Geometry2D.END_ROUND):
				for merged in Geometry2D.merge_polygons(boundary, part):
					if not Geometry2D.is_polygon_clockwise(merged) and area(merged) > area(boundary) + 1.0:
						boundary = merged
						grew = true
		if not grew:
			break
	# Leave out the odd lane that still can't be reached from inside.
	lanes = lanes.filter(func(lane: Dictionary) -> bool: return Array(lane.points).all(func(point: Vector3) -> bool: return Geometry2D.is_point_in_polygon(Vector2(point.x, point.z), boundary)))


func area(polygon: PackedVector2Array) -> float:
	var sum := 0.0
	for i in polygon.size():
		sum += polygon[i - 1].cross(polygon[i])
	return absf(sum) * 0.5


func bounds_of(waters: Array[PackedVector2Array]) -> Array[Rect2]:
	var result: Array[Rect2] = []
	for water in waters:
		var bounds := Rect2(water[0], Vector2.ZERO)
		for point in water:
			bounds = bounds.expand(point)
		result.append(bounds)
	return result


func continuation(label: String, line: Array, junction: int, half_width: float, main: bool) -> Dictionary:
	var points := project_line(line)
	points[0] = ring[junction]
	points = smooth_path(resample(points, false), false)
	if label == "NH66 north":
		raise_spillway(points)
	var block := 1
	while Geometry2D.is_point_in_polygon(Vector2(points[block].x, points[block].z), boundary):
		block += 1
	return {"name": label, "points": points, "half_width": half_width, "main": main, "block": block}


func raise_spillway(points: PackedVector3Array) -> void:
	var walked := 0.0
	for i in range(1, points.size()):
		walked += Vector2(points[i].x - points[i - 1].x, points[i].z - points[i - 1].z).length()
		points[i].y = ROAD_Y + SPILLWAY_DECK * smoothstep(6.0, 40.0, walked) * (1.0 - smoothstep(170.0, 215.0, walked))


func closest_z(points: PackedVector3Array, z: float) -> int:
	var closest := 0
	for i in points.size():
		if absf(points[i].z - z) < absf(points[closest].z - z):
			closest = i
	return closest


func add_shallow(outline: PackedVector2Array) -> void:
	if Geometry2D.is_polygon_clockwise(outline):
		outline.reverse()
	var centre := Vector2.ZERO
	for point in outline:
		centre += point / outline.size()
	# Detailed stretches have their own ponds and lots.
	var i := nearest_index(Vector3(centre.x, 0, centre.y))
	var margin := 34.0 if i < 530 else 9.0
	for point in outline:
		var at := Vector3(point.x, 0, point.y)
		if lane_gap(at) < LANE_HALF_WIDTH + 1.5:
			return
		var near := nearest_index(at)
		if Vector2(ring[near].x, ring[near].z).distance_to(point) < margin or point.x < shore_x(point.y) + 10.0:
			return
		near = closest_index(connector, at)
		if Vector2(connector[near].x, connector[near].z).distance_to(point) < 45.0:
			return
		for road: Dictionary in exits + side_roads:
			near = closest_index(road.points, at)
			if Vector2(road.points[near].x, road.points[near].z).distance_to(point) < 7.0:
				return
		for spur: PackedVector3Array in [gravel_spur, coastal_pocket]:
			near = closest_index(spur, at)
			if Vector2(spur[near].x, spur[near].z).distance_to(point) < 14.0:
				return
	shallows.append(outline)


func add_stream(line: PackedVector2Array) -> void:
	for shape in Geometry2D.offset_polyline(line, 1.3, Geometry2D.JOIN_ROUND, Geometry2D.END_BUTT):
		if not Geometry2D.is_polygon_clockwise(shape):
			shallows.append(shape)


func in_deep_water(point: Vector2) -> bool:
	return Geometry2D.is_point_in_polygon(point, river) or in_any_water(backwaters, backwater_bounds, point)


func is_wet(point: Vector2) -> bool:
	return in_deep_water(point) or in_any_water(shallows, shallow_bounds, point)


func in_any_water(waters: Array[PackedVector2Array], bounds: Array[Rect2], point: Vector2) -> bool:
	for i in waters.size():
		if bounds[i].has_point(point) and Geometry2D.is_point_in_polygon(point, waters[i]):
			return true
	return false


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
	# Samples are 2.2 m apart, so a point within three samples of a coarse one is at
	# most 7 m nearer. Only refine around coarse samples that could still win.
	var coarse := PackedFloat32Array()
	var best := INF
	for i in range(0, points.size(), 6):
		var distance := Vector2(point.x - points[i].x, point.z - points[i].z).length()
		coarse.append(distance)
		best = minf(best, distance)
	var closest := 0
	var lowest := INF
	for k in coarse.size():
		if coarse[k] > best + 14.5:
			continue
		for i in range(maxi(0, k * 6 - 5), mini(points.size(), k * 6 + 6)):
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
