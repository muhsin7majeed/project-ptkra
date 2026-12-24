extends Control

const PANEL_SIZE := Vector2(224, 224)

var road := PackedVector2Array()
var shortcut := PackedVector2Array()
var branches: Array[PackedVector2Array] = []
var lower := Vector2.ZERO
var shift := Vector2.ZERO
var scale_factor := 1.0
var player := Vector2.ZERO
var destination := Vector2.ZERO
var show_destination := false
var pickup := true


func configure(ring: PackedVector3Array, connector: PackedVector3Array, pocket_roads: Array[PackedVector3Array]) -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	lower = xz(ring[0])
	var upper := lower
	for point: Vector3 in ring:
		lower = lower.min(xz(point))
		upper = upper.max(xz(point))
	var extent := upper - lower
	scale_factor = minf((PANEL_SIZE.x - 32.0) / extent.x, (PANEL_SIZE.y - 54.0) / extent.y)
	shift = Vector2(PANEL_SIZE.x * 0.5, (PANEL_SIZE.y - 24.0) * 0.5) - extent * scale_factor * 0.5
	for i in range(0, ring.size(), 4):
		road.append(project_point(ring[i]))
	road.append(road[0])
	for i in range(0, connector.size(), 4):
		shortcut.append(project_point(connector[i]))
	shortcut.append(project_point(connector[-1]))
	for road_points in pocket_roads:
		var branch := PackedVector2Array()
		for point in road_points:
			branch.append(project_point(point))
		branches.append(branch)


func update_positions(where: Vector3, target: Vector3, show_target: bool, at_pickup: bool) -> void:
	player = project_point(where).clamp(Vector2(8, 8), Vector2(PANEL_SIZE.x - 8, PANEL_SIZE.y - 30))
	destination = project_point(target)
	show_destination = show_target
	pickup = at_pickup
	queue_redraw()


func _draw() -> void:
	if road.is_empty():
		return
	draw_rect(Rect2(Vector2.ZERO, PANEL_SIZE), Color("182421e8"))
	draw_polyline(road, Color("d0c6ad"), 2.5, true)
	draw_polyline(shortcut, Color("91b4a5"), 2.5, true)
	for branch in branches:
		draw_polyline(branch, Color("e5b480"), 1.7, true)
	var color := Color("ffe09b") if pickup else Color("a8f0dd")
	if show_destination:
		draw_circle(destination, 10.0, Color("25322d"), true, -1.0, true)
		draw_circle(destination, 7.0, color, false, 2.0, true)
	draw_circle(player, 3.5, Color.WHITE, true, -1.0, true)
	var font := ThemeDB.fallback_font
	draw_string(font, Vector2(12, 23), "N ↑", HORIZONTAL_ALIGNMENT_LEFT, -1, 15, Color("d0c6ad"))
	draw_string(font, Vector2(12, PANEL_SIZE.y - 10), "● You", HORIZONTAL_ALIGNMENT_LEFT, -1, 15, Color.WHITE)
	if show_destination:
		draw_string(font, Vector2(106, PANEL_SIZE.y - 10), "○ Pickup" if pickup else "○ Drop-off", HORIZONTAL_ALIGNMENT_LEFT, -1, 15, color)


func project_point(point: Vector3) -> Vector2:
	return shift + (xz(point) - lower) * scale_factor


func xz(point: Vector3) -> Vector2:
	return Vector2(point.x, point.z)
