extends SceneTree

var failed := false


func _initialize() -> void:
	call_deferred("run")


func check(ok: bool, message: String) -> void:
	if not ok:
		printerr(message)
		failed = true


func run() -> void:
	var world := preload("res://scenes/world/north_alappuzha.tscn").instantiate()
	world.get_node("Audio").free()
	world.vehicle_scene = preload("res://scenes/vehicle/kiri86.tscn")
	world.career_mode = true
	root.add_child(world)
	await physics_frame
	await physics_frame
	var fares := world.get_node("TaxiFares")
	fares.set_physics_process(false)
	var layout = world.layout
	var space: PhysicsDirectSpaceState3D = world.get_world_3d().direct_space_state
	var car: RigidBody3D = world.get_node("Car")
	for i in fares.Stops.LIST.size():
		var label: String = fares.Stops.LIST[i].name
		var bay: Transform3D = fares.bays[i]
		# Flat, drivable and open, with room for the passenger to stand.
		for spot: Vector3 in [Vector3.ZERO, Vector3(0.7, 0, 2.2), Vector3(-0.7, 0, -2.2), Vector3(0.7, 0, -2.2), Vector3(-0.7, 0, 2.2)]:
			var at: Vector3 = bay * spot
			var ray := PhysicsRayQueryParameters3D.create(at + Vector3.UP, at - Vector3.UP, 0xffffffff, [car.get_rid()])
			var hit := space.intersect_ray(ray)
			check(not hit.is_empty() and hit.collider.get_parent().has_meta(&"grip") and absf(hit.position.y - bay.origin.y) < 0.15, "%s has no road at its bay (%s)." % [label, hit.collider.get_parent().name if hit else "nothing"])
		var stand: Vector3 = bay * Vector3(-2.55, 0.9, -1.1)
		var probe := PhysicsShapeQueryParameters3D.new()
		var person := CapsuleShape3D.new()
		person.radius = 0.25
		person.height = 1.3
		probe.shape = person
		probe.transform.origin = stand
		check(space.intersect_shape(probe).is_empty(), "%s has something where the passenger stands." % label)
		check(not layout.is_wet(Vector2(stand.x, stand.z)), "%s has a passenger in the water." % label)
		var path: PackedVector2Array = world.road_map().path(Vector2(layout.ring[40].x, layout.ring[40].z), fares.flat(bay.origin))
		check(path.size() > 3 and path[-1].distance_to(fares.flat(bay.origin)) < 12.0, "The map can't lead to %s." % label)
	# The list stays full and fair whatever the player does with it.
	var total := 0.0
	var paid := 0
	var seen := {}
	for round in 60:
		check(fares.jobs.size() == 4 and fares.waiting_for_answer(), "The request list ran short.")
		for job: Dictionary in fares.jobs:
			check(job.from != job.to, "A trip to the same place.")
			seen[job.from] = true
			seen[job.to] = true
			if round > 0:
				check(job.metres >= 300.0 and job.metres <= 3300.0 and job.fare >= 60 and job.fare <= 270, "Unfair request: %d m for %d." % [job.metres, job.fare])
		fares.accept_offer(round % 4)
		total += fares.jobs[fares.offer].metres
		paid += fares.trip.fare
		for delta: float in [0.75, 5.0]:
			fares.advance(fares.trip.pickup_bay.origin, 0.0, delta)
		check(fares.trip.stage == 1, "The passenger must board.")
		if round % 2 == 1:
			world.get_node("Crash").total += 1
		var before: int = fares.balance
		fares.advance(fares.trip.dropoff_bay.origin, 0.0, 1.0)
		check(fares.balance == before + fares.trip.fare + fares.tip and (fares.tip > 0) == (round % 2 == 0), "Only a ride without knocks earns a tip.")
		fares.advance(fares.trip.dropoff_bay.origin, 0.0, 6.0)
	check(seen.size() >= 15, "Only %d stops are ever used." % seen.size())
	world.weather.apply_time(1.0 * 3600.0)
	var night: int = fares.price(2000.0)
	world.weather.apply_time(12.0 * 3600.0)
	check(night > fares.price(2000.0), "Nights should pay more.")
	var people: Node3D = world.get_node("Strollers")
	check(people.walkers.size() >= 8, "The towns need people: %d." % people.walkers.size())
	for walker: Dictionary in people.walkers:
		for point: Vector3 in walker.beat:
			check(layout.lane_gap(point) > layout.LANE_HALF_WIDTH, "Someone walks across a street at %s." % point)
	var stops: int = fares.bays.size()
	var crowd: int = people.walkers.size()
	world.free()
	if not failed:
		print("Jobs passed: %d stops, full request list, tips, night pay and %d people. Average trip %.1f km for ₹%d." % [stops, crowd, total / 60000.0, paid / 60])
	quit(int(failed))

