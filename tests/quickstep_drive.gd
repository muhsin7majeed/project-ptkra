extends SceneTree

var failed := false


func _initialize() -> void:
	call_deferred("run")


func run() -> void:
	var lab := preload("res://scenes/test/vehicle_lab.tscn").instantiate()
	root.add_child(lab)
	var car := lab.get_node_or_null("Car") as RigidBody3D
	if car == null:
		printerr("No driveable rigid body in the vehicle lab.")
		quit(1)
		return

	await frames(90)
	check(absf(car.position.y) < 0.12, "Car should settle near its intended ride height.")
	check(car.linear_velocity.length() < 0.2, "Car should settle without creeping.")
	check(car.get("grounded_wheels") == 4, "All four wheels should be grounded at rest.")

	Input.action_press(&"drive_accelerate")
	await frames(100)
	Input.action_release(&"drive_accelerate")
	check(car.linear_velocity.z > 4.0, "Throttle should move the car forward.")
	check(absf(car.position.x) < 0.25, "Straight throttle should not pull the car sideways.")

	Input.action_press(&"drive_brake")
	await frames(55)
	Input.action_release(&"drive_brake")
	check(car.linear_velocity.length() < 0.6, "Braking should stop the car without engaging reverse while held.")
	await frames(3)
	Input.action_press(&"drive_brake")
	await frames(75)
	Input.action_release(&"drive_brake")
	check(car.linear_velocity.z < -1.0, "Pressing brake again at rest should reverse.")

	Input.action_press(&"drive_reset")
	await frames(3)
	Input.action_release(&"drive_reset")
	check(car.position.length() < 0.2, "Reset should return the car to the start.")
	check(absf(car.linear_velocity.z) < 0.1, "Reset should clear forward speed.")
	Input.action_press(&"drive_accelerate")
	Input.action_press(&"drive_right", 0.5)
	await frames(90)
	Input.action_release(&"drive_accelerate")
	Input.action_release(&"drive_right")
	check(car.position.x < -0.4 and car.basis.z.x < -0.2, "Right steering should turn the car to its right.")

	Input.action_press(&"drive_reset")
	await frames(3)
	Input.action_release(&"drive_reset")
	Input.action_press(&"drive_accelerate", 0.65)
	for i in 330:
		await physics_frame
		if car.position.z > 22.5:
			break
	Input.action_release(&"drive_accelerate")
	check(car.position.z > 22.5 and car.position.y < 0.6 and car.basis.y.y > 0.9, "Car should cross the test bump without being thrown off the road; pose: %s, up: %s" % [car.position, car.basis.y])

	if not failed:
		print("Quickstep driving check passed (settle, throttle, brake, reverse, reset, steering, bump).")
	quit(int(failed))


func frames(count: int) -> void:
	for i in count:
		await physics_frame


func check(condition: bool, message: String) -> void:
	if not condition:
		failed = true
		printerr(message)
