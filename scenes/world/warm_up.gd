extends Node3D

# The Compatibility renderer prepares each model and material the first time it
# is drawn, which froze the game for up to 0.3 s while driving. This draws one of
# everything behind the loading screen, by day and with lamps on.
const COLUMNS := 8
const BATCH := 24
const FAR_AWAY := Vector3(-1500.0, 260.0, 0.0)

var seen := {}
var eye := Camera3D.new()
var lamp := SpotLight3D.new()
var items: Array[GeometryInstance3D] = []


func gather(from: Node) -> void:
	for sign: Label3D in from.find_children("*", "Label3D", true, false):
		if take([sign.font, sign.billboard, sign.outline_size > 0, sign.shaded, sign.double_sided, sign.no_depth_test, sign.fixed_size, sign.alpha_cut]):
			var copy := sign.duplicate(0) as Label3D
			stage(copy, sign, AABB(-Vector3.ONE, Vector3.ONE * 2.0))
	for part: GeometryInstance3D in from.find_children("*", "GeometryInstance3D", true, false):
		if part is MeshInstance3D and part.mesh != null:
			var overrides := []
			for i in part.get_surface_override_material_count():
				overrides.append(part.get_surface_override_material(i))
			if take([look_of(part.mesh, part.material_override, overrides), part.cast_shadow, part.skin != null]):
				var copy := MeshInstance3D.new()
				copy.mesh = part.mesh
				for i in overrides.size():
					copy.set_surface_override_material(i, overrides[i])
				stage(copy, part, part.get_aabb())
		elif part is MultiMeshInstance3D and part.multimesh != null and part.multimesh.mesh != null:
			var source: MultiMesh = part.multimesh
			if take([look_of(source.mesh, part.material_override, []), source.use_colors, source.use_custom_data, part.cast_shadow]):
				stage(one_of(source.mesh, source.use_colors, source.use_custom_data), part, source.mesh.get_aabb())
		elif part is CPUParticles3D and part.mesh != null and take([part.mesh, part.material_override]):
			stage(one_of(part.mesh, true, false), part, part.mesh.get_aabb())


# Shaders depend on materials and on what each vertex holds, not on the shape.
# Hundreds of road sections share a handful of looks.
func look_of(mesh: Mesh, over: Material, overrides: Array) -> Array:
	var look := []
	for i in mesh.get_surface_count():
		var material: Material = over
		if material == null and i < overrides.size():
			material = overrides[i]
		if material == null:
			material = mesh.surface_get_material(i)
		look.append([material, mesh.surface_get_format(i) if mesh is ArrayMesh else 0])
	return look


func gather_mesh(mesh: Mesh) -> void:
	if take([mesh, null, false, false, GeometryInstance3D.SHADOW_CASTING_SETTING_ON]):
		stage(one_of(mesh, false, false), null, mesh.get_aabb())


func take(key: Array) -> bool:
	if seen.has(key):
		return false
	seen[key] = true
	return true


func one_of(mesh: Mesh, colors: bool, custom: bool) -> MultiMeshInstance3D:
	var crowd := MultiMesh.new()
	crowd.transform_format = MultiMesh.TRANSFORM_3D
	crowd.use_colors = colors
	crowd.use_custom_data = custom
	crowd.mesh = mesh
	crowd.instance_count = 1
	crowd.set_instance_transform(0, Transform3D.IDENTITY)
	var copy := MultiMeshInstance3D.new()
	copy.multimesh = crowd
	return copy


func stage(copy: GeometryInstance3D, source: GeometryInstance3D, bounds: AABB) -> void:
	if source != null and not source is Label3D:
		copy.material_override = source.material_override
		copy.cast_shadow = source.cast_shadow
	var slot := items.size() % BATCH
	var size := maxf(bounds.size.length(), 0.01)
	var spot := Vector3((slot % COLUMNS - COLUMNS * 0.5 + 0.5) * 1.5, (slot / COLUMNS - 1) * 1.6, -9.0)
	copy.transform = Transform3D(Basis.from_scale(Vector3.ONE * 1.3 / size), spot - bounds.get_center() * 1.3 / size)
	copy.visible = false
	add_child(copy)
	items.append(copy)


# Faces out to sea, away from the whole map, so only the samples are drawn.
func draw(progress: Callable) -> void:
	position = FAR_AWAY
	rotation.y = PI * 0.5
	eye.fov = 75.0
	eye.far = 30.0
	add_child(eye)
	eye.make_current()
	lamp.spot_range = 30.0
	lamp.spot_angle = 70.0
	lamp.visible = false
	add_child(lamp)
	var rounds := ceili(items.size() / float(BATCH))
	for lit: bool in [false, true]:
		lamp.visible = lit
		for k in rounds:
			for item in items.slice(k * BATCH, (k + 1) * BATCH):
				item.visible = true
			progress.call((k + (rounds if lit else 0)) / float(rounds * 2))
			await get_tree().process_frame
			await get_tree().process_frame
			for item in items.slice(k * BATCH, (k + 1) * BATCH):
				item.visible = false
	eye.clear_current(false)
	queue_free()
