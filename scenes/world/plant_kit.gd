extends RefCounted

# Sourced plants, each as one mesh one metre tall with its foot at the origin.
const FOLDER := "res://assets/environment/plants/"
const SHADER := preload("res://scenes/world/foliage.gdshader")
# File, real height range in metres, near range, trunk radius, whether its picture is shown
# across the whole map, shader settings. triangles: simplified to about this many.
const KINDS := {
	"shade": {"file": "anime_tree_2", "height": Vector2(7.0, 11.0), "near": 54.0, "trunk": 0.34, "far": true, "painted": true, "low": Color("2b4a1c"), "high": Color("8aa83c"), "cutoff": 0.5, "sway": 0.012},
	"tall": {"file": "anime_tree_1", "height": Vector2(9.0, 14.0), "near": 54.0, "trunk": 0.3, "far": true, "painted": true, "low": Color("22431f"), "high": Color("6d9a3a"), "cutoff": 0.5, "sway": 0.014},
	"palm": {"file": "coconut_low", "triangles": 800, "height": Vector2(9.0, 14.0), "near": 54.0, "trunk": 0.2, "far": true, "cutoff": 0.42, "sway": 0.03, "tint": Color(0.62, 0.82, 0.55)},
	"bush": {"file": "stylized_bush", "triangles": 520, "height": Vector2(0.9, 2.0), "near": 26.0, "cutoff": 0.4, "sway": 0.02},
	"shrub": {"file": "shrub_lemedesign", "height": Vector2(1.2, 2.6), "near": 34.0, "cutoff": 0.3, "sway": 0.03, "tint": Color(0.62, 0.78, 0.7)},
	"broadleaf": {"file": "broadleaf_plant", "triangles": 600, "height": Vector2(0.8, 1.5), "near": 18.0, "cutoff": 0.4, "sway": 0.03, "tint": Color(0.55, 0.78, 0.6)},
	"fern": {"file": "fern_grass", "triangles": 1000, "height": Vector2(0.5, 1.0), "near": 20.0, "cutoff": 0.5, "sway": 0.03},
	"flowers": {"file": "flower_bushes", "triangles": 700, "height": Vector2(1.1, 1.9), "near": 24.0, "cutoff": 0.4, "sway": 0.02},
}
const FAR_RANGE := 420.0
const LOW_RANGE := 80.0

static var meshes := {}


static func mesh(kind: String) -> ArrayMesh:
	if not meshes.has(kind):
		meshes[kind] = flatten(KINDS[kind])
	return meshes[kind]


static func flatten(info: Dictionary) -> ArrayMesh:
	var scene := (load(FOLDER + info.file + ".glb") as PackedScene).instantiate() as Node3D
	var parts: Array = []
	var bounds := AABB()
	for part: MeshInstance3D in scene.find_children("*", "MeshInstance3D", true, false):
		var pose := part.transform
		var node := part.get_parent()
		while node is Node3D:
			pose = node.transform * pose
			node = node.get_parent()
		var box := pose * part.get_aabb()
		bounds = box if parts.is_empty() else bounds.merge(box)
		parts.append([part.mesh, pose])
	var middle := bounds.get_center()
	var fit := Transform3D(Basis.from_scale(Vector3.ONE / bounds.size.y), -Vector3(middle.x, bounds.position.y, middle.z) / bounds.size.y)
	var by_material := {}
	for entry: Array in parts:
		for surface in entry[0].get_surface_count():
			var source: Material = entry[0].surface_get_material(surface)
			if not by_material.has(source):
				by_material[source] = SurfaceTool.new()
				by_material[source].begin(Mesh.PRIMITIVE_TRIANGLES)
			by_material[source].append_from(entry[0], surface, fit * entry[1])
	var result := ArrayMesh.new()
	for source: BaseMaterial3D in by_material:
		if info.has("triangles"):
			simplify(by_material[source], int(info.triangles) / by_material.size(), result)
		else:
			by_material[source].commit(result)
		result.surface_set_material(result.get_surface_count() - 1, material(info, source.albedo_texture))
	scene.free()
	return result


# Thousands of these stand near the road, and every triangle is worked on even
# when it covers less than a pixel.
static func simplify(source: SurfaceTool, most: int, result: ArrayMesh) -> void:
	source.index()
	var arrays := source.commit_to_arrays()
	# Some models carry extra data the plants don't use, in a form a new mesh can't
	# take. Leaving it in loses the whole plant.
	for spare in range(Mesh.ARRAY_CUSTOM0, Mesh.ARRAY_CUSTOM3 + 1):
		arrays[spare] = null
	var maker := ImporterMesh.new()
	maker.add_surface(Mesh.PRIMITIVE_TRIANGLES, arrays)
	maker.generate_lods(60.0, 60.0, [])
	for i in maker.get_surface_lod_count(0):
		if (arrays[Mesh.ARRAY_INDEX] as PackedInt32Array).size() <= most * 3:
			break
		arrays[Mesh.ARRAY_INDEX] = maker.get_surface_lod_indices(0, i)
	result.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)


