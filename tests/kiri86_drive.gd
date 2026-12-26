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
	check(not lights.get_node("LeftBeam").visible and lights.tail_material.emission_energy_multiplier == 0.0 and lights.reverse_material.emission_energy_multiplier == 0.0, "Lights should start off.")
	var key := InputEventKey.new()
	key.physical_keycode = KEY_H
	key.pressed = true
	root.push_input(key)
	check(lights.get_node("LeftBeam").visible and lights.get_node("RightBeam").visible and lights.head_material.emission_energy_multiplier > 0.0, "Headlight input must turn on both beams and the lamp mesh.")
	await ticks(2)
	var tail: StandardMaterial3D = lights.tail_material
	var running: float = tail.emission_energy_multiplier
	check(tail.emission_energy_multiplier > 0.0 and running > 0.0 and lights.reverse_material.emission_energy_multiplier == 0.0, "Headlights should light only the rear running lamps.")
	var bumper := InputEventJoypadButton.new()
	bumper.button_index = JOY_BUTTON_LEFT_SHOULDER
	bumper.pressed = true
	root.push_input(bumper)
	check(not lights.get_node("LeftBeam").visible and lights.head_material.emission_energy_multiplier == 0.0, "The gamepad shoulder button must turn the headlights back off.")
	await ticks(2)
	check(tail.emission_energy_multiplier == 0.0, "Switching off headlights should extinguish the running lamps.")
	Input.action_press(&"drive_accelerate")
	await ticks(165)
	Input.action_release(&"drive_accelerate")
	check(car.linear_velocity.z > 5.0 and car.get("grounded_wheels") == 4, "Kiri must accelerate forward on the road.")
	var wheel: Node3D = car.get("wheels")[0]
	var axle := car.basis.x
	var axle_frame := wheel.global_basis.orthonormalized()
	Input.action_press(&"drive_brake")
	await ticks(6)
	check(tail.emission_energy_multiplier > 0.0 and tail.emission_energy_multiplier > running, "Braking should light the rear lamp mesh with the headlights off.")
	check(absf(axle.dot(wheel.global_basis.orthonormalized().z)) > 0.98 and absf(axle_frame.y.dot(wheel.global_basis.orthonormalized().y)) < 0.995, "The front wheel should spin around the axle, not wobble sideways.")
	root.push_input(key)
	await ticks(3)
	check(tail.emission_energy_multiplier > 0.0 and tail.emission_energy_multiplier > running and lights.reverse_material.emission_energy_multiplier == 0.0, "Braking should supplement running lights without lighting reverse.")
	await ticks(177)
	Input.action_release(&"drive_brake")
	await ticks(4)
	check(absf(car.linear_velocity.z) < 0.3, "Brakes must stop Kiri.")
	check(tail.emission_energy_multiplier > 0.0 and is_equal_approx(tail.emission_energy_multiplier, running), "Brake release should leave the running lamps on.")
	Input.action_press(&"drive_brake")
	await ticks(30)
	check(car.linear_velocity.z < -0.4 and is_equal_approx(tail.emission_energy_multiplier, running), "Reverse power should move Kiri without lighting the brake lamps.")
	check(lights.reverse_material.emission_energy_multiplier > 0.0 and tail.emission_energy_multiplier > 0.0, "Reverse lamps should come on alongside running lamps.")
	Input.action_release(&"drive_brake")
	car.set("reset_pending", true)
	await ticks(20)
	check(car.position.z < 0.6 and car.get("grounded_wheels") == 4, "Reset should return Kiri to the strip on four wheels.")
	check(lights.reverse_material.emission_energy_multiplier == 0.0 and tail.emission_energy_multiplier > 0.0 and is_equal_approx(tail.emission_energy_multiplier, running), "Reset should clear reverse and stop lamps but keep running lamps.")
	var steering := car.find_child("kiri86_Steering", true, false) as Node3D
	var rest := car.global_transform.affine_inverse() * steering.global_transform
	var top := Vector3(0, cos(PI / 6), sin(PI / 6))
	for action in [&"drive_left", &"drive_right"]:
		Input.action_press(action, 0.10)
		await ticks(6)
		var turned := car.global_transform.affine_inverse() * steering.global_transform
		var rim := turned.basis * rest.basis.inverse() * top
		var direction := 1.0 if action == &"drive_left" else -1.0
		check(rim.x * direction > 0.4, "The top of the steering wheel must follow %s." % action)
		check(absf(rim.dot(Vector3(0, 0.5, -cos(PI / 6)))) < 0.002 and turned.origin.distance_to(rest.origin) < 0.001, "Steering must turn in its tilted plane around a fixed hub.")
		if action == &"drive_right":
			Input.action_press(action)
			await ticks(16)
			car.set("reset_pending", true)
		Input.action_release(action)
		await ticks(6)
		check((car.global_transform.affine_inverse() * steering.global_transform).is_equal_approx(rest), "Steering did not recenter after %s." % action)
	if not failed:
		print("Kiri check passed (wheel contact and spin, throttle, braking, headlights, brake lights, reverse, reset, steering wheel).")
	quit(int(failed))


func ticks(count: int) -> void:
	for i in count:
		await physics_frame


func check(condition: bool, message: String) -> void:
	if not condition:
		failed = true
		printerr(message)
