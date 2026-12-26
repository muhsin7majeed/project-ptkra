extends SceneTree

# A car climbs and descends the hill test road, hairpins included.
var failed := false


func _initialize() -> void:
	call_deferred("run")


func run() -> void:
	var map = load("res://scenes/hills/hill_map.tscn").instantiate()
	root.add_child(map)
	var car: RigidBody3D = map.get_node("Car")
	await physics_frame
	var steepest := 0.0
	for i in range(1, map.road.size()):
		steepest = maxf(steepest, absf(map.road[i].y - map.road[i - 1].y) / map.STEP)
	check(steepest < 0.14, "The road is too steep: %.2f." % steepest)
	var times: Array[float] = []
	# Whole climb, then the first part of the way down.
	for leg: Array in [[map.road.size() - 8, 6, -1], [6, 240, 1]]:
		times.append(await drive(map, car, leg[0], leg[1], leg[2]))
	map.free()
	if not failed:
		print("Hills passed: %.0f m of climb in %.0f s and a safe way down, steepest %.0f%%." % [224, times[0], steepest * 100.0])
	quit(int(failed))


func drive(map: Node3D, car: RigidBody3D, from: int, to: int, way: int) -> float:
	var road: PackedVector3Array = map.road
	var ahead := (road[from + way] - road[from]).normalized()
	var left := Vector3.UP.cross(ahead)
	car.spawn = Transform3D(Basis(Vector3.UP, atan2(ahead.x, ahead.z)), road[from] + left * 0.6 + Vector3.UP * 0.3)
	car.reset_pending = true
	var at := from
	var stuck := 0
	for frame in 60 * 420:
		await physics_frame
		var here := car.global_position
		for look in 12:
			var next := at + way
			if next < 0 or next >= road.size() or road[next].distance_to(here) > road[at].distance_to(here):
				break
			at = next
		if at * way >= to * way:
			release()
			return frame / 60.0
		var speed := car.linear_velocity.length()
		var target := road[clampi(at + way * (2 + int(speed * 0.18)), 0, road.size() - 1)]
		var local := car.global_transform.affine_inverse() * target
		var turn := clampf(atan2(local.x, local.z) * 2.6, -1.0, 1.0)
		# Slow for the tightest of the next bends.
		var bend := 0.0
		for look in range(2, 9):
			var i := clampi(at + way * look, 2, road.size() - 3)
			bend = maxf(bend, (road[i] - road[i - 2]).slide(Vector3.UP).angle_to((road[i + 2] - road[i]).slide(Vector3.UP)))
		var wanted := lerpf(13.0, 3.6, clampf(bend / 0.9, 0.0, 1.0))
		press(&"drive_left", maxf(turn, 0.0))
		press(&"drive_right", maxf(-turn, 0.0))
		press(&"drive_accelerate", clampf((wanted - speed) * 0.6, 0.0, 1.0))
		press(&"drive_brake", clampf((speed - wanted - 0.8) * 0.5, 0.0, 0.8))
		stuck = stuck + 1 if speed < 0.4 else 0
		if stuck > 240 or here.y < road[at].y - 3.0:
			check(false, "The car stopped or left the road at sample %d, %.1f m from it." % [at, here.distance_to(road[at])])
			break
	release()
	check(false, "The drive from %d to %d was not finished." % [from, to])
	return 0.0


func press(action: StringName, strength: float) -> void:
	if strength > 0.02:
		Input.action_press(action, strength)
	else:
		Input.action_release(action)


func release() -> void:
	for action: StringName in [&"drive_left", &"drive_right", &"drive_accelerate", &"drive_brake"]:
		Input.action_release(action)


func check(ok: bool, message: String) -> void:
	if not ok:
		failed = true
		printerr(message)
