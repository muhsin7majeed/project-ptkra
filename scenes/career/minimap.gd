extends Control

# Clicking the map opens the big one.
signal opened

const RADIUS := 98.0
const ZOOM := 0.62
const REACH := 230.0

var roads: Array[PackedVector2Array] = []
var closed_roads: Array[PackedVector2Array] = []
var lanes: Array[PackedVector2Array] = []
var lane_bounds: Array[Rect2] = []
var waters: Array[PackedVector2Array] = []
var graph: AStar2D
var route := PackedVector2Array()
var target := Vector2.INF
var pickup := true
var car: Node3D
var refresh := 0.0
var chart: ArrayMesh


func setup(world: Node3D) -> void:
	car = world.get_node("Car")
	custom_minimum_size = Vector2.ONE * RADIUS * 2.0
	size = custom_minimum_size
	mouse_filter = Control.MOUSE_FILTER_STOP
	mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	tooltip_text = "Open the map (M)"
	clip_children = CanvasItem.CLIP_CHILDREN_AND_DRAW
	var map: RefCounted = world.road_map()
	graph = map.graph
	roads = map.roads
	closed_roads = map.closed_roads
	lanes = map.lanes
	lane_bounds = map.lane_bounds
	waters = map.waters
	var face := Control.new()
	face.name = "Face"
	face.size = size
	face.mouse_filter = Control.MOUSE_FILTER_IGNORE
	face.draw.connect(draw_face.bind(face))
	add_child(face)
	chart = make_chart()
	var rim := Control.new()
	rim.size = size
	rim.mouse_filter = Control.MOUSE_FILTER_IGNORE
	rim.draw.connect(draw_rim.bind(rim))
	add_child(rim)


func _has_point(point: Vector2) -> bool:
	return point.distance_to(size * 0.5) < RADIUS


func _gui_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		opened.emit()
		accept_event()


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
	return measure(route)


static func measure(line: PackedVector2Array) -> float:
	return preload("res://scenes/world/road_map.gd").length(line)


func _draw() -> void:
	draw_circle(size * 0.5, RADIUS, Color("5d7f58"), true, -1.0, true)


# The whole map is one shape, made once; each frame only turns and moves it.
func draw_face(face: Control) -> void:
	var pose := car.get_global_transform_interpolated()
	var here := Vector2(pose.origin.x, pose.origin.z)
	# Heading up: the car's forward axis points to the top of the map.
	var turn := -PI * 0.5 - atan2(pose.basis.z.z, pose.basis.z.x)
	var view := Transform2D(turn, Vector2.ONE * ZOOM, 0.0, size * 0.5) * Transform2D(0.0, -here)
	face.draw_set_transform_matrix(view)
	face.draw_mesh(chart, null)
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


# What never changes: the car's arrow in the middle and the rim.
func draw_rim(rim: Control) -> void:
	var middle := size * 0.5
	rim.draw_colored_polygon([middle + Vector2(0, -11), middle + Vector2(8, 9), middle + Vector2(0, 4.5), middle + Vector2(-8, 9)], Color("1c2628"))
	rim.draw_colored_polygon([middle + Vector2(0, -8), middle + Vector2(5.6, 6.5), middle + Vector2(0, 3), middle + Vector2(-5.6, 6.5)], Color.WHITE)
	rim.draw_arc(middle, RADIUS - 1.5, 0.0, TAU, 72, Color("14201fe0"), 4.0, true)


func make_chart() -> ArrayMesh:
	var points := PackedVector2Array()
	var colours := PackedColorArray()
	for water in waters:
		for index in Geometry2D.triangulate_polygon(water):
			points.append(water[index])
			colours.append(Color("4c8193"))
	for line in closed_roads:
		add_line(points, colours, line, Color("a9ab9c"), 6.0)
	for pass_ in [[lanes, "39423f", 7.0], [lanes, "d6cdb2", 5.0], [roads, "39423f", 11.0], [roads, "e9e4d2", 8.0]]:
		for line: PackedVector2Array in pass_[0]:
			add_line(points, colours, line, Color(pass_[1]), pass_[2])
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = points
	arrays[Mesh.ARRAY_COLOR] = colours
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays, [], {}, Mesh.ARRAY_FLAG_USE_2D_VERTICES)
	return mesh


static func add_line(points: PackedVector2Array, colours: PackedColorArray, line: PackedVector2Array, colour: Color, width: float) -> void:
	var sides := PackedVector2Array()
	for i in line.size():
		var way := (line[mini(i + 1, line.size() - 1)] - line[maxi(i - 1, 0)]).normalized().orthogonal() * width * 0.5
		sides.append(line[i] + way)
		sides.append(line[i] - way)
	for i in range(0, sides.size() - 2, 2):
		points.append_array([sides[i], sides[i + 1], sides[i + 3], sides[i], sides[i + 3], sides[i + 2]])
		for k in 6:
			colours.append(colour)


# Only the part of the route near the car needs drawing.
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
