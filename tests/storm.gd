extends SceneTree

var failed := false


func _initialize() -> void:
	call_deferred("run")


func check(ok: bool, message: String) -> void:
	if not ok:
		printerr(message)
		failed = true


func run() -> void:
	var world := preload("res://scenes/world/north_alappuzha.tscn").instantiate()
	world.car_choice = {"id": "kiri86", "registered": true}
	world.career_mode = true
	root.add_child(world)
	await process_frame
	var weather = world.weather
	var storm := world.get_node("Storm")
	var nature := world.get_node("Nature")
	var car: RigidBody3D = world.get_node("Car")
	storm.set_process(false)
	nature.set_process(false)
	# Clear afternoon: birds, no thunder.
	weather.apply_time(17.0 * 3600.0)
	storm.until_strike = 0.0
	storm._process(0.1)
	check(storm.strikes == 0, "No lightning from a clear sky.")
	var clear: Dictionary = nature.targets()
	check(clear.birds > 0.4 and clear.rain == 0.0 and clear.insects < 0.5, "Afternoons belong to birds.")
	weather.apply_time(0.0)
	var night: Dictionary = nature.targets()
	check(night.insects > 0.6 and night.birds < 0.1, "Nights belong to insects.")
	# Heavy shower: lightning first, thunder after a wait that suits the distance.
	weather.apply_time(20.5 * 3600.0)
	var calm: float = weather.environment.ambient_light_energy
	storm.until_strike = 100.0
	storm.strike(680.0)
	storm._process(0.01)
	weather.apply_time(20.5 * 3600.0)
	check(weather.flash > 0.3 and weather.environment.ambient_light_energy > calm + 0.3, "Lightning should light up the land.")
	check(storm.pending.size() == 1 and absf(storm.pending[0].wait - 1.99) < 0.05, "Thunder should trail the flash by two seconds.")
	for i in 30:
		storm._process(0.1)
	weather.apply_time(20.5 * 3600.0)
	check(storm.pending.is_empty() and weather.flash == 0.0, "The flash should fade and the thunder should arrive.")
	# Never quicker than three flickers in any second, for photosensitive players.
	for i in 40:
		storm.strike(500.0)
		check(storm.pulses.size() <= 3 and storm.pulses[1].x >= 0.33, "Lightning flickers too fast.")
	storm.flashes = false
	storm._process(0.01)
	check(weather.flash == 0.0, "Flashes must be possible to turn off.")
	storm.flashes = true
	# Inside the car, rain on the roof takes over.
	var outside: Dictionary = nature.targets()
	world.get_node("Camera").cockpit = true
	var inside: Dictionary = nature.targets()
	check(inside.rain_roof > outside.rain_roof * 4.0, "Rain should drum on the roof inside the car.")
	for i in 60:
		nature._process(0.1)
	check(nature.muffle.cutoff_hz < 3000.0, "The cabin should muffle outside sounds.")
	# Rough ground is heard, dry asphalt is not.
	weather.apply_time(17.0 * 3600.0)
	car.linear_velocity = Vector3(0, 0, 15)
	car.grounded_wheels = 4
	car.loose_wheels = 0
	check(nature.targets().rough_road == 0.0, "Dry asphalt must stay quiet.")
	car.loose_wheels = 4
	var tyres: GDScript = preload("res://scenes/vehicle/road_sound.gd")
	check(world.has_node("RoadSound") and tyres.gravel_level(15.0, 1.0) > tyres.gravel_level(3.0, 0.25) + 8.0, "Rough ground should be heard, more at speed.")
	var bridge: Vector3 = world.layout.ring[490]
	car.global_position = bridge
	check(nature.nearness_to_water() > 0.3, "The river should be heard from the bridge.")
	world.free()
	if not failed:
		print("Storm passed: lightning, delayed thunder and sounds for the time, weather, seat and ground.")
	quit(int(failed))
