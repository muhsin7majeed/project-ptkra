extends RefCounted

var sun: DirectionalLight3D
var environment: Environment
var sky := ShaderMaterial.new()
var water: Array[ShaderMaterial] = []


func _init(world: Node3D) -> void:
	sun = world.get_node("Sun")
	var background := world.get_node("WorldEnvironment") as WorldEnvironment
	environment = background.environment.duplicate()
	background.environment = environment
	environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	sky.shader = preload("res://scenes/world/career_sky.gdshader")
	environment.sky = Sky.new()
	environment.sky.radiance_size = Sky.RADIANCE_SIZE_32
	environment.sky.sky_material = sky
	for part in ["ArabianSea", "Pallanayaar"]:
		water.append(world.get_node(part).get_active_material(0))
	apply_time(17.0 * 3600.0)


func apply_time(seconds: float) -> void:
	var angle := TAU * (seconds / 86400.0 - 0.5)
	var elevation := 0.94 * cos(angle) + 0.12
	var direction := Vector3(-sin(angle), elevation, 0.34 * cos(angle) + 0.12).normalized()
	var daylight := smoothstep(-0.16, 0.32, elevation)
	var twilight := 1.0 - smoothstep(0.0, 0.4, absf(elevation))
	sun.basis = Basis.looking_at(-direction)
	sun.light_energy = 1.12 * smoothstep(0.0, 0.27, elevation)
	sun.light_color = Color("fff6e5").lerp(Color("ff9b58"), twilight)
	environment.ambient_light_energy = lerpf(0.22, 0.62, daylight)
	environment.ambient_light_color = Color("647dad").lerp(Color("c6dbf4"), daylight)
	var horizon := Color("192844").lerp(Color("d2e5eb"), daylight).lerp(Color("ffa569"), twilight * 0.85)
	environment.fog_light_color = horizon
	sky.set_shader_parameter("horizon", horizon)
	sky.set_shader_parameter("zenith", Color("071128").lerp(Color("427cbc"), daylight))
	sky.set_shader_parameter("sun_direction", direction)
	for surface in water:
		surface.set_shader_parameter("daylight", daylight)
		surface.set_shader_parameter("sun_direction", direction)
