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
	world.car_choice = {"id": "kiri86", "registered": true}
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
	# Sunset is clear, warm by the sun and cooler opposite, and the lamps are warm.
	weather.apply_time(18.45 * 3600.0)
	var glow: Color = weather.sky.get_shader_parameter("glow")
	var far: Color = weather.sky.get_shader_parameter("far")
	check(weather.cloud < 0.01 and glow.r - glow.b > 0.5 and far.b > glow.b, "Sunset must burn on one side of the sky.")
	check(weather.glow.multimesh.instance_count > 1000 and weather.glow.visible, "Homes and shops need their lamps.")
	weather.apply_time(22.0 * 3600.0)
	check(weather.glow.visible and weather.streetlights.all(func(light: SpotLight3D) -> bool: return light.light_color.r - light.light_color.b > 0.3), "Night lamps must be warm.")
	weather.apply_time(12.0 * 3600.0)
	check(not weather.glow.visible, "Lamps are off by day.")
	weather.apply_time(0.0)
	var ambient := world.get_node("WorldEnvironment").environment.ambient_light_energy as float
	check(sun.light_energy == 0 and ambient > 0, "Midnight has no direct sun.")
	var night: float = ambient * world.get_node("WorldEnvironment").environment.ambient_light_color.get_luminance()
	weather.apply_time(12.0 * 3600.0)
	var noon: float = world.get_node("WorldEnvironment").environment.ambient_light_energy * world.get_node("WorldEnvironment").environment.ambient_light_color.get_luminance()
	check(night < noon * 0.65, "Nights must be clearly darker than days.")
	weather.apply_time(0.0)
	weather.apply_time(86399.9)
	check(absf(world.get_node("WorldEnvironment").environment.ambient_light_energy - ambient) < 0.001, "Lighting jumps at midnight.")
	var road := world.get_node("NetworkRoad").get_active_material(0) as ShaderMaterial
	var lane := world.get_node("CoastalPocketRoad").get_active_material(0) as StandardMaterial3D
	var dry := lane.roughness
	weather.apply_time(20.5 * 3600.0)
	if not world.has_node("Car/Rain"):
		printerr("Career showers need local rain.")
		quit(1)
		return
	check(world.get_node("Car/Rain").visible and road.get_shader_parameter("wetness") > 0.9 and lane.roughness < dry, "Both asphalt roads should get wet in the shower.")
	var wet_density: float = weather.environment.fog_density
	weather.apply_time(21.5 * 3600.0)
	check(not world.get_node("Car/Rain").visible and lane.roughness < dry, "Road should stay damp while the sky clears.")
	weather.apply_time(17.0 * 3600.0)
	check(is_equal_approx(lane.roughness, dry) and road.get_shader_parameter("wetness") == 0.0 and weather.environment.fog_density < wet_density, "Dry afternoon should restore dry surfaces and visibility.")
	weather.apply_time(20.5 * 3600.0)
	check(weather.environment.fog_density == wet_density and world.get_node("Car/Rain").visible, "Restoring time should restore the shower.")
	var lamps := world.get_node_or_null("Streetlights")
	if lamps == null:
		printerr("Missing lamps at the career stops and lane junctions.")
		quit(1)
		return
	await physics_frame
	await physics_frame
	check(lamps.get_child_count() == 5 + world.get_node("Roadside").lamp_sites().size(), "Light the stops, junctions and shop streets.")
	for pole: Node3D in lamps.get_children():
		var query := PhysicsRayQueryParameters3D.create(pole.position + Vector3.UP * 3.0, pole.position - Vector3.UP)
		var hit: Dictionary = world.get_world_3d().direct_space_state.intersect_ray(query)
		check(not hit.is_empty() and hit.collider.get_parent().name == &"Ground", "Lamp %d at %s obstructs %s" % [pole.get_index(), pole.position, hit.collider.get_parent().name if not hit.is_empty() else "missing ground"])
	for pole: Node3D in lamps.get_children().slice(0, 12):
		world.get_node("Car").global_position = pole.position
		weather.apply_time(20.5 * 3600.0)
		check(pole.get_node("Light").visible, "Night fare needs street lighting.")
		# Each road section takes eight lamps at most, and the car brings two.
		var section := Rect2(Vector2(floorf(pole.position.x / world.SECTION), floorf(pole.position.z / world.SECTION)) * world.SECTION, Vector2.ONE * world.SECTION).grow(17.0)
		var shining: int = weather.streetlights.filter(func(light: SpotLight3D) -> bool: return light.visible and section.has_point(Vector2(light.global_position.x, light.global_position.z))).size()
		check(shining <= 6, "%d streetlights on one section leave none for the headlights." % shining)
	weather.apply_time(7.0 * 3600.0)
	for pole in lamps.get_children():
		check(not pole.get_node("Light").visible, "Streetlights must switch off after sunrise.")
	var other := district.instantiate()
	other.get_node("Audio").free()
	root.add_child(other)
	check(other.get("weather") == null and other.get_node("WorldEnvironment").environment != world.get_node("WorldEnvironment").environment, "Career weather leaked into free drive.")
	if not failed:
		print("Career weather passed.")
	quit(int(failed))
