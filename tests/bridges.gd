extends SceneTree

# A car pushed against a bridge railing must slide along it and drive on.
var failed := false


func _initialize() -> void:
	call_deferred("run")


func run() -> void:
	var world := preload("res://scenes/world/north_alappuzha.tscn").instantiate()
	world.get_node("Audio").free()
	world.vehicle_scene = preload("res://scenes/vehicle/kiri86.tscn")
	world.career_mode = true
	root.add_child(world)
	await physics_frame
	var layout = world.layout
	var car: RigidBody3D = world.get_node("Car")
	for bridge: Dictionary in layout.bridges:
		for side: float in [-1.0, 1.0]:
			for heading: int in [1, -1]:
				var start: int = bridge.index - heading * 8
				var way: Vector3 = (layout.ring[start + heading] - layout.ring[start]).normalized()
				var outward: Vector3 = layout.lateral(layout.ring, start, true) * side
				# Aim about 20 degrees into the railing.
				var aim := (way + outward * 0.36).slide(Vector3.UP).normalized()
				car.spawn = Transform3D(Basis(Vector3.UP, atan2(aim.x, aim.z)), layout.ring[start] + Vector3.UP * 0.15)
				car.reset_pending = true
				for k in 20:
					await physics_frame
				car.linear_velocity = aim * 9.0
				Input.action_press(&"drive_accelerate", 0.6)
				var last: int = start
				for k in 480:
					await physics_frame
					last = layout.nearest_index(car.position)
					var gone: int = (last - start) * heading
					# Look where the road goes, as a driver would after the bump.
					var ahead: Vector3 = car.global_transform.affine_inverse() * layout.ring[last + heading * 5]
					var turn := clampf(atan2(ahead.x, ahead.z) * 2.0, -1.0, 1.0) if k > 30 else 0.0
					Input.action_press(&"drive_left", maxf(turn, 0.0))
					Input.action_press(&"drive_right", maxf(-turn, 0.0))
					if gone > 14:
						break
				for action in [&"drive_accelerate", &"drive_left", &"drive_right"]:
					Input.action_release(action)
				check((last - start) * heading > 14, "Stuck on the railing of %s at %s." % [bridge.name, car.position])
				check(car.position.y > layout.ring[last].y - 0.6 and car.basis.y.y > 0.7, "Left the deck of %s." % bridge.name)
	world.free()
	if not failed:
		print("Bridges passed: cars slide along every railing in both directions.")
	quit(int(failed))


func check(ok: bool, message: String) -> void:
	if not ok:
		failed = true
		printerr(message)
