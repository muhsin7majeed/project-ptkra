extends RefCounted

const NEAREST_LAMPS := 12

var streetlights: Array[SpotLight3D] = []
var bulb: StandardMaterial3D
var boards: Array[StandardMaterial3D] = []
var sun: DirectionalLight3D
var environment: Environment
var sky := ShaderMaterial.new()
var water: Array[ShaderMaterial] = []
var road: ShaderMaterial
var sun_angle := INF
var turned_at := 0
var potholes: Array[ShaderMaterial] = []
var lane: StandardMaterial3D
var dry_color: Color
var dry_roughness: float
var rain := preload("res://scenes/world/rainfall.gd").new()
var shower := 0.0
var cloud := 0.0
var wet := 0.0
var daylight := 1.0
var lamps_on := false
var fair := false # Holds off cloud and rain.
var car: Node3D
var flash := 0.0 # Lightning, 0 to 1. The storm sets it.


func _init(world: Node3D) -> void:
	for pole in world.get_node("Streetlights").get_children():
		streetlights.append(pole.get_node("Light"))
		bulb = pole.get_node("Lens").material_override
	boards = world.get_node("Roadside").board_paints
	sun = world.get_node("Sun")
	var background := world.get_node("WorldEnvironment") as WorldEnvironment
	environment = background.environment.duplicate()
	background.environment = environment
	environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	environment.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	environment.tonemap_white = 1.6
	environment.adjustment_enabled = true
	environment.glow_enabled = true
	environment.glow_intensity = 0.35
	environment.glow_bloom = 0.04
	environment.glow_hdr_threshold = 0.95
	sun.directional_shadow_max_distance = 80.0
	sun.shadow_blur = 1.6
	# Shadows thin out over half their range; a short fade shows as a line.
	sun.directional_shadow_fade_start = 0.45
	sun.directional_shadow_mode = DirectionalLight3D.SHADOW_PARALLEL_2_SPLITS
	sky.shader = preload("res://scenes/world/career_sky.gdshader")
	environment.sky = Sky.new()
	environment.sky.radiance_size = Sky.RADIANCE_SIZE_32
	environment.sky.sky_material = sky
	for part in ["ArabianSea", "Pallanayaar", "InlandPonds", "Backwaters"]:
		water.append(world.get_node(part).get_active_material(0))
	road = world.get_node("NetworkRoad").get_active_material(0)
	lane = world.get_node("CoastalPocketRoad").get_active_material(0)
	dry_color = lane.albedo_color
	dry_roughness = lane.roughness
	potholes = world.get_node("Worn").looks
	car = world.get_node("Car")
	rain.setup(car)
	rain.set_meta(&"foreign", true)
	car.add_child(rain)
	car.refitted.connect(rain.fit)
	apply_time(17.0 * 3600.0)


# A moving sun redraws every shadow edge a little differently each frame, which
# shimmers. So shadows rest while the car does, and the sun catches up on the move.
func turn_sun(angle: float) -> void:
	var now := Time.get_ticks_msec()
	var passed := minf(0.1, (now - turned_at) / 1000.0)
	turned_at = now
	var behind := angle_difference(sun_angle, angle)
	if not is_finite(sun_angle) or absf(behind) > 0.35:
		sun_angle = angle
	else:
		var pace := 0.03 * smoothstep(1.5, 6.0, car.linear_velocity.length()) if car != null else 1.0
		if absf(behind) > 0.17:
			pace = maxf(pace, 0.001)
		sun_angle += clampf(behind, -pace * passed, pace * passed)
	sun.basis = Basis.looking_at(-Vector3(-sin(sun_angle), maxf(0.94 * cos(sun_angle) + 0.12, 0.02), 0.34 * cos(sun_angle) + 0.12).normalized())


