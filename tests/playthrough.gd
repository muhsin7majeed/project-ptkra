extends SceneTree

# Plays the opening of a career by pressing real keys, then a gamepad: title,
# garage, registration, two fares and repayment. Run with --fixed-fps 60.
const PATH := "user://ptkr-play-check.cfg"
var failed := false
var career: Node
var world: Node3D
var car: RigidBody3D
var held := {}
var pad := false
var driven := 0.0
var clock := 0.0


func _initialize() -> void:
	call_deferred("run")


func run() -> void:
	if FileAccess.file_exists(PATH):
		printerr("Refusing to overwrite an earlier play-through save.")
		quit(1)
		return
	career = load("res://scenes/career/career.tscn").instantiate()
	career.save_path = PATH
	root.add_child(career)
	tap(KEY_ENTER)
	await process_frame
	tap(KEY_ENTER)
	await process_frame
	world = career.world
	if world == null:
		printerr("Two presses of Enter should start the first drive.")
		career.free()
		quit(1)
		return
	car = world.get_node("Car")
	# Other traffic has its own check; here it would only add chance.
	for part in ["Traffic", "LaneTraffic"]:
		world.get_node(part).process_mode = Node.PROCESS_MODE_DISABLED
	await go(world.registration_bay, 90.0, func() -> bool: return career.save.registered)
	check(career.save.registered, "The keyboard drive did not reach registration.")
	var fares: Node3D = world.get_node_or_null("TaxiFares")
	if fares != null:
		tap(KEY_E)
		await go(fares.trip.pickup_bay, 90.0, func() -> bool: return fares.trip.stage == 1)
		check(fares.trip.stage == 1, "The first passenger never boarded.")
		await go(fares.trip.dropoff_bay, 90.0, func() -> bool: return fares.trip.stage == 2)
		check(fares.trip.stage == 2 and career.save.balance >= 60, "The first fare was not paid.")
		release()
		# Now a longer trip, on the gamepad only.
		pad = true
		while not fares.waiting_for_answer():
			await physics_frame
		fares.jobs[fares.offer] = fares.make_job(1, 4)
		fares.start_offer()
		pad_tap(JOY_BUTTON_A)
		driven = 0.0
		clock = 0.0
		await go(fares.trip.pickup_bay, 120.0, func() -> bool: return fares.trip.stage == 1)
		check(fares.trip.stage == 1, "The gamepad drive did not reach its passenger.")
		driven = 0.0
		clock = 0.0
		await go(fares.trip.dropoff_bay, 240.0, func() -> bool: return fares.trip.stage == 2)
		check(fares.trip.stage == 2, "The longer fare was not completed.")
		var fare: int = fares.trip.fare
		var debt: int = career.save.debt
		var owned: int = career.save.balance
		pad_tap(JOY_BUTTON_DPAD_DOWN)
		check(career.save.debt == debt - owned and career.save.balance == 0, "The gamepad must repay the loan.")
		if not failed:
			print("Play-through passed on keyboard and gamepad. The long fare: %.1f km in %.0f s (%.0f km/h average) for ₹%d." % [driven / 1000.0, clock, driven / clock * 3.6, fare])
	release()
	career.free()
	DirAccess.remove_absolute(PATH)
	quit(int(failed))


