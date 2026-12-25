extends RefCounted

# Every drivable road as flat lines, and a graph that finds the way along them.
const REACH := 230.0

var roads: Array[PackedVector2Array] = []
var closed_roads: Array[PackedVector2Array] = []
var lanes: Array[PackedVector2Array] = []
var lane_bounds: Array[Rect2] = []
var waters: Array[PackedVector2Array] = []
var graph := AStar2D.new()
var lane_ends := {}
var ring_size := 0
var minor_size := 0


func _init(layout: RefCounted) -> void:
	var ring: PackedVector2Array = layout.flatten(layout.ring)
	connect_road(ring, true)
	ring.append(ring[0])
	roads = [ring]
	for line: PackedVector3Array in [layout.connector, layout.coastal_pocket, layout.gravel_spur]:
		var flat: PackedVector2Array = layout.flatten(line)
		connect_road(flat, false)
		roads.append(flat)
	ring_size = layout.ring.size()
	minor_size = graph.get_point_count() - ring_size
	for lane: Dictionary in layout.lanes:
		var flat: PackedVector2Array = layout.flatten(lane.points)
		connect_lane(flat, lane.joins)
		lanes.append(flat)
		var bounds := Rect2(flat[0], Vector2.ZERO)
		for point in flat:
			bounds = bounds.expand(point)
		lane_bounds.append(bounds.grow(REACH))
	for road: Dictionary in layout.exits + layout.side_roads:
		closed_roads.append(layout.flatten(road.points))
	for outline: PackedVector2Array in [layout.river] + layout.backwaters:
		waters.append(outline)


func path(from: Vector2, to: Vector2) -> PackedVector2Array:
	return graph.get_point_path(graph.get_closest_point(from), graph.get_closest_point(to))


static func length(line: PackedVector2Array) -> float:
	var total := 0.0
	for i in range(1, line.size()):
		total += line[i - 1].distance_to(line[i])
	return total


func connect_road(points: PackedVector2Array, closed: bool) -> void:
	var first := graph.get_point_count()
	for i in points.size():
		var id := graph.get_available_point_id()
		# Side roads share their end points with the road they leave.
		var join := graph.get_closest_point(points[i]) if first > 0 and (i == 0 or i == points.size() - 1) else -1
		graph.add_point(id, points[i])
		if i > 0:
			graph.connect_points(id, id - 1)
		if join >= 0 and join < first and graph.get_point_position(join).distance_to(points[i]) < 4.0:
			graph.connect_points(id, join)
	if closed:
		graph.connect_points(first, first + points.size() - 1)


# Lanes know which ends meet the loop. One that passes under the bridge does not,
# however close the deck above it is.
func connect_lane(points: PackedVector2Array, joins: Array[int]) -> void:
	var first := graph.get_available_point_id()
	# Lanes can also leave the connector or the two older side lanes.
	var beside: Array[int] = [-1, -1]
	for end in 2:
		var tip := points[0] if end == 0 else points[-1]
		var near := graph.get_closest_point(tip)
		if near >= ring_size and near < ring_size + minor_size and graph.get_point_position(near).distance_to(tip) < 4.0:
			beside[end] = near
	for i in points.size():
		graph.add_point(first + i, points[i])
		if i > 0:
			graph.connect_points(first + i, first + i - 1)
	for end in 2:
		var id := first if end == 0 else first + points.size() - 1
		if joins[end] >= 0:
			graph.connect_points(id, joins[end])
			continue
		if beside[end] >= 0:
			graph.connect_points(id, beside[end])
		var corner := Vector2i((points[0] if end == 0 else points[-1]).round())
		if lane_ends.has(corner):
			graph.connect_points(id, lane_ends[corner])
		else:
			lane_ends[corner] = id
