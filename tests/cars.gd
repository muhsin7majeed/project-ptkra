extends SceneTree

# Every car: stands, drives, steers, brakes, lights, indicators, plates and seat.
const Cars := preload("res://scenes/career/cars.gd")
const Builder := preload("res://scenes/vehicle/car_builder.gd")
var failed := false


func _initialize() -> void:
	call_deferred("run")


func run() -> void:
	var ground := Node3D.new()
	ground.set_meta(&"grip", 1.0)
	var body := StaticBody3D.new()
	var shape := CollisionShape3D.new()
	shape.shape = WorldBoundaryShape3D.new()
	body.add_child(shape)
	ground.add_child(body)
	root.add_child(ground)
	var last := 0
	for id in Cars.for_sale():
		check(Cars.price(id) > last, "%s breaks the order of prices." % id)
		last = Cars.price(id)
	var car: RigidBody3D
	for id: String in Cars.LIST:
		if car == null:
			car = Builder.build({"id": id, "plate": "KL 04|AB 0001", "registered": true})
			root.add_child(car)
		else:
			# The rest arrive the way the showroom does it.
			car.refit({"id": id, "plate": "KL 04|AB 0001", "registered": true})
		car.global_transform = Transform3D(Basis.IDENTITY, Vector3(0, 0.2, 0))
		car.linear_velocity = Vector3.ZERO
		car.spawn = car.global_transform
		car.reset_pending = true
		await look(id, car)
	for version in Cars.VERSIONS.size():
		check(version == 0 or Cars.price("ace", version) > Cars.price("ace", version - 1), "Dearer versions must cost more.")
	car.free()
	ground.free()
	if not failed:
		print("Cars passed: six cars stand, drive, steer, brake, signal and carry plates.")
	quit(int(failed))


func look(id: String, car: RigidBody3D) -> void:
	for i in 80:
		await physics_frame
	check(car.grounded_wheels == 4 and car.basis.y.y > 0.999, "%s does not sit on four wheels." % id)
	check(car.wheels.all(func(wheel: Node3D) -> bool: return absf((car.global_transform.affine_inverse() * wheel.global_position).y - car.wheel_positions[0].y) < 0.12), "%s floats or sinks." % id)
	var eye: Marker3D = car.get_node("DriverEye")
	check(eye.position.x < -0.25 and eye.position.y > 1.0, "%s needs a right-hand seat." % id)
	check(car.get_node("SteeringWheel").get_child_count() == 1 and car.get_node("SteeringWheel").position.x < -0.25, "%s has its wheel on the wrong side." % id)
	var gauges: Node3D = eye.get_node("Gauges")
	var rest: Basis = eye.wheel.basis
	var idle: float = gauges.speed_needle.rotation.z
	Input.action_press(&"drive_accelerate")
	Input.action_press(&"drive_left")
	for i in 100:
		await physics_frame
	await process_frame
	check(car.linear_velocity.length() > 3.0 and car.position.x > 0.05, "%s does not drive and steer left." % id)
	check(not eye.wheel.basis.is_equal_approx(rest), "%s has a fixed steering wheel." % id)
	check(gauges.speed_needle.rotation.z > idle + 0.05, "%s has a dead speedometer." % id)
	Input.action_release(&"drive_accelerate")
	Input.action_release(&"drive_left")
	eye.set_cockpit(true)
	check(eye.mirror.active and not eye.parts.glass[0].visible, "%s has no working mirror." % id)
	eye.set_cockpit(false)
	check(not eye.mirror.active, "%s keeps rendering its mirror outside." % id)
	var lights: Node3D = car.get_node("Lights")
	press(&"drive_headlights")
	check(lights.left_beam.visible and lights.head_material.emission_energy_multiplier > 0.0, "%s has no headlights." % id)
	Input.action_press(&"drive_brake")
	await physics_frame
	await physics_frame
	await physics_frame
	check(lights.tail_material.emission_energy_multiplier > 3.0, "%s has no brake lights." % id)
	Input.action_release(&"drive_brake")
	press(&"drive_headlights")
	# Indicators: one side at a time, and they cancel after the turn.
	check(lights.sides.size() == 2, "%s needs indicators on both sides." % id)
	press(&"signal_left")
	await physics_frame
	await physics_frame
	check(lights.sides[0].emission_energy_multiplier > 1.0 and lights.sides[1].emission_energy_multiplier == 0.0, "%s does not signal left." % id)
	car.steering = 0.3
	lights._physics_process(0.016)
	car.steering = 0.0
	lights._physics_process(0.016)
	check(lights.signal_side == 0, "%s does not cancel its indicator." % id)
	press(&"signal_hazards")
	await physics_frame
	await physics_frame
	check(lights.sides.all(func(side: StandardMaterial3D) -> bool: return side.emission_energy_multiplier > 1.0), "%s has no hazard lights." % id)
	press(&"signal_hazards")
	# No material feature may be switched while driving; that freezes the game.
	for lamp: StandardMaterial3D in [lights.head_material, lights.tail_material, lights.reverse_material] + lights.sides:
		check(lamp.emission_enabled, "%s switches a lamp's emission off." % id)
	var plates: Node3D = car.get_node("Plates")
	check(plates.boards.size() == 2 and "AB 0001" in plates.letters[1].text and plates.sign.visible, "%s lacks its plates or sign." % id)


func press(action: StringName) -> void:
	for down in [true, false]:
		var event := InputEventAction.new()
		event.action = action
		event.pressed = down
		root.push_input(event)


func check(ok: bool, message: String) -> void:
	if not ok:
		failed = true
		printerr(message)
