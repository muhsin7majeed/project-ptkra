extends MultiMeshInstance3D

# Porch lamps on homes, lights at shops and pumps and halos on the streetlights.
# One draw for the whole map; only the pumps add a real light.
const Shops := preload("res://scenes/world/shop_row.gd")
const PORCH := Color("ffb05a")
const SHOP := Color("ffc06a")
const STREET := Color("ffb866")

var look := ShaderMaterial.new()
var spots: Array[Array] = [] # Transform, colour, data.
var pump_lights: Array[SpotLight3D] = []


func setup(world: Node3D) -> void:
	name = "EveningGlow"
	var rng := RandomNumberGenerator.new()
	rng.seed = 90
	var grove: Node3D = world.get_node("Grove")
	var porches: Array[Vector3] = []
	for home: Array in grove.HOMES:
		porches.append(porch_of(home))
	for i in grove.data.homes.size():
		if rng.randf() < 0.22:
			continue # Early to bed.
		var porch := porches[grove.data.home_kinds[i]]
		var pose: Transform3D = grove.data.homes[i]
		lamp(pose * porch, pose.origin.y + 0.07, PORCH.lerp(Color("ff9440"), rng.randf() * 0.6), rng.randf_range(0.8, 1.15), 3.4)
	for row: Node3D in world.get_node("Roadside").find_children("*", "Node3D", true, false):
		if row.get_script() == Shops:
			for pose: Transform3D in row.lots:
				var front: Transform3D = row.global_transform * pose
				lamp(front * Vector3(rng.randf_range(-1.2, 1.2), 2.7, 0.7), front.origin.y + 0.07, SHOP, 1.0, 4.4)
	for pole: Node3D in world.get_node("Streetlights").get_children():
		var bulb: Vector3 = pole.get_node("Lens").global_position
		lamp(bulb + Vector3.DOWN * 0.1, pole.global_position.y + 0.09, STREET, 1.5, 6.0, 0.45)
	for bay: Transform3D in world.get_node("Places").pumps:
		var light := SpotLight3D.new()
		light.light_color = Color("ffd090")
		light.light_energy = 6.0
		light.spot_range = 16.0
		light.spot_angle = 74.0
		light.spot_attenuation = 0.5
		light.light_specular = 0.3
		add_child(light)
		light.global_transform = Transform3D(Basis.looking_at(Vector3.DOWN, Vector3.FORWARD), bay.origin + Vector3.UP * 4.6)
		pump_lights.append(light)
	var quad := QuadMesh.new()
	quad.size = Vector2.ONE * 2.0
	multimesh = MultiMesh.new()
	multimesh.transform_format = MultiMesh.TRANSFORM_3D
	multimesh.use_colors = true
	multimesh.use_custom_data = true
	multimesh.mesh = quad
	multimesh.instance_count = spots.size()
	for i in spots.size():
		multimesh.set_instance_transform(i, spots[i][0])
		multimesh.set_instance_color(i, spots[i][1])
		multimesh.set_instance_custom_data(i, spots[i][2])
	look.shader = preload("res://scenes/world/evening_glow.gdshader")
	material_override = look
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	# The shader moves every quad, so the engine can't tell where they are.
	custom_aabb = AABB(Vector3.ONE * -9000.0, Vector3.ONE * 18000.0)
	shine(0.0)


func lamp(at: Vector3, floor_height: float, tint: Color, strength: float, reach: float, ground := 0.8) -> void:
	spots.append([Transform3D(Basis.IDENTITY, at), tint, Color(0.0, 0.85, strength, 0.0)])
	spots.append([Transform3D(Basis.IDENTITY, Vector3(at.x, floor_height, at.z)), tint, Color(1.0, reach, strength * ground, 0.0)])


# Just before the front wall, at door height.
func porch_of(home: Array) -> Vector3:
	var model := (home[0] as PackedScene).instantiate() as Node3D
	model.rotate_y(home[2])
	model.scale = Vector3.ONE * float(home[1])
	var bounds := AABB()
	var first := true
	for part: MeshInstance3D in model.find_children("*", "MeshInstance3D", true, false):
		var chain := part.transform
		var node := part.get_parent()
		while node != null and node is Node3D:
			chain = (node as Node3D).transform * chain
			node = node.get_parent()
		var box := chain * part.get_aabb()
		bounds = box if first else bounds.merge(box)
		first = false
	model.free()
	return Vector3(bounds.size.x * 0.12, 2.15, bounds.size.z * 0.5 + 0.25)


func shine(level: float) -> void:
	visible = level > 0.0
	look.set_shader_parameter("lit", level)
