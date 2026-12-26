extends SceneTree

# Where roads meet, each patch of ground belongs to one of them. Two surfaces at
# the same height would flicker, and a surface facing down lets wheels through.
const CELL := 4.0
const MESHES := ["NetworkRoad", "CoastalPocketRoad", "GravelSpur", "LaneRoads", "DirtLanes"]
var failed := false
var cells := {}


func _initialize() -> void:
	call_deferred("run")


func run() -> void:
	var world := preload("res://scenes/world/north_alappuzha.tscn").instantiate()
	world.get_node("Audio").free()
	world.car_choice = {"id": "ace", "registered": true}
	world.career_mode = true
	root.add_child(world)
	await physics_frame
	var layout = world.layout
	var down := 0
	for label: String in MESHES:
		var part := world.find_child(label, true, false) as MeshInstance3D
		check(part != null, "%s is missing." % label)
		var faces := part.mesh.get_faces()
		for i in range(0, faces.size(), 3):
			var triangle := [faces[i], faces[i + 1], faces[i + 2], label]
			if (faces[i + 2] - faces[i]).cross(faces[i + 1] - faces[i]).y < 0.0:
				down += 1
			var box := AABB(faces[i], Vector3.ZERO).expand(faces[i + 1]).expand(faces[i + 2])
			for x in range(floori(box.position.x / CELL), floori(box.end.x / CELL) + 1):
				for z in range(floori(box.position.z / CELL), floori(box.end.z / CELL) + 1):
					cells.get_or_add(Vector2i(x, z), []).append(triangle)
	check(down == 0, "%d road triangles face down." % down)
	# Look all around every place where roads meet.
	var joins: Array[Vector3] = [layout.connector[0], layout.connector[-1], layout.coastal_pocket[0], layout.coastal_pocket[-1], layout.gravel_spur[0]]
	for road: Dictionary in layout.exits + layout.side_roads:
		joins.append(road.points[0])
	for lane: Dictionary in layout.lanes:
		joins.append(lane.points[0])
		joins.append(lane.points[-1])
	var looked := 0
	var shared := 0
	var worst := ""
	for join in joins:
		for x in range(-10, 11, 2):
			for z in range(-10, 11, 2):
				var spot := join + Vector3(x + 0.37, 0, z + 0.41)
				looked += 1
				var roads := roads_at(spot)
				if roads.size() > 1:
					shared += 1
					worst = "%s at %.1f, %.1f" % [roads, spot.x, spot.z]
	check(shared <= looked / 2000, "%d of %d places have two roads: %s." % [shared, looked, worst])
	check(world.get_node("Humps").count > 40, "Only %d side roads have a hump." % world.get_node("Humps").count)
	if not failed:
		print("Road joins passed: %d places, %d shared, %d humps." % [looked, shared, world.get_node("Humps").count])
	world.free()
	quit(int(failed))


# The different roads on top of each other here, at nearly the same height.
func roads_at(spot: Vector3) -> Array:
	var found := []
	var heights: Array[float] = []
	for triangle: Array in cells.get(Vector2i(floori(spot.x / CELL), floori(spot.z / CELL)), []):
		var hit: Variant = Geometry3D.ray_intersects_triangle(Vector3(spot.x, 30, spot.z), Vector3.DOWN, triangle[0], triangle[1], triangle[2])
		if hit != null and not triangle[3] in found and heights.all(func(y: float) -> bool: return absf(y - hit.y) < 0.15):
			found.append(triangle[3])
			heights.append(hit.y)
	return found


func check(condition: bool, message: String) -> void:
	if not condition:
		failed = true
		push_error(message)
		print(message)
