extends SceneTree

var failed := false


func _initialize() -> void:
	call_deferred("run")


func run() -> void:
	var lab := preload("res://scenes/test/vehicle_lab.tscn").instantiate()
	root.add_child(lab)
	await physics_frame
	await physics_frame

	var car := lab.get_node("Car/Quickstep") as Node3D
	for wheel_name in ["wheel_fl", "wheel_fr", "wheel_rl", "wheel_rr"]:
		var wheel := car.find_child(wheel_name, true, false) as Node3D
		check(wheel != null, "Missing wheel node: " + wheel_name)
		if wheel == null:
			continue
		var pivot := car.to_local(wheel.global_position)
		check(absf(pivot.x) > 0.7 and absf(pivot.x) < 0.9, "Wheel pivot off axle width: " + wheel_name)
		check(pivot.y > 0.25 and pivot.y < 0.4, "Wheel pivot off the ground: " + wheel_name)
		var expected_z := 1.28 if wheel_name.begins_with("wheel_f") else -1.28
		check(is_equal_approx(pivot.z, expected_z), "Wheel pivot off axle length: " + wheel_name)

	check_surface(lab, Vector3(0, 0, 4), "Asphalt", 0.0)
	check_surface(lab, Vector3(4, 0, 4), "RightShoulder", 0.0)
	check_surface(lab, Vector3(0, 0, 20), "Asphalt", 0.13)
	check_surface(lab, Vector3(12, 0, 79), "Asphalt", 2.8)
	check_surface(lab, Vector3(6, 0, 41), "Asphalt", 0.0)

	for action in [&"drive_accelerate", &"drive_brake", &"drive_left", &"drive_right", &"drive_reset"]:
		var events := InputMap.action_get_events(action)
		check(events.any(func(event): return event is InputEventKey), "Missing keyboard binding: " + action)
		check(events.any(func(event): return event is InputEventJoypadMotion or event is InputEventJoypadButton), "Missing gamepad binding: " + action)

	if not failed:
		print("Vehicle lab smoke check passed (wheel pivots, road collision, input bindings).")
	quit(int(failed))


func check_surface(lab: Node3D, point: Vector3, expected_name: String, height: float) -> void:
	var query := PhysicsRayQueryParameters3D.create(point + Vector3.UP * 8.0, point - Vector3.UP * 2.0)
	var hit := lab.get_world_3d().direct_space_state.intersect_ray(query)
	if hit.is_empty():
		check(false, "No surface hit at %s" % point)
		return
	check(hit.collider.get_parent().name == expected_name, "Unexpected surface at %s: %s" % [point, hit.collider.get_parent().name])
	check(absf(hit.position.y - height) < 0.01, "Unexpected surface height at %s: %s" % [point, hit.position.y])


func check(condition: bool, message: String) -> void:
	if not condition:
		failed = true
		printerr(message)
