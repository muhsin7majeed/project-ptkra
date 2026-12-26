extends SceneTree

var failed := false


func check(ok: bool, message: String) -> void:
	if not ok:
		printerr(message)
		failed = true


func _initialize() -> void:
	call_deferred("run")


func run() -> void:
	var strip := preload("res://scenes/test/kiri86_speed_strip.tscn").instantiate()
	strip.get_node("Audio").free()
	root.add_child(strip)
	var car := strip.get_node("Car") as RigidBody3D
	var camera := strip.get_node("Camera") as Camera3D
	car.freeze = true
	for i in 30:
		await physics_frame
		car.position.z += 0.5
	await physics_frame
	await process_frame
	check(absf(car.position.z - camera.position.z - 6.0) < 0.8, "Chase falls behind at speed: %.2f m." % (car.position.z - camera.position.z))
	var wall := StaticBody3D.new()
	var shape := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = Vector3(8, 6, 0.4)
	shape.shape = box
	wall.add_child(shape)
	wall.position.z = car.position.z - 4.0
	strip.add_child(wall)
	await physics_frame
	await process_frame
	await process_frame
	check(camera.position.z > wall.position.z + 0.25 and camera.position.z < car.position.z - 2.0, "Chase should stay between the wall and car.")
	wall.free()
	await physics_frame
	await process_frame
	check(car.position.z - camera.position.z < 5.9, "Chase snapped back after an obstruction.")
	for i in 40:
		await physics_frame
	check(absf(car.position.z - camera.position.z - 6.0) < 0.15, "Chase did not recover its distance.")
	car.position = Vector3(0, 0.06, 50)
	car.rotation.y = PI / 2
	car.reset_physics_interpolation()
	await process_frame
	await process_frame
	check(camera.position.x < -5.8 and absf(camera.position.z - 50) < 0.1, "Chase did not follow a reset.")
	# Moving the mouse up looks up in both views: the chase camera drops to do it.
	mouse_button(true)
	var level := camera.position.y
	camera.look_by(Vector2(0, -80))
	await process_frame
	await process_frame
	check(camera.position.y < level - 0.3 and camera.global_basis.z.y < -0.01, "Mouse up must look up in chase view.")
	camera.glance = Vector2.ZERO
	mouse_button(false)
	await process_frame
	mouse_button(true)
	move_mouse(500)
	await process_frame
	await process_frame
	check(camera.global_basis.z.z < -0.9, "Dragging right should orbit to look right.")
	mouse_button(false)
	for i in 60:
		await physics_frame
	check(camera.global_basis.z.z < -0.9, "The view must stay where it was put while the car stands.")
	car.linear_velocity = Vector3(5, 0, 0)
	for i in 180:
		await physics_frame
	check(camera.global_basis.z.x < -0.95, "Driving off must bring the view back behind the car.")
	# Reversing shows what is behind; driving on brings the view back.
	car.reversing = true
	car.linear_velocity = Vector3(-3, 0, 0)
	for i in 150:
		await physics_frame
	check(camera.position.x > car.position.x + 5.0 and camera.global_basis.z.x > 0.9, "Reversing must look backwards.")
	car.reversing = false
	car.linear_velocity = Vector3(5, 0, 0)
	for i in 150:
		await physics_frame
	check(camera.position.x < car.position.x - 5.0, "Driving forward must look forward again.")
	car.linear_velocity = Vector3.ZERO
	var key := InputEventKey.new()
	key.physical_keycode = KEY_C
	tap(key)
	await process_frame
	await process_frame
	check(camera.position.distance_to(car.position) < 1.5, "C did not enter the cockpit.")
	var glass: Node3D = car.get_node("DriverEye").parts.glass[0]
	check(not glass.visible and car.to_local(camera.position).z > -0.2, "Tint or seat blocks junction views.")
	var steering := car.get_node("SteeringWheel") as Node3D
	var hub := car.to_local(steering.global_position)
	var driver := car.to_local(camera.position)
	check(driver.x < -0.25 and absf(driver.x - hub.x) < 0.02 and driver.z < hub.z, "The driver must sit behind the wheel on the right.")
	var eye := camera.position
	mouse_button(true)
	move_mouse(-500)
	await process_frame
	await process_frame
	check(camera.global_basis.z.z > 0.9 and camera.position.is_equal_approx(eye), "Looking left should turn in place.")
	mouse_button(false)
	car.position.z = 0
	car.reset_physics_interpolation()
	for i in 35:
		await physics_frame
	check(camera.position.distance_to(car.position) < 1.5 and camera.global_basis.z.x < -0.95, "Reset lost the forward cockpit view.")
	var button := InputEventJoypadButton.new()
	button.button_index = JOY_BUTTON_RIGHT_STICK
	tap(button)
	await process_frame
	await process_frame
	check(camera.position.x < -5.8, "Right stick click did not return to chase.")
	check(glass.visible, "Chase view lost the windshield.")
	strip.free()
	var quickstep := preload("res://scenes/test/quickstep_speed_strip.tscn").instantiate()
	quickstep.get_node("Audio").free()
	root.add_child(quickstep)
	tap(key)
	await process_frame
	await process_frame
	check(quickstep.get_node("Camera").position.z < -5.8, "Quickstep needs to stay in chase.")
	if not failed:
		print("Driving camera passed.")
	quit(int(failed))


func tap(event: InputEvent) -> void:
	event.pressed = true
	root.push_input(event)
	event.pressed = false
	root.push_input(event)


func mouse_button(pressed: bool) -> void:
	var button := InputEventMouseButton.new()
	button.button_index = MOUSE_BUTTON_RIGHT
	button.pressed = pressed
	root.push_input(button)


func move_mouse(amount: float) -> void:
	var motion := InputEventMouseMotion.new()
	motion.screen_relative = Vector2(amount, 0)
	root.push_input(motion)
