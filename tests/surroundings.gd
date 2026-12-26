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
	var edge := world.get_node_or_null("Surroundings")
	if edge == null:
		printerr("The career world stops at the loop.")
		quit(1)
		return
	var space: PhysicsDirectSpaceState3D = world.get_world_3d().direct_space_state
	var car: RID = world.get_node("Car").get_rid()
	check(layout.exits.size() == 3 and layout.side_roads.size() >= 3, "Missing mapped continuations.")
	check(edge.get_node("RoadBlocks").get_child_count() == layout.exits.size() + layout.side_roads.size(), "Every way out needs a road block.")
	for road: Dictionary in layout.exits + layout.side_roads:
		var points: PackedVector3Array = road.points
		var stop: int = road.block
		check(layout.ring.has(points[0]), "%s does not meet the loop." % road.name)
		check(layout.path_length(points.slice(0, stop + 1), false) > 30.0, "No room to turn around on %s." % road.name)
		check(layout.path_length(points.slice(stop), false) > (300.0 if road.main else 45.0), "%s ends too close behind its block." % road.name)
		for i in range(1, stop - 2):
			var hit := space.intersect_ray(ray(points[i] + Vector3.UP * 0.8, points[i] - Vector3.UP * 0.8, car))
			check(not hit.is_empty() and hit.collider.get_parent().name in [&"NetworkRoad", &"SpeedHumps"], "Uneven or blocked road on %s at %d." % [road.name, i])
		# The block must stop a car anywhere across the road, not only in the lane.
		var forward := (points[stop + 1] - points[stop - 1]).normalized()
		var across: Vector3 = layout.lateral(points, stop, false)
		for offset in range(-9, 10, 3):
			var start: Vector3 = points[stop] + across * offset - forward * 7.0
			start.y = points[stop].y + 0.5
			check(not space.intersect_ray(ray(start, start + forward * 14.0, car)).is_empty(), "Gap in the block on %s at %d m." % [road.name, offset])
	# No way round: rays from the loop to the far ground always meet the boundary.
	for i in range(0, layout.ring.size(), 20):
		var side: Vector3 = layout.lateral(layout.ring, i, true)
		for direction: float in [-1.0, 1.0]:
			# Above buildings and below the top of the wall.
			var from: Vector3 = layout.ring[i] + side * direction * 6.0
			from.y = 11.5
			var hit := space.intersect_ray(ray(from, from + side * direction * 3000.0, car))
			check(not hit.is_empty() and (hit.collider.name == &"Boundary" or world.get_node("Places").is_ancestor_of(hit.collider)), "Open boundary beside sample %d." % i)
	var spawn: Vector3 = world.get_node("Car").position
	check(not layout.in_deep_water(Vector2(spawn.x, spawn.z)), "The start is under water.")
	for shape: CollisionShape3D in world.get_node("FirstPickupDetail").find_children("*", "CollisionShape3D", true, false) + world.get_node("Kanakaalipalam").find_children("*", "CollisionShape3D", true, false):
		var point := shape.global_position
		check(not layout.is_wet(Vector2(point.x, point.z)), "%s stands in mapped water." % shape.get_path())
	for road: PackedVector3Array in [layout.ring, layout.connector, layout.coastal_pocket, layout.gravel_spur]:
		for i in road.size():
			if road[i].y < 0.2:
				check(not layout.in_deep_water(Vector2(road[i].x, road[i].z)), "River covers the road at %s." % road[i])
	check(world.get_node("Backwaters").get_active_material(0) in world.weather.water, "New water ignores the time of day.")
	var taxi: RigidBody3D = world.get_node("Car")
	for road: Dictionary in layout.exits:
		var points: PackedVector3Array = road.points
		var stop: int = road.block
		var forward := (points[stop] - points[stop - 7]).normalized()
		taxi.spawn = Transform3D(Basis(Vector3.UP, atan2(forward.x, forward.z)), points[stop - 7] + Vector3.UP * 0.1)
		taxi.reset_pending = true
		for i in 3:
			await physics_frame
		taxi.linear_velocity = taxi.basis.z * 24.0
		for i in 100:
			await physics_frame
		check((taxi.position - points[stop]).dot(forward) < 0.5 and taxi.position.distance_to(points[stop]) < 30.0, "A fast car gets through on %s." % road.name)
	world.free()
	var plain := preload("res://scenes/world/north_alappuzha.tscn").instantiate()
	plain.get_node("Audio").free()
	root.add_child(plain)
	check(not plain.has_node("Surroundings"), "The comparison loop must stay unchanged.")
	plain.free()
	if not failed:
		print("Surroundings passed: mapped exits, solid blocks, closed boundary and dry placements.")
	quit(int(failed))


func ray(from: Vector3, to: Vector3, car: RID) -> PhysicsRayQueryParameters3D:
	return PhysicsRayQueryParameters3D.create(from, to, 1, [car])


func check(ok: bool, message: String) -> void:
	if not ok:
		failed = true
		printerr(message)
