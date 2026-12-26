extends SceneTree


func _initialize() -> void:
	call_deferred("run")


func run() -> void:
	var failed := false
	for scene in ["test/kiri86_speed_strip", "test/quickstep_speed_strip", "world/north_alappuzha", "world/coast_road"]:
		var world := (load("res://scenes/%s.tscn" % scene) as PackedScene).instantiate()
		root.add_child(world)
		var audio := world.get_node("Audio")
		var engine := audio.get_node("Engine") as AudioStreamPlayer
		if audio.has_node("Tire") or audio.has_node("Gravel") or audio.has_node("Surf") != scene.begins_with("world/"):
			printerr("%s should have engine audio and only coastal scenes should have surf; no tyre loops." % scene)
			failed = true
		audio.car.engine_rpm = 900.0
		audio.car.throttle = 0.0
		audio._process(3.0)
		if audio.car.engine_id != "":
			# A car with a real engine: see the ladder check below.
			world.free()
			continue
		var idle_pitch := engine.pitch_scale
		var idle_db := engine.volume_db
		audio.car.engine_rpm = 3600.0
		audio.car.throttle = 1.0
		audio.car.shift_engagement = 1.0
		audio._process(3.0)
		var loaded_db := engine.volume_db
		audio.car.shift_engagement = 0.25
		audio._process(3.0)
		if engine.stream == null or engine.pitch_scale <= idle_pitch or loaded_db <= idle_db or engine.volume_db >= loaded_db:
			printerr("%s lost engine response to revs, throttle or shifting." % scene)
			failed = true
		world.free()
	failed = check_engines() or failed
	if not failed:
		print("Driving audio passed: engine response, no tyre loops, coastal surf retained.")
	quit(int(failed))


# Every car's engine must sound at any revs, change with load, and hand over
# between loops without a gap or a jump in loudness.
func check_engines() -> bool:
	var bad := false
	var Cars := preload("res://scenes/career/cars.gd")
	for id: String in Cars.LIST:
		var car: RigidBody3D = preload("res://scenes/vehicle/car_builder.gd").build({"id": id, "registered": true})
		car.freeze = true
		root.add_child(car)
		var sound := preload("res://scenes/vehicle/engine_sound.gd").new()
		root.add_child(sound)
		sound.setup(car, null)
		for work: float in [0.0, 0.5, 1.0]:
			var before := -1.0
			for rpm in range(int(car.idle_rpm), int(car.red_rpm) + 50, 25):
				sound.rpm = float(rpm)
				sound.work = work
				var power := {"on": 0.0, "off": 0.0}
				var wanted: Dictionary = sound.mix()
				for side: String in power:
					for step: Dictionary in sound.ladder[side]:
						if wanted.has(step.player):
							var idles: bool = step == sound.ladder[side][0]
							power[side] += wanted[step.player][1] * (sqrt(work if side == "on" else 1.0 - work) if idles else 1.0)
							var stretch: float = rpm / step.rpm
							if wanted[step.player][1] > 0.02 and (stretch > 2.1 or stretch < 0.5):
								printerr("%s stretches a loop %.2f times at %d rpm." % [id, stretch, rpm])
								bad = true
				var level: float = power.on * power.on + power.off * power.off
				if level < 0.5 or before > 0.0 and absf(level - before) > 0.12:
					printerr("%s has a gap or a jump at %d rpm, load %.1f: %.2f after %.2f." % [id, rpm, work, level, before])
					bad = true
				before = level
		if sound.loudness(1.0, 1.0) < sound.loudness(0.0, 0.0) + 8.0:
			printerr("%s is no louder working than idling." % id)
			bad = true
		sound.free()
		car.free()
	return bad
