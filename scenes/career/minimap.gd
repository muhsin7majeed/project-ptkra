extends Control

const RADIUS := 98.0
const ZOOM := 0.62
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
var route := PackedVector2Array()
var target := Vector2.INF
var pickup := true
var car: Node3D
var refresh := 0.0


func setup(world: Node3D) -> void:
	car = world.get_node("Car")
	var layout = world.layout
	custom_minimum_size = Vector2.ONE * RADIUS * 2.0
	size = custom_minimum_size
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	clip_children = CanvasItem.CLIP_CHILDREN_AND_DRAW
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
	var face := Control.new()
	face.name = "Face"
	face.size = size
	face.mouse_filter = Control.MOUSE_FILTER_IGNORE
	face.draw.connect(draw_face.bind(face))
	add_child(face)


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


func set_target(point: Vector3, at_pickup: bool) -> void:
	var flat := Vector2(point.x, point.z)
	pickup = at_pickup
	if flat != target:
		target = flat
		refresh = 0.0


func clear_target() -> void:
	target = Vector2.INF
	route = PackedVector2Array()


func _process(delta: float) -> void:
	refresh -= delta
	if refresh <= 0.0 and target != Vector2.INF:
		refresh = 0.7
		var here := Vector2(car.position.x, car.position.z)
		route = graph.get_point_path(graph.get_closest_point(here), graph.get_closest_point(target))
	$Face.queue_redraw()


func route_length() -> float:
	var total := 0.0
	for i in range(1, route.size()):
		total += route[i - 1].distance_to(route[i])
	return total


func _draw() -> void:
	draw_circle(size * 0.5, RADIUS, Color("5d7f58"), true, -1.0, true)


func draw_face(face: Control) -> void:
	var pose := car.get_global_transform_interpolated()
	var here := Vector2(pose.origin.x, pose.origin.z)
	# Heading up: the car's forward axis points to the top of the map.
	var turn := -PI * 0.5 - atan2(pose.basis.z.z, pose.basis.z.x)
	var view := Transform2D(turn, Vector2.ONE * ZOOM, 0.0, size * 0.5) * Transform2D(0.0, -here)
	face.draw_set_transform_matrix(view)
	for water in waters:
		face.draw_colored_polygon(water, Color("4c8193"))
	for line in closed_roads:
		stroke(face, line, here, Color("a9ab9c"), 6.0)
	for i in lanes.size():
		if lane_bounds[i].has_point(here):
			stroke(face, lanes[i], here, Color("39423f"), 7.0)
	for i in lanes.size():
		if lane_bounds[i].has_point(here):
			stroke(face, lanes[i], here, Color("d6cdb2"), 5.0)
	for line in roads:
		stroke(face, line, here, Color("39423f"), 11.0)
		stroke(face, line, here, Color("e9e4d2"), 8.0)
	var color := Color("ffc93c") if pickup else Color("5fe0b7")
	if target != Vector2.INF:
		stroke(face, route, here, color, 6.0)
	face.draw_set_transform_matrix(Transform2D.IDENTITY)
	var middle := size * 0.5
	if target != Vector2.INF:
		var pin := view * target - middle
		pin = middle + pin.limit_length(RADIUS - 13.0)
		face.draw_circle(pin, 8.5, Color("1c2628"), true, -1.0, true)
		face.draw_circle(pin, 6.0, color, true, -1.0, true)
	face.draw_colored_polygon([middle + Vector2(0, -11), middle + Vector2(8, 9), middle + Vector2(0, 4.5), middle + Vector2(-8, 9)], Color("1c2628"))
	face.draw_colored_polygon([middle + Vector2(0, -8), middle + Vector2(5.6, 6.5), middle + Vector2(0, 3), middle + Vector2(-5.6, 6.5)], Color.WHITE)
	face.draw_arc(middle, RADIUS - 1.5, 0.0, TAU, 72, Color("14201fe0"), 4.0, true)


# Only the part of a long road near the car needs drawing.
func stroke(face: Control, line: PackedVector2Array, here: Vector2, color: Color, width: float) -> void:
	var piece := PackedVector2Array()
	for point in line:
		if point.distance_squared_to(here) < REACH * REACH:
			piece.append(point)
			continue
		if piece.size() > 1:
			face.draw_polyline(piece, color, width)
		piece.clear()
	if piece.size() > 1:
		face.draw_polyline(piece, color, width)
