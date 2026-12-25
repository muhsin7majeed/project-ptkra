extends SceneTree

var failed := false


func _initialize() -> void:
	call_deferred("run")


func check(ok: bool, message: String) -> void:
	if not ok:
		printerr(message)
		failed = true


func run() -> void:
	var district := preload("res://scenes/world/north_alappuzha.tscn")
	var world := district.instantiate()
	world.career_mode = true
	world.vehicle_scene = preload("res://scenes/vehicle/kiri86.tscn")
	world.get_node("Audio").free()
	root.add_child(world)
	var sun := world.get_node("Sun") as DirectionalLight3D
	if world.get("weather") == null:
		printerr("Career needs its own daylight cycle.")
		quit(1)
		return
	var weather = world.weather
	weather.apply_time(12.0 * 3600.0)
	check(sun.light_energy > 1.0 and sun.basis.z.y > 0.8, "Noon needs a high sun.")
	weather.apply_time(7.0 * 3600.0)
	check(sun.basis.z.x > 0.0 and sun.light_energy > 0, "Sun should rise in the east.")
	weather.apply_time(18.0 * 3600.0)
	check(sun.basis.z.x < 0.0 and sun.light_energy > 0, "Evening sun should face west.")
	weather.apply_time(0.0)
	var ambient := world.get_node("WorldEnvironment").environment.ambient_light_energy as float
	check(sun.light_energy == 0 and ambient > 0 and ambient < 0.4, "Midnight needs dim ambient light without direct sun.")
	weather.apply_time(86399.9)
	check(absf(world.get_node("WorldEnvironment").environment.ambient_light_energy - ambient) < 0.001, "Lighting jumps at midnight.")
	var other := district.instantiate()
	other.get_node("Audio").free()
	root.add_child(other)
	check(other.get("weather") == null and other.get_node("WorldEnvironment").environment != world.get_node("WorldEnvironment").environment, "Career weather leaked into free drive.")
	if not failed:
		print("Career weather passed.")
	quit(int(failed))
