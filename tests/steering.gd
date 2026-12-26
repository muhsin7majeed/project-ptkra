extends SceneTree

# Traffic must turn like vehicles, not like pointers: rear wheels roll without
# sliding, front wheels point where they go, and nothing twitches. The player's
# own wheels turn about their middles and keep spinning in the air.
const Builder := preload("res://scenes/vehicle/car_builder.gd")
var failed := false


func _initialize() -> void:
	call_deferred("run")


func run() -> void:
	await check_player_wheels()
	var world := preload("res://scenes/world/north_alappuzha.tscn").instantiate()
	world.get_node("Audio").free()
	world.car_choice = {"id": "ace", "registered": true}
	world.career_mode = true
	root.add_child(world)
	var traffic: Node3D = preload("res://scenes/traffic/traffic.gd").new()
	traffic.fixed_seed = 5
	world.add_child(traffic)
	traffic.setup(world)
	traffic.set_physics_process(false)
	var layout = world.layout
	var furthest := 0.0
	for i in traffic.line.size():
		furthest = maxf(furthest, Vector2(traffic.line[i].x - layout.ring[i].x, traffic.line[i].z - layout.ring[i].z).length() - layout.paved[i] + 2.0)
	check(furthest < 1.5, "Traffic's line leaves the road by %.1f m." % furthest)
	var turned := 0.0
	for kind: Callable in [func(v: Object) -> bool: return not v.wheels.is_empty(), func(v: Object) -> bool: return v.length > 8.0]:
		var vehicle: Object = traffic.idle.filter(kind)[0]
		for part: Array in [[330, 1], [1230, -1], [600, 1], [30, -1]]:
			vehicle.heading = part[1]
			vehicle.at = float(part[0])
			vehicle.speed = 5.0
			vehicle.rear_at = Vector3.INF
			traffic.place(vehicle, 0.0)
			var result := follow(vehicle, 700, func() -> void:
				vehicle.speed = traffic.corner_speed(vehicle)
				traffic.place(vehicle, 1.0 / 60.0))
			turned = maxf(turned, result.steer)
			check(result.slide < 0.1, "Rear wheels slide at %.2f m/s near %d." % [result.slide, part[0]])
			check(result.kick < 16.0, "A vehicle twitches near %d: %.0f rad/s²." % [part[0], result.kick])
	check(turned > 0.25, "Front wheels never turn in the sharp bends.")
	# Small streets, corners included.
	var quiet: Node3D = preload("res://scenes/traffic/lane_traffic.gd").new()
	world.add_child(quiet)
	quiet.setup(world, traffic)
	quiet.set_physics_process(false)
	for turn in 6:
		var route: PackedVector3Array = quiet.plan_route()
		if route.size() < 24:
			continue
		var vehicle: Object = quiet.idle[turn % quiet.idle.size()]
		vehicle.speed = 4.0
		vehicle.rear_at = Vector3.INF
		var trip := {"vehicle": vehicle, "route": route, "at": 4.0}
		quiet.place(trip, 0.0)
		var result := follow(vehicle, 900, func() -> void: quiet.drive(trip, 1.0 / 60.0))
		check(result.slide < 0.1 and result.kick < 12.0, "A street vehicle slides %.2f m/s or twitches %.0f rad/s²." % [result.slide, result.kick])
	world.free()
	if not failed:
		print("Steering passed: traffic rolls through every bend, and the player's wheels turn in place and spin in the air.")
	quit(int(failed))


# Moves a vehicle along and reports its worst sideways slide, kick and steering.
func follow(vehicle: Object, frames: int, move: Callable) -> Dictionary:
	var result := {"slide": 0.0, "kick": 0.0, "steer": 0.0}
	var rate := 0.0
	var axle := Vector3(0, 0, vehicle.rear_axle)
	for k in frames:
		var before: Transform3D = vehicle.body.global_transform
		move.call()
		var after: Transform3D = vehicle.body.global_transform
		var now := angle_difference(before.basis.get_euler().y, after.basis.get_euler().y) * 60.0
		if k > 3:
			result.slide = maxf(result.slide, absf((after.basis.inverse() * ((after * axle) - (before * axle)) * 60.0).x))
			result.kick = maxf(result.kick, absf(now - rate) * 60.0)
			result.steer = maxf(result.steer, absf(vehicle.steer))
		rate = now
	return result


func check_player_wheels() -> void:
	for id in ["ace", "eugene", "kiri86"]:
		var car := Builder.build({"id": id})
		root.add_child(car)
		car.position.y = 40.0
		await physics_frame
		await physics_frame
		# Full lock must not move a wheel's middle.
		var straight := middle(car, 0)
		car.steering = 0.5
		car.wheel_rates.fill(30.0)
		Input.action_press(&"drive_left")
		for i in 12:
			await physics_frame
		Input.action_release(&"drive_left")
		check(middle(car, 0).distance_to(straight) < 0.03, "%s swings its front wheel %.2f m out of place." % [id, middle(car, 0).distance_to(straight)])
		var before: float = car.wheel_spin[3]
		await physics_frame
		await physics_frame
		check(car.grounded_wheels == 0 and absf(angle_difference(before, car.wheel_spin[3])) > 0.4, "%s stops its wheels in the air." % id)
		# Moving forward, or the pedal would mean reverse.
		car.linear_velocity = car.basis.z * 12.0
		await physics_frame
		Input.action_press(&"drive_brake")
		for i in 60:
			await physics_frame
		Input.action_release(&"drive_brake")
		check(absf(car.wheel_rates[3]) < 1.0, "%s can't brake a wheel in the air." % id)
		car.free()


func middle(car: RigidBody3D, index: int) -> Vector3:
	var to_car := car.global_transform.affine_inverse()
	var wheel: Node3D = car.wheels[index]
	return car.middle_of(wheel, to_car, Vector3.ZERO)


func check(ok: bool, message: String) -> void:
	if not ok:
		failed = true
		printerr(message)
