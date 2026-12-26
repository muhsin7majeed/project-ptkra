extends SceneTree

var failed := false


func _initialize() -> void:
	call_deferred("run")


func run() -> void:
	var world := preload("res://scenes/world/north_alappuzha.tscn").instantiate()
	world.get_node("Audio").free()
	world.car_choice = {"id": "kiri86", "registered": true}
	world.career_mode = true
	root.add_child(world)
	world.get_node("TaxiFares").set_physics_process(false)
	await physics_frame
	var layout = world.layout
	var car: RigidBody3D = world.get_node("Car")
	var crash: Node3D = world.get_node("Crash")
	# Potholes: felt by the wheels, kept on worn stretches and never a crash.
	var holes := {}
	for filed: Array in car.potholes.values():
		for hole: Vector4 in filed:
			holes[hole] = true
	check(holes.size() > 120, "Only %d potholes." % holes.size())
	var worn: GDScript = preload("res://scenes/world/potholes.gd")
	for hole: Vector4 in holes:
		var at := Vector3(hole.x, 0, hole.z)
		var i: int = layout.nearest_index(at)
		var on_ring: bool = Vector2(at.x - layout.ring[i].x, at.z - layout.ring[i].z).length() < layout.widths[i]
		if world.get_node("Places").in_yard(at):
			continue
		check(layout.lane_gap(at) < layout.LANE_HALF_WIDTH or on_ring and i < layout.junctions[2], "A pothole is off the road or on NH66 at %s." % at)
	var target: Vector4 = holes.keys().filter(func(hole: Vector4) -> bool: return layout.lane_gap(Vector3(hole.x, 0, hole.z)) > 12.0 and hole.w > 0.45)[0]
	var i: int = layout.nearest_index(Vector3(target.x, 0, target.z))
	var way: Vector3 = (layout.ring[i + 1] - layout.ring[i]).normalized()
	var side: Vector3 = Vector3.UP.cross(way)
	# Line a left wheel up with the hole and drive over it.
	car.spawn = Transform3D(Basis(Vector3.UP, atan2(way.x, way.z)), Vector3(target.x, target.y + 0.08, target.z) - way * 9.0 - side * 0.72)
	car.reset_pending = true
	for k in 30:
		await physics_frame
	car.linear_velocity = car.basis.z * 10.0
	var dropped := 0.0
	for k in 90:
		await physics_frame
		dropped = maxf(dropped, absf(car.angular_velocity.z) + absf(car.angular_velocity.x))
	check(crash.bumps > 0, "Driving over a pothole must be felt.")
	check(crash.history.is_empty(), "A pothole must not count as a crash.")
	check(dropped > 0.05 and car.basis.y.y > 0.9, "A pothole should rock the car without upsetting it: %.2f." % dropped)
	# Lane traffic around one of the longer streets.
	var main: Node3D = preload("res://scenes/traffic/traffic.gd").new()
	main.fixed_seed = 3
	world.add_child(main)
	main.setup(world)
	main.set_physics_process(false)
	var quiet: Node3D = preload("res://scenes/traffic/lane_traffic.gd").new()
	world.add_child(quiet)
	quiet.setup(world, main)
	car.freeze = true
	car.global_position = Vector3(1050, 0.2, 300)
	var seen := {}
	var moved := 0.0
	for tick in 3600:
		await physics_frame
		for trip in quiet.active:
			seen[trip.vehicle] = true
			moved = maxf(moved, trip.at)
			if tick % 20 == 0:
				var at: Vector3 = trip.vehicle.body.global_position
				# Corners are paved 0.35 m wider than the street.
				check(layout.lane_gap(at) < layout.LANE_HALF_WIDTH + 0.35, "Lane traffic left its street at %s." % at)
				check(trip.vehicle.speed < 8.0, "Lane traffic is too fast.")
		if tick % 20 == 0:
			for a in quiet.active.size():
				for b in range(a + 1, quiet.active.size()):
					check(quiet.active[a].vehicle.body.global_position.distance_to(quiet.active[b].vehicle.body.global_position) > 4.5, "Two vehicles met on a narrow street.")
	check(seen.size() >= 2 and quiet.active.size() <= quiet.LIMIT, "The small streets need light traffic: %d seen." % seen.size())
	check(moved > 20.0, "Lane traffic does not get anywhere.")
	world.free()
	if not failed:
		print("Streets passed: %d potholes that can be felt, and light traffic on the lanes." % holes.size())
	quit(int(failed))


func check(ok: bool, message: String) -> void:
	if not ok:
		failed = true
		printerr(message)
