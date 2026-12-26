extends SubViewportContainer

# A quiet stretch of palm-lined road in evening light, behind the menus. It is a
# small scene of its own, so it is ready before the world has loaded.
const Kit := preload("res://scenes/world/plant_kit.gd")
const SUN := Vector3(0.86, 0.34, 0.40)

var stage := SubViewport.new()
var table := Node3D.new() # Cars stand here.
var camera := Camera3D.new()


func _ready() -> void:
	name = "RoadStage"
	stretch = true
	set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	mouse_filter = MOUSE_FILTER_IGNORE
	stage.own_world_3d = true
	stage.msaa_3d = Viewport.MSAA_4X if not OS.has_feature("android") else Viewport.MSAA_2X
	add_child(stage)
	light()
	ground()
	plants()
	stage.add_child(table)
	table.position = Vector3(1.75, 0, 0)
	table.rotation.y = 0.5
	camera.fov = 40.0
	camera.near = 0.1
	camera.keep_aspect = Camera3D.KEEP_HEIGHT
	stage.add_child(camera)
	camera.look_at_from_position(Vector3(0.3, 1.0, 7.4), Vector3(0.35, 1.15, 0))


# Drawing two worlds at once only heats the phone, so the big one rests while
# this one covers it.
func _notification(what: int) -> void:
	if what == NOTIFICATION_VISIBILITY_CHANGED and is_inside_tree():
		get_viewport().disable_3d = is_visible_in_tree()
		stage.render_target_update_mode = SubViewport.UPDATE_ALWAYS if is_visible_in_tree() else SubViewport.UPDATE_DISABLED
	elif what == NOTIFICATION_EXIT_TREE:
		get_viewport().disable_3d = false


func light() -> void:
	var world := WorldEnvironment.new()
	var air := Environment.new()
	air.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	air.background_mode = Environment.BG_SKY
	air.sky = Sky.new()
	var sky := ShaderMaterial.new()
	sky.shader = preload("res://scenes/world/career_sky.gdshader")
	for pair: Array in [["horizon", Color("f2a878")], ["zenith", Color("41618f")], ["sun_direction", SUN.normalized()], ["overcast", 0.18], ["drift", 1.3], ["daylight", 0.85], ["flash", 0.0]]:
		sky.set_shader_parameter(pair[0], pair[1])
	air.sky.sky_material = sky
	air.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	air.ambient_light_color = Color("a8b4d6")
	air.ambient_light_energy = 0.5
	air.fog_enabled = true
	air.fog_light_color = Color("f3b98a")
	air.fog_density = 0.0045
	air.fog_sun_scatter = 0.05
	world.environment = air
	stage.add_child(world)
	var sun := DirectionalLight3D.new()
	sun.light_color = Color("ffbd7a")
	sun.light_energy = 1.05
	sun.shadow_enabled = true
	sun.directional_shadow_max_distance = 45.0
	stage.add_child(sun)
	sun.look_at_from_position(SUN, Vector3.ZERO)
	# The side towards the player gets a little light back from the road.
	var fill := DirectionalLight3D.new()
	fill.light_color = Color("cfd8f2")
	fill.light_energy = 0.22
	stage.add_child(fill)
	fill.look_at_from_position(Vector3(-0.5, 0.5, 1.0), Vector3.ZERO)


func ground() -> void:
	slab(Vector3(160, 0.1, 160), -0.12, Color("b9c27a"), preload("res://assets/environment/thottappally/Grass110.jpg"), 4.5)
	slab(Vector3(9.4, 0.1, 160), -0.09, Color("c98f63"), preload("res://assets/environment/first_pickup/gravel_road_diff_1k.jpg"), 2.4)
	slab(Vector3(7.0, 0.1, 160), -0.05, Color("b9b6b0"), preload("res://assets/environment/first_pickup/clean_asphalt_diff_1k.jpg"), 3.0)
	for k in 12:
		slab(Vector3(0.13, 0.01, 2.2), 0.005, Color("e8dcbf"), null, 1.0, 6.0 - k * 6.0)


func slab(size: Vector3, y: float, color: Color, picture: Texture2D, tile: float, z := -30.0) -> void:
	var part := MeshInstance3D.new()
	var shape := BoxMesh.new()
	shape.size = size
	part.mesh = shape
	part.position = Vector3(0, y, z)
	var paint := StandardMaterial3D.new()
	paint.albedo_color = color
	paint.roughness = 0.95
	if picture != null:
		paint.albedo_texture = picture
		paint.uv1_triplanar = true
		paint.uv1_world_triplanar = true
		paint.uv1_scale = Vector3.ONE / tile
	part.material_override = paint
	stage.add_child(part)


func plants() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 12
	var meshes := {}
	for k in 34:
		var side := -1.0 if k % 2 == 0 else 1.0
		var far := 3.0 - k * 2.1
		var tree: String = ["palm", "shade", "tall", "palm"][k % 4]
		plant(meshes, tree, Vector3(side * rng.randf_range(8.0, 15.0), -0.1, far), rng.randf_range(8.0, 12.0), rng.randf() * TAU)
		var low: String = ["shrub", "bush", "flowers", "broadleaf"][rng.randi() % 4]
		plant(meshes, low, Vector3(side * rng.randf_range(5.6, 7.4), -0.1, far + rng.randf()), rng.randf_range(1.0, 1.7), rng.randf() * TAU)


func plant(meshes: Dictionary, kind: String, at: Vector3, tall: float, turn: float) -> void:
	if not meshes.has(kind):
		# The world swaps far plants for pictures; here they stay whole.
		var whole: ArrayMesh = Kit.mesh(kind).duplicate()
		for i in whole.get_surface_count():
			var paint: ShaderMaterial = whole.surface_get_material(i).duplicate()
			paint.set_shader_parameter("reach_mode", 0)
			whole.surface_set_material(i, paint)
		meshes[kind] = whole
	var part := MeshInstance3D.new()
	part.mesh = meshes[kind]
	part.transform = Transform3D(Basis(Vector3.UP, turn).scaled(Vector3.ONE * tall), at)
	stage.add_child(part)
