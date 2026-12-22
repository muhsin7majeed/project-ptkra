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
	check(not lights.get_node("LeftBeam").visible and not lights.brake_material.emission_enabled, "Lights should start off.")
	var key := InputEventKey.new()
	key.physical_keycode = KEY_H
	key.pressed = true
	root.push_input(key)
	check(lights.get_node("LeftBeam").visible and lights.get_node("RightBeam").visible and lights.head_material.emission_enabled, "Headlight input must turn on both beams and the lamp mesh.")
	var bumper := InputEventJoypadButton.new()
	bumper.button_index = JOY_BUTTON_LEFT_SHOULDER
	bumper.pressed = true
	root.push_input(bumper)
	check(not lights.get_node("LeftBeam").visible and not lights.head_material.emission_enabled, "The gamepad shoulder button must turn the headlights back off.")
	Input.action_press(&"drive_accelerate")
	await ticks(165)
	Input.action_release(&"drive_accelerate")
	check(car.linear_velocity.z > 5.0 and car.get("grounded_wheels") == 4, "Kiri must accelerate forward on the road.")
	var wheel: Node3D = car.get("wheels")[0]
	var axle := car.basis.x
	var axle_frame := wheel.global_basis.orthonormalized()
	Input.action_press(&"drive_brake")
	await ticks(6)
	check(lights.brake_material.emission_enabled, "Braking should light the rear lamp mesh with the headlights off.")
	check(absf(axle.dot(wheel.global_basis.orthonormalized().z)) > 0.98 and absf(axle_frame.y.dot(wheel.global_basis.orthonormalized().y)) < 0.995, "The front wheel should spin around the axle, not wobble sideways.")
	await ticks(180)
	Input.action_release(&"drive_brake")
	await ticks(4)
	check(absf(car.linear_velocity.z) < 0.3 and not lights.brake_material.emission_enabled, "Brakes must stop Kiri and the lamps must turn off on release.")
	Input.action_press(&"drive_brake")
	await ticks(30)
	check(car.linear_velocity.z < -0.4 and not lights.brake_material.emission_enabled, "Reverse power should move Kiri without lighting the brake lamps.")
	Input.action_release(&"drive_brake")
	car.set("reset_pending", true)
	await ticks(20)
	check(car.position.z < 0.6 and car.get("grounded_wheels") == 4, "Reset should return Kiri to the strip on four wheels.")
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
