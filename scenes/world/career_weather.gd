extends RefCounted

var streetlights: Array[SpotLight3D] = []
var bulb: StandardMaterial3D
var shop_glow: StandardMaterial3D
var sun: DirectionalLight3D
var environment: Environment
var sky := ShaderMaterial.new()
var water: Array[ShaderMaterial] = []
var road: ShaderMaterial
var lane: StandardMaterial3D
var dry_color: Color
var dry_roughness: float
var eye: Marker3D
var rain := CPUParticles3D.new()
var streaks := ShaderMaterial.new()


func _init(world: Node3D) -> void:
	for pole in world.get_node("Streetlights").get_children():
		streetlights.append(pole.get_node("Light"))
		bulb = pole.get_node("Lens").material_override
	shop_glow = world.get_node("Roadside").shop_glow
	sun = world.get_node("Sun")
	var background := world.get_node("WorldEnvironment") as WorldEnvironment
	environment = background.environment.duplicate()
	background.environment = environment
	environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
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
	eye = world.get_node_or_null("Car/DriverEye")
	build_rain(world.get_node("Car"))
	apply_time(17.0 * 3600.0)


func build_rain(car: Node3D) -> void:
	var drop := QuadMesh.new()
	drop.size = Vector2(0.016, 0.32)
	streaks.shader = preload("res://scenes/world/rain.gdshader")
	drop.material = streaks
	rain.name = "Rain"
	rain.mesh = drop
	rain.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	rain.amount = 3200
	rain.emitting = false
	rain.position.y = 10.0
	rain.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	rain.emission_box_extents = Vector3(19, 0.5, 19)
	rain.direction = Vector3(-0.11, -1, 0)
	rain.spread = 2.0
	rain.initial_velocity_min = 13.0
	rain.initial_velocity_max = 16.0
	car.add_child(rain)


func apply_time(seconds: float) -> void:
	var phase := fposmod(seconds / 3600.0 - 17.0, 6.0)
	var cloud := smoothstep(0.9, 2.4, phase) * (1.0 - smoothstep(4.2, 5.8, phase))
	var shower := smoothstep(2.6, 3.2, phase) * (1.0 - smoothstep(3.9, 4.4, phase))
	var wet := smoothstep(2.6, 3.4, phase) * (1.0 - smoothstep(4.4, 5.9, phase))
	rain.visible = shower > 0.0
	rain.emitting = rain.visible
	if rain.visible:
		streaks.set_shader_parameter("car_position", rain.get_parent().global_position)
		streaks.set_shader_parameter("intensity", shower)
	if eye != null:
		eye.set_rain(shower)
	road.set_shader_parameter("wetness", wet)
	lane.roughness = lerpf(dry_roughness, 0.36, wet)
	lane.albedo_color = dry_color.lerp(dry_color.darkened(0.3), wet)
	var angle := TAU * (seconds / 86400.0 - 0.5)
	var elevation := 0.94 * cos(angle) + 0.12
	var direction := Vector3(-sin(angle), elevation, 0.34 * cos(angle) + 0.12).normalized()
	var daylight := smoothstep(-0.16, 0.32, elevation)
	var twilight := 1.0 - smoothstep(0.0, 0.4, absf(elevation))
	var lights_on := elevation < 0.07
	if streetlights[0].visible != lights_on:
		for light in streetlights:
			light.visible = lights_on
		bulb.emission_enabled = lights_on
		shop_glow.emission_enabled = lights_on
	sun.visible = elevation > 0.0
	sun.basis = Basis.looking_at(-direction)
	sun.light_energy = 1.12 * smoothstep(0.0, 0.27, elevation) * (1.0 - cloud * 0.9)
	sun.light_color = Color("fff6e5").lerp(Color("ff9b58"), twilight)
	environment.ambient_light_energy = lerpf(0.22, 0.62, daylight)
	environment.ambient_light_color = Color("647dad").lerp(Color("c6dbf4"), daylight)
	var horizon := Color("192844").lerp(Color("d2e5eb"), daylight).lerp(Color("ffa569"), twilight * 0.85)
	horizon = horizon.lerp(Color("24334b").lerp(Color("a0b0c0"), daylight), cloud)
	environment.fog_light_color = horizon
	environment.fog_density = 0.00135 + cloud * 0.001 + shower * 0.004
	sky.set_shader_parameter("daylight", daylight)
	sky.set_shader_parameter("overcast", cloud)
	sky.set_shader_parameter("drift", angle * 2.0)
	sky.set_shader_parameter("horizon", horizon)
	sky.set_shader_parameter("zenith", Color("071128").lerp(Color("427cbc"), daylight))
	sky.set_shader_parameter("sun_direction", direction)
	for surface in water:
		surface.set_shader_parameter("daylight", daylight)
		surface.set_shader_parameter("sun_direction", direction)
