extends SceneTree

var failed := false


func _initialize() -> void:
	call_deferred("run")


func run() -> void:
	var world := preload("res://scenes/world/north_alappuzha.tscn").instantiate()
	world.get_node("Audio").free()
	world.vehicle_scene = preload("res://scenes/vehicle/hatchback.tscn")
	world.career_mode = true
	root.add_child(world)
	var traffic: Node3D = preload("res://scenes/traffic/traffic.gd").new()
	world.add_child(traffic)
	traffic.setup(world)
	traffic.set_physics_process(false)
	await physics_frame
	var layout = world.layout
	var car: RigidBody3D = world.get_node("Car")
	var crash: Node3D = world.get_node("Crash")
	var camera: Camera3D = world.get_node("Camera")
	# Ordinary driving, settling and hard braking stay silent.
	for i in 60:
		await physics_frame
	Input.action_press(&"drive_accelerate")
	for i in 150:
		await physics_frame
	Input.action_release(&"drive_accelerate")
	Input.action_press(&"drive_brake")
	for i in 100:
		await physics_frame
	Input.action_release(&"drive_brake")
	check(crash.history.is_empty(), "Normal driving must not count as a crash.")
	# Drive into a parked traffic vehicle.
	var i := 1600
	var target = traffic.vehicles[0]
	target.at = float(i + 6)
	target.heading = 1
	target.lane = 1.0
	target.speed = 0.0
	traffic.place(target, 0.0)
	var facing: Vector3 = target.body.global_basis.z
	car.spawn = Transform3D(Basis(Vector3.UP, atan2(facing.x, facing.z)), target.body.global_position - facing * 11.0 + Vector3.UP * 0.1)
	car.reset_pending = true
	for k in 20:
		await physics_frame
	car.linear_velocity = car.basis.z * 9.0
	for k in 80:
		await physics_frame
	check(not crash.history.is_empty(), "A real collision must register.")
	check(target.hazard > 3.0 and target.halted > 0.0, "The vehicle that was hit must stop and use its hazards.")
	check(camera.trauma > 0.0 or crash.history[0].shake > 0.1, "A crash must shake the camera.")
	var lit := {}
	for k in 60:
		traffic.place(target, 1.0 / 60.0)
		lit[target.front.emission_energy_multiplier > 1.0] = true
	check(lit.size() == 2 or world.weather.streetlights[0].visible, "Hazards must blink.")
	# Many hits: no two in a row share a lead sound, and the mix keeps changing.
	crash.history.clear()
	var mixes := {}
	var last := ""
	for k in 24:
		crash.hit(car.global_position, Vector3.UP, 5.0)
		var entry: Dictionary = crash.history[-1]
		check(entry.sounds[0] != last, "The same impact sound played twice running.")
		last = entry.sounds[0]
		mixes["%s %d %.2f" % [entry.sounds, entry.sparks, entry.shake]] = true
	check(mixes.size() >= 22, "Crashes sound and look too alike: %d mixes." % mixes.size())
	for k in 90:
		await process_frame
	world.free()
	if not failed:
		print("Crash passed: quiet driving, varied impacts, camera shake and hazard lights.")
	quit(int(failed))


func check(ok: bool, message: String) -> void:
	if not ok:
		failed = true
		printerr(message)
