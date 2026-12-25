extends SceneTree

var failed := false


func _initialize() -> void:
	call_deferred("run")


func run() -> void:
	var world := preload("res://scenes/world/north_alappuzha.tscn").instantiate()
	world.get_node("Audio").free()
	world.vehicle_scene = preload("res://scenes/vehicle/kiri86.tscn")
	world.career_mode = true
	root.add_child(world)
	world.get_node("TaxiFares").set_physics_process(false)
	await physics_frame
	var layout = world.layout
	var car: RigidBody3D = world.get_node("Car")
	# Parked in the lane at Pallana, then on NH66, then in a fare bay.
	var cases := [["lane", 560, 0.49], ["highway", 1600, 0.75], ["bay", 742, 0.0]]
	for item: Array in cases:
		var traffic: Node3D = preload("res://scenes/traffic/traffic.gd").new()
		var i: int = item[1]
		var across: Vector3 = layout.lateral(layout.ring, i, true)
		var forward: Vector3 = across.cross(Vector3.UP)
		var spot: Vector3 = layout.ring[i] + across * layout.widths[i] * item[2]
		if item[0] == "bay":
			spot = world.bay_at(i).origin
		car.spawn = Transform3D(Basis(Vector3.UP, atan2(forward.x, forward.z)), spot + Vector3.UP * 0.1)
		car.reset_pending = true
		await physics_frame
		await physics_frame
		world.add_child(traffic)
		traffic.setup(world)
		traffic.rng.seed = 11
		var parked := car.position
		var passes := 0
		var crowd := 0
		var kinds := {}
		var sides := {}
		var slowest_bay := INF
		var before := {}
		var last := {}
		for tick in 2700:
			await physics_frame
			crowd = maxi(crowd, traffic.vehicles.size())
			for vehicle in traffic.vehicles:
				var gap: float = traffic.ahead(vehicle.at, traffic.player_at, vehicle.heading)
				if before.has(vehicle) and before[vehicle] > 0.0 and gap <= 0.0 and before[vehicle] < 10.0:
					passes += 1
				before[vehicle] = gap
				# Steering, not sliding: the body points where it is going.
				var moved: Vector3 = vehicle.body.global_position - last.get(vehicle, vehicle.body.global_position)
				last[vehicle] = vehicle.body.global_position
				if vehicle.passing and moved.length() > 0.02:
					var slip := absf(moved.slide(Vector3.UP).signed_angle_to(vehicle.body.global_basis.z, Vector3.UP))
					check(slip < 0.2, "A passing vehicle slides sideways by %.0f degrees." % rad_to_deg(slip))
				kinds[roundi(vehicle.length)] = true
				sides[vehicle.heading] = true
				if item[0] == "bay" and absf(gap) < 6.0:
					slowest_bay = minf(slowest_bay, vehicle.speed)
				if tick % 15 == 0:
					inspect(traffic, vehicle, item[0])
			if tick % 15 == 0:
				separate(traffic, item[0])
			if failed:
				break
		check(crowd >= (4 if layout.kind[i] == 1 else 8), "Too little traffic near %s: %d." % [item[0], crowd])
		check(sides.size() == 2 and kinds.size() >= 2, "Traffic near %s needs both directions and mixed vehicles." % item[0])
		check(passes >= 3, "Traffic stays stuck near a stopped taxi (%s): %d passes." % [item[0], passes])
		check(car.position.distance_to(parked) < 0.6, "Traffic pushed the parked taxi (%s) by %.2f m." % [item[0], car.position.distance_to(parked)])
		if item[0] == "bay":
			check(slowest_bay > 3.0, "A taxi in its bay must not hold up the road: %.1f m/s." % slowest_bay)
		traffic.free()
		await physics_frame
	# A moving taxi keeps its place in the queue: whoever follows matches its speed.
	var convoy: Node3D = preload("res://scenes/traffic/traffic.gd").new()
	world.add_child(convoy)
	convoy.setup(world)
	convoy.set_physics_process(false)
	for old in convoy.vehicles:
		old.body.queue_free()
	convoy.vehicles.clear()
	var follower = convoy.build()
	follower.at = 1590.0
	follower.lane = 1.0
	follower.cruise = 14.0
	follower.speed = 8.0
	convoy.add_child(follower.body)
	convoy.vehicles.append(follower)
	car.freeze = true
	for tick in 600:
		var lead: Dictionary = convoy.sample(1602.0 + tick * 8.0 / 60.0 / layout.spacing)
		car.global_position = lead.point + lead.across * 6.1
		PhysicsServer3D.body_set_state(car.get_rid(), PhysicsServer3D.BODY_STATE_TRANSFORM, car.global_transform)
		car.linear_velocity = lead.across.cross(Vector3.UP).normalized() * 8.0
		convoy.locate_player()
		convoy.drive(follower, 1.0 / 60.0)
		convoy.place(follower, 1.0 / 60.0)
		check(convoy.ahead(follower.at, convoy.player_at, 1) > (follower.length + 4.3) * 0.5, "Traffic ran into the back of a moving taxi.")
	check(absf(follower.speed - 8.0) < 1.0, "Traffic must keep up with a moving taxi: %.1f m/s." % follower.speed)
	world.free()
	if not failed:
		print("Traffic passed: left lanes, safe gaps, both directions and room around a stopped taxi.")
	quit(int(failed))


func inspect(traffic: Node3D, vehicle: Object, label: String) -> void:
	var here: Dictionary = traffic.sample(vehicle.at)
	var side: float = (vehicle.body.global_position - here.point).dot(here.across) * vehicle.heading
	check(vehicle.passing or side > 0.6, "A vehicle drives on the right near %s." % label)
	check(absf(side) + vehicle.width * 0.5 < here.half + 0.35, "A vehicle leaves the road near %s: %.1f of %.1f." % [label, side, here.half])
	check(vehicle.body.global_basis.y.y > 0.95 and absf(vehicle.body.global_position.y - here.point.y) < 0.05, "A vehicle floats or tilts near %s." % label)


func separate(traffic: Node3D, label: String) -> void:
	for a in traffic.vehicles.size():
		for b in range(a + 1, traffic.vehicles.size()):
			var one = traffic.vehicles[a]
			var two = traffic.vehicles[b]
			var local: Vector3 = one.body.global_transform.affine_inverse() * two.body.global_position
			var overlap: bool = absf(local.x) < (one.width + two.width) * 0.5 - 0.1 and absf(local.z) < (one.length + two.length) * 0.5 - 0.1
			check(not overlap, "Two vehicles overlap near %s." % label)


func check(ok: bool, message: String) -> void:
	if not ok:
		if not failed:
			printerr(message)
		failed = true