func apply_time(seconds: float) -> void:
	var phase := fposmod(seconds / 3600.0 - 17.0, 6.0)
	cloud = smoothstep(0.9, 2.4, phase) * (1.0 - smoothstep(4.2, 5.8, phase))
	shower = smoothstep(2.6, 3.2, phase) * (1.0 - smoothstep(3.9, 4.4, phase))
	wet = smoothstep(2.6, 3.4, phase) * (1.0 - smoothstep(4.4, 5.9, phase))
	if fair:
		cloud = 0.0
		shower = 0.0
		wet = 0.0
	road.set_shader_parameter("wetness", wet)
	for look in potholes:
		look.set_shader_parameter("wetness", wet)
	lane.roughness = lerpf(dry_roughness, 0.36, wet)
	lane.albedo_color = dry_color.lerp(dry_color.darkened(0.3), wet)
	var angle := TAU * (seconds / 86400.0 - 0.5)
	var elevation := 0.94 * cos(angle) + 0.12
	var direction := Vector3(-sin(angle), elevation, 0.34 * cos(angle) + 0.12).normalized()
	daylight = smoothstep(-0.16, 0.32, elevation)
	rain.pour(shower, daylight, flash)
	var twilight := 1.0 - smoothstep(0.0, 0.4, absf(elevation))
	var lights_on := elevation < 0.07
	light_nearest(lights_on)
	if lights_on != lamps_on:
		lamps_on = lights_on
		# Brightness only: turning emission on or off rebuilds shaders and freezes a frame.
		bulb.emission_energy_multiplier = float(lights_on)
		for board in boards:
			board.emission_energy_multiplier = 0.9 if lights_on else 0.0
	sun.visible = elevation > 0.0
	turn_sun(angle)
	# A low sun is the best light for this place, so golden warmth starts early.
	var golden := (1.0 - smoothstep(0.12, 0.72, elevation)) * daylight
	sun.light_energy = lerpf(1.3, 1.55, golden) * smoothstep(0.0, 0.2, elevation) * (1.0 - cloud * 0.88)
	sun.light_color = Color("fff3dc").lerp(Color("ffc27a"), golden).lerp(Color("ff8a4c"), twilight * 0.7)
	environment.ambient_light_energy = lerpf(0.5, 0.58, daylight) + 0.12 * cloud * daylight + 1.5 * flash
	environment.ambient_light_color = Color("5b74ad").lerp(Color("a9c6ee"), daylight).lerp(Color("c4aec4"), golden * 0.3).lerp(Color("cfdcff"), flash * 0.8)
	var horizon := Color("192844").lerp(Color("d2e5eb"), daylight).lerp(Color("ffa569"), twilight * 0.85)
	horizon = horizon.lerp(Color("24334b").lerp(Color("a0b0c0"), daylight), cloud)
	environment.fog_light_color = horizon
	environment.fog_density = 0.0011 + cloud * 0.001 + shower * 0.0035 + golden * 0.0011
	environment.fog_sun_scatter = 0.35 * golden * (1.0 - cloud)
	# Mist lies low over water and fields at both ends of the day.
	environment.fog_height = 1.2
	environment.fog_height_density = 0.012 * maxf(golden, twilight) * (1.0 - shower)
	environment.adjustment_saturation = 1.12 + 0.08 * golden - 0.18 * cloud
	environment.adjustment_contrast = 1.05
	environment.adjustment_brightness = 1.02
	sky.set_shader_parameter("daylight", daylight)
	sky.set_shader_parameter("flash", flash)
	sky.set_shader_parameter("overcast", cloud)
	sky.set_shader_parameter("drift", angle * 2.0)
	sky.set_shader_parameter("horizon", horizon)
	sky.set_shader_parameter("zenith", Color("071128").lerp(Color("427cbc"), daylight))
	sky.set_shader_parameter("sun_direction", direction)
	for surface in water:
		surface.set_shader_parameter("daylight", daylight)
		surface.set_shader_parameter("sun_direction", direction)


# The renderer lights each mesh with eight lamps at most. Roads are split into
# sections, but only the closest streetlights shine, which leaves room for the
# headlights. Every lamp head still glows.
func light_nearest(lit: bool) -> void:
	var here := car.global_position
	var order: Array[Vector2] = []
	for i in streetlights.size():
		streetlights[i].visible = false
		if lit:
			order.append(Vector2(streetlights[i].global_position.distance_squared_to(here), i))
	order.sort()
	for pick in order.slice(0, NEAREST_LAMPS):
		streetlights[int(pick.y)].visible = true
