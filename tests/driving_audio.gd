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
	if not failed:
		print("Driving audio passed: engine response, no tyre loops, coastal surf retained.")
	quit(int(failed))