# Follows the map's route on the left of the road and parks in the bay.
func go(bay: Transform3D, limit: float, done: Callable) -> void:
	var line: PackedVector2Array = world.road_map().path(flat(car.position), flat(bay.origin))
	var points: Array[Vector2] = []
	for i in line.size() - 1:
		var way := (line[i + 1] - line[i]).normalized()
		points.append(line[i] + Vector2(way.y, -way.x) * 1.3)
	var arrival := (line[-1] - line[maxi(0, line.size() - 6)]).normalized()
	var along := flat(bay.basis.z) * signf(arrival.dot(flat(bay.basis.z)))
	while points.size() > 1 and points[-1].distance_to(flat(bay.origin)) < 17.0:
		points.pop_back()
	for reach in [-8.0, -5.0, -2.5, 0.0, 3.0, 8.0]:
		points.append(flat(bay.origin) + along * reach)
	var at := 0
	var waited := 0.0
	while waited < limit and not done.call():
		var here := flat(car.position)
		while at < points.size() - 1 and points[at].distance_to(here) < 4.2 + car.linear_velocity.length() * 0.28:
			at += 1
		var local := car.global_transform.affine_inverse() * Vector3(points[at].x, car.position.y, points[at].y)
		var turn := atan2(local.x, local.z)
		var bend := 0.0
		if at + 5 < points.size():
			bend = absf((points[at + 2] - points[at]).angle_to(points[at + 5] - points[at + 3]))
		var speed := car.linear_velocity.length()
		var left := (flat(bay.origin) - here).dot(along) if here.distance_to(flat(bay.origin)) < 22.0 else 99.0
		var target := clampf(17.0 - bend * 10.0 - absf(turn) * 12.0, 5.0, 17.0)
		target = minf(target, sqrt(maxf(0.0, 2.0 * 2.2 * (left - 0.2))))
		steer(clampf(turn * 2.4, -1.0, 1.0))
		pedals(target - speed, target)
		await physics_frame
		waited += 1.0 / 60.0
		clock += 1.0 / 60.0
		driven += speed / 60.0
	pedals(-3.0, 0.0)
	if not done.call():
		printerr("Stopped %.1f m from the bay at %s." % [flat(car.position).distance_to(flat(bay.origin)), car.position])


func flat(point: Vector3) -> Vector2:
	return Vector2(point.x, point.z)


# Positive turn is to the car's left.
func steer(amount: float) -> void:
	if pad:
		axis(JOY_AXIS_LEFT_X, -amount)
		return
	# Keys are all or nothing, so tap them to hold a gentle line.
	var tick := fmod(clock, 0.1) / 0.1
	hold(KEY_A, amount > 0.04 and absf(amount) > tick)
	hold(KEY_D, amount < -0.04 and absf(amount) > tick)


func pedals(want: float, target: float) -> void:
	var gas := want > 0.3 and target > 0.4
	var brake := want < -0.8 or target < 0.4 and car.linear_velocity.length() > 0.12
	if pad:
		axis(JOY_AXIS_TRIGGER_RIGHT, clampf(want * 0.35, 0.0, 1.0) if gas else 0.0)
		axis(JOY_AXIS_TRIGGER_LEFT, clampf(-want * 0.35, 0.25, 1.0) if brake else 0.0)
		return
	hold(KEY_W, gas)
	hold(KEY_S, brake)


func hold(code: Key, down: bool) -> void:
	if held.get(code, false) == down:
		return
	held[code] = down
	var event := InputEventKey.new()
	event.physical_keycode = code
	event.keycode = code
	event.pressed = down
	Input.parse_input_event(event)


func axis(index: JoyAxis, value: float) -> void:
	var event := InputEventJoypadMotion.new()
	event.axis = index
	event.axis_value = value
	Input.parse_input_event(event)


func release() -> void:
	for code: Key in held:
		hold(code, false)
	for index in [JOY_AXIS_LEFT_X, JOY_AXIS_TRIGGER_LEFT, JOY_AXIS_TRIGGER_RIGHT]:
		axis(index, 0.0)


func tap(code: Key) -> void:
	for down in [true, false]:
		var event := InputEventKey.new()
		event.physical_keycode = code
		event.keycode = code
		event.pressed = down
		root.push_input(event)


func pad_tap(index: JoyButton) -> void:
	for down in [true, false]:
		var event := InputEventJoypadButton.new()
		event.button_index = index
		event.pressed = down
		root.push_input(event)


func check(ok: bool, message: String) -> void:
	if not ok:
		failed = true
		printerr(message)
