extends SceneTree

var failed := false


func _initialize() -> void:
	call_deferred("run")


func run() -> void:
	if not ResourceLoader.exists("res://scenes/test/kiri86_speed_strip.tscn"):
		printerr("Kiri has no playable test scene.")
		quit(1)
		return
	var strip := (load("res://scenes/test/kiri86_speed_strip.tscn") as PackedScene).instantiate()
	root.add_child(strip)
	var car := strip.get_node("Car") as RigidBody3D
	var lights := car.get_node("Lights")
	await ticks(60)
	check(car.get("grounded_wheels") == 4, "Kiri should settle on all four wheels.")
	check(not lights.get_node("LeftBeam").visible and not lights.tail_material.emission_enabled and not lights.reverse_material.emission_enabled, "Lights should start off.")
	var key := InputEventKey.new()
	key.physical_keycode = KEY_H
	key.pressed = true
	root.push_input(key)
	check(lights.get_node("LeftBeam").visible and lights.get_node("RightBeam").visible and lights.head_material.emission_enabled, "Headlight input must turn on both beams and the lamp mesh.")
	await ticks(2)
	var tail: StandardMaterial3D = lights.tail_material
	var running: float = tail.emission_energy_multiplier
	check(tail.emission_enabled and running > 0.0 and not lights.reverse_material.emission_enabled, "Headlights should light only the rear running lamps.")
	var bumper := InputEventJoypadButton.new()
	bumper.button_index = JOY_BUTTON_LEFT_SHOULDER
	bumper.pressed = true
	root.push_input(bumper)
	check(not lights.get_node("LeftBeam").visible and not lights.head_material.emission_enabled, "The gamepad shoulder button must turn the headlights back off.")
	await ticks(2)
	check(not tail.emission_enabled, "Switching off headlights should extinguish the running lamps.")
	Input.action_press(&"drive_accelerate")
	await ticks(165)
	Input.action_release(&"drive_accelerate")
	check(car.linear_velocity.z > 5.0 and car.get("grounded_wheels") == 4, "Kiri must accelerate forward on the road.")
	var wheel: Node3D = car.get("wheels")[0]
	var axle := car.basis.x
	var axle_frame := wheel.global_basis.orthonormalized()
	Input.action_press(&"drive_brake")
	await ticks(6)
	check(tail.emission_enabled and tail.emission_energy_multiplier > running, "Braking should light the rear lamp mesh with the headlights off.")
	check(absf(axle.dot(wheel.global_basis.orthonormalized().z)) > 0.98 and absf(axle_frame.y.dot(wheel.global_basis.orthonormalized().y)) < 0.995, "The front wheel should spin around the axle, not wobble sideways.")
	root.push_input(key)
	await ticks(3)
	check(tail.emission_enabled and tail.emission_energy_multiplier > running and not lights.reverse_material.emission_enabled, "Braking should supplement running lights without lighting reverse.")
	await ticks(177)
	Input.action_release(&"drive_brake")
	await ticks(4)
	check(absf(car.linear_velocity.z) < 0.3, "Brakes must stop Kiri.")
	check(tail.emission_enabled and is_equal_approx(tail.emission_energy_multiplier, running), "Brake release should leave the running lamps on.")
	Input.action_press(&"drive_brake")
	await ticks(30)
	check(car.linear_velocity.z < -0.4 and is_equal_approx(tail.emission_energy_multiplier, running), "Reverse power should move Kiri without lighting the brake lamps.")
	check(lights.reverse_material.emission_enabled and tail.emission_enabled, "Reverse lamps should come on alongside running lamps.")
	Input.action_release(&"drive_brake")
	car.set("reset_pending", true)
	await ticks(20)
	check(car.position.z < 0.6 and car.get("grounded_wheels") == 4, "Reset should return Kiri to the strip on four wheels.")
	check(not lights.reverse_material.emission_enabled and tail.emission_enabled and is_equal_approx(tail.emission_energy_multiplier, running), "Reset should clear reverse and stop lamps but keep running lamps.")
	if not failed:
		print("Kiri check passed (wheel contact and spin, throttle, braking, headlights, brake lights, reverse, reset).")
	quit(int(failed))


func ticks(count: int) -> void:
	for i in count:
		await physics_frame


func check(condition: bool, message: String) -> void:
	if not condition:
		failed = true
		printerr(message)