static func material(info: Dictionary, picture: Texture2D, mode := 1) -> ShaderMaterial:
	var leaves := ShaderMaterial.new()
	leaves.shader = SHADER
	leaves.set_shader_parameter("picture", picture)
	leaves.set_shader_parameter("reach_mode", mode)
	leaves.set_shader_parameter("reach", info.near)
	leaves.set_shader_parameter("cutoff", info.get("cutoff", 0.45))
	leaves.set_shader_parameter("sway", info.get("sway", 0.02))
	var tint: Color = info.get("tint", Color.WHITE)
	leaves.set_shader_parameter("tint", Vector3(tint.r, tint.g, tint.b))
	if info.get("painted", false):
		leaves.set_shader_parameter("painted", true)
		leaves.set_shader_parameter("low_color", info.low)
		leaves.set_shader_parameter("high_color", info.high)
	return leaves


# Pictures are square. Low plants are wider than they are tall.
static func picture_span(kind: String) -> float:
	var size := mesh(kind).get_aabb().size
	return maxf(1.0, maxf(size.x, size.z))


# Two crossed pictures of the same plant.
static func far_mesh(kind: String, shadow := false) -> ArrayMesh:
	var key := kind + ("_shadow" if shadow else "_far")
	if meshes.has(key):
		return meshes[key]
	var span := picture_span(kind)
	var shape := SurfaceTool.new()
	shape.begin(Mesh.PRIMITIVE_TRIANGLES)
	for turn in 2:
		var side := Vector3(0.5 * span, 0, 0).rotated(Vector3.UP, turn * PI * 0.5 + 0.3)
		var corners: Array[Vector3] = [-side, -side + Vector3.UP * span, side + Vector3.UP * span, side]
		var uvs: Array[Vector2] = [Vector2(0, 1), Vector2(0, 0), Vector2(1, 0), Vector2(1, 1)]
		for corner: int in [0, 1, 2, 0, 2, 3]:
			shape.set_uv(uvs[corner])
			shape.set_normal(Vector3.UP)
			shape.add_vertex(corners[corner])
	var result := shape.commit()
	var info: Dictionary = KINDS[kind].duplicate()
	info.painted = false
	info.erase("tint")
	info.cutoff = 0.4
	result.surface_set_material(0, material(info, load(FOLDER + kind + "_far.png"), 0 if shadow else 2))
	result.surface_get_material(0).set_shader_parameter("vanish", FAR_RANGE if info.get("far", false) else LOW_RANGE)
	if shadow:
		# A swaying shadow moves by less than one of its own dots each frame, which
		# makes every edge flicker. The leaves above move; the shadow rests.
		result.surface_get_material(0).set_shader_parameter("sway", 0.0)
	meshes[key] = result
	return result


# The crossed pictures every distant plant shares; its own size and picture come
# with each instance.
static func crowd_mesh(shadow := false) -> ArrayMesh:
	var key := "crowd_shadow" if shadow else "crowd"
	if meshes.has(key):
		return meshes[key]
	var shape := SurfaceTool.new()
	shape.begin(Mesh.PRIMITIVE_TRIANGLES)
	for turn in 2:
		var side := Vector3(0.5, 0, 0).rotated(Vector3.UP, turn * PI * 0.5 + 0.3)
		var corners: Array[Vector3] = [-side, -side + Vector3.UP, side + Vector3.UP, side]
		var uvs: Array[Vector2] = [Vector2(0, 1), Vector2(0, 0), Vector2(1, 0), Vector2(1, 1)]
		for corner: int in [0, 1, 2, 0, 2, 3]:
			shape.set_uv(uvs[corner])
			shape.set_normal(Vector3.UP)
			shape.add_vertex(corners[corner])
	var look := ShaderMaterial.new()
	look.shader = preload("res://scenes/world/crowd.gdshader")
	look.set_shader_parameter("sheet", load(FOLDER + "sheet_far.png"))
	look.set_shader_parameter("shadow_only", shadow)
	var result := shape.commit()
	result.surface_set_material(0, look)
	meshes[key] = result
	return result


# What a plant's picture needs: its place on the sheet, where the real plant takes
# over, and where the picture ends.
static func crowd_facts(kind: String) -> Color:
	var info: Dictionary = KINDS[kind]
	return Color(KINDS.keys().find(kind), info.near, FAR_RANGE if info.get("far", false) else LOW_RANGE, 1.0)
