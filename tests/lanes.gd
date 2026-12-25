extends SceneTree

var failed := false


func _initialize() -> void:
	call_deferred("run")


func run() -> void:
	var world := preload("res://scenes/world/north_alappuzha.tscn").instantiate()
	world.get_node("Audio").free()
	world.career_mode = true
	root.add_child(world)
	await physics_frame
	await physics_frame
	var layout = world.layout
	var space: PhysicsDirectSpaceState3D = world.get_world_3d().direct_space_state
	var car: RID = world.get_node("Car").get_rid()
	var total := 0.0
	check(layout.lanes.size() > 30, "Missing the mapped lanes around Kumarakodi.")
	for lane: Dictionary in layout.lanes:
		var points: PackedVector3Array = lane.points
		total += layout.path_length(points, false)
		for i in range(1, points.size() - 1):
			var across: Vector3 = layout.lateral(points, i, false)
			for offset: float in [-1.4, 0.0, 1.4]:
				var site := points[i] + across * offset
				var down := space.intersect_ray(ray(site + Vector3.UP * 0.5, site - Vector3.UP * 0.5, car))
				check(not down.is_empty() and down.collider.get_parent().has_meta(&"grip") and down.position.y > 0.05, "No road on way %d at %s." % [lane.way, site])
				var ahead := ray(site + Vector3.UP * 0.6, site + (points[i + 1] - points[i]) + Vector3.UP * 0.6, car)
				ahead.hit_from_inside = true
				var hit := space.intersect_ray(ahead)
				check(hit.is_empty(), "%s blocks way %d at %s." % [hit.collider.get_parent().get_path() if hit else "", lane.way, site])
				var above := space.intersect_ray(ray(site + Vector3.UP * 0.4, site + Vector3.UP * 2.0, car))
				check(above.is_empty(), "Too low to drive under at %s." % site)
			check(not layout.in_deep_water(Vector2(points[i].x, points[i].z)), "Way %d runs into the river at %s." % [lane.way, points[i]])
			check(Geometry2D.is_point_in_polygon(Vector2(points[i].x, points[i].z), layout.boundary), "Way %d leaves the playable area." % lane.way)
	check(total > 2000.0, "Only %.0f m of lanes." % total)
	# Every lane can be reached, and the map can route to it.
	var map := preload("res://scenes/career/minimap.gd").new()
	root.add_child(map)
	map.setup(world)
	for lane: Dictionary in layout.lanes:
		var middle: Vector3 = lane.points[lane.points.size() / 2]
		var path := map.graph.get_point_path(map.graph.get_closest_point(Vector2(layout.ring[20].x, layout.ring[20].z)), map.graph.get_closest_point(Vector2(middle.x, middle.z)))
		check(path.size() > 5, "No route to way %d." % lane.way)
	# No link may jump between the bridge deck and a lane below it.
	for id: int in map.graph.get_point_ids():
		if id < layout.ring.size() and layout.ring[id].y > 0.4:
			for other: int in map.graph.get_point_connections(id):
				check(other < layout.ring.size(), "The map joins the bridge deck to a lane under it at %s." % layout.ring[id])
	map.free()
	world.free()
	if not failed:
		print("Lanes passed: %.0f m of mapped lanes, clear, connected and inside the edge." % total)
	quit(int(failed))


func ray(from: Vector3, to: Vector3, car: RID) -> PhysicsRayQueryParameters3D:
	return PhysicsRayQueryParameters3D.create(from, to, 1, [car])


func check(ok: bool, message: String) -> void:
	if not ok:
		failed = true
		printerr(message)
