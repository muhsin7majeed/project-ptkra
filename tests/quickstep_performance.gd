extends SceneTree

const SECONDS := 125

var failed := false


func _initialize() -> void:
	call_deferred("run")


func run() -> void:
	var strip := preload("res://scenes/test/quickstep_speed_strip.tscn").instantiate()
	root.add_child(strip)
	var car := strip.get_node("Car") as RigidBody3D
	for i in 70:
		await physics_frame

	var key := InputEventKey.new()
	key.physical_keycode = KEY_W
	key.pressed = true
	Input.parse_input_event(key)
	var dt := 1.0 / Engine.physics_ticks_per_second
	var seconds_to := {80: -1.0, 100: -1.0, 140: -1.0}
	var gears: Array[int] = [1]
	var shifts_with_rpm_drop := 0
	var last_rpm := float(car.get("engine_rpm"))
	var dip_ticks := 0
	var last_window_min := INF
	var peak := 0.0
	for i in SECONDS * Engine.physics_ticks_per_second:
		await physics_frame
		if i == 1:
			check(is_equal_approx(Input.get_action_strength(&"drive_accelerate"), 1.0), "Holding W must give full throttle.")
		var speed := car.linear_velocity.dot(car.basis.z) * 3.6
		var gear := int(car.get("gear"))
		var rpm := float(car.get("engine_rpm"))
		if gear != gears[-1]:
			gears.append(gear)
			(verify_shift.bind(car, last_rpm, gear)).call_deferred()
			print("Gear %d at %.1f km/h" % [gear, speed])
		if rpm < last_rpm - 30.0:
			shifts_with_rpm_drop += 1
		if "shift_engagement" in car and float(car.get("shift_engagement")) < 0.5:
			dip_ticks += 1
		last_rpm = rpm
		for target: int in seconds_to:
			if seconds_to[target] < 0.0 and speed >= target:
				seconds_to[target] = i * dt
		peak = maxf(peak, speed)
		if i * dt >= SECONDS - 5:
			last_window_min = minf(last_window_min, speed)

	print("0–80: %.2f s; 0–100: %.2f s; 0–140: %.2f s; peak: %.2f km/h; last 5 s minimum: %.2f km/h" % [seconds_to[80], seconds_to[100], seconds_to[140], peak, last_window_min])
	check(gears == [1, 2, 3, 4, 5], "Full throttle should climb exactly five forward gears without hunting.")
	check(shifts_with_rpm_drop >= 4 and dip_ticks >= 8, "Shifts should lower engine RPM and briefly reduce drive.")
	check(seconds_to[80] >= 8.0 and seconds_to[80] <= 12.0, "0–80 should take about 9–11 seconds.")
	check(seconds_to[100] >= 12.0 and seconds_to[100] <= 17.0, "0–100 should take about 13–16 seconds.")
	check(seconds_to[140] - seconds_to[100] > seconds_to[80], "100–140 should take longer than 0–80.")
	check(last_window_min >= 147.0 and peak <= 153.0, "Speed should settle near 150 km/h in the last five seconds.")
	check(int(car.get("grounded_wheels")) == 4, "The car must remain on the road at top speed.")
	quit(int(failed))


func verify_shift(car: RigidBody3D, rpm_before: float, gear: int) -> void:
	for i in 32:
		await physics_frame
	check(float(car.get("engine_rpm")) < rpm_before - 220.0, "RPM should settle below the pre-shift revs in gear %d." % gear)


func check(condition: bool, message: String) -> void:
	if not condition:
		failed = true
		printerr(message)
