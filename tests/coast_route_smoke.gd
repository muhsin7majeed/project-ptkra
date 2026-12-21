extends SceneTree


func _initialize() -> void:
	call_deferred("run")


func run() -> void:
	var scene := load("res://scenes/world/coast_road.tscn") as PackedScene
	if scene == null:
		printerr("Coastal route scene is missing.")
		quit(1)
		return
	var route := scene.instantiate()
	if route.get_script() == null:
		printerr("Coastal route script did not load.")
		route.free()
		quit(1)
		return
	root.add_child(route)
	await physics_frame
	await physics_frame

	var length: float = route.lap_length
	if length < 850.0 or length > 1150.0:
		printerr("Expected a roughly 1 km loop; measured %.1f m." % length)
		quit(1)
		return

	var space := (route as Node3D).get_world_3d().direct_space_state
	var car := route.get_node("Car") as RigidBody3D
	for i in route.road_points.size():
		var a: Vector3 = route.road_points[i]
		var b: Vector3 = route.road_points[(i + 1) % route.road_points.size()]
		var midpoint := a.lerp(b, 0.5)
		var query := PhysicsRayQueryParameters3D.create(midpoint + Vector3.UP, midpoint - Vector3.UP, 1, [car.get_rid()])
		var hit := space.intersect_ray(query)
		if hit.is_empty() or hit.collider.get_parent().name != &"Asphalt" or absf(hit.position.y - midpoint.y) > 0.1:
			printerr("Unexpected surface on segment %d near %s." % [i, midpoint])
			quit(1)
			return

	for i in 90:
		await physics_frame
	if car.get("grounded_wheels") != 4:
		printerr("Quickstep did not settle on all four wheels at the coast spawn.")
		quit(1)
		return
	print("Coast smoke check passed (%.0f m, %d road segments, Quickstep spawn)." % [length, route.road_points.size()])
	route.queue_free()
	await process_frame
	await process_frame
	quit()
