extends Node3D

# One real hill road near Vagamon at real size: the test piece for a second map.
# The home map assumes flat ground, so hills have their own builder.
const DATA := "res://assets/maps/hills/climb.json"
const Kit := preload("res://scenes/world/plant_kit.gd")
const Layout := preload("res://scenes/world/north_layout.gd")
const HALF_ROAD := 2.9
const TIGHTEST := 9.0
const STEP := 4.0 # Metres between road samples.
const STEEPEST := 0.1
const CHUNK := 60.0
const FINE := 2.5
const COARSE := 10.0
const TEA_REACH := 46.0
const TEA_ROW := 1.9
const TEA_NEAR := 13.0

var car_choice := {"id": "eugene", "registered": true}
var road := PackedVector3Array()
var near := {}
var far := {}
var road_cells := {}
var shapes := Layout.new() # Only for its path helpers.
var clearings := FastNoiseLite.new()


func _enter_tree() -> void:
	preload("res://scenes/vehicle/quickstep_drive.gd").potholes = {}
	var car := preload("res://scenes/vehicle/car_builder.gd").build(car_choice)
	car.name = "Car"
	add_child(car)


func _ready() -> void:
	clearings.seed = 12
	clearings.frequency = 0.006
	var map: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(DATA))
	near = read_grid(map.near)
	far = read_grid(map.far)
	lay_road(map.road)
	build_ground()
	build_road()
	plant()
	build_light()
	place_car(6)


func read_grid(source: Dictionary) -> Dictionary:
	var count := int(source.count)
	var heights := PackedFloat32Array()
	for value: float in source.decimetres:
		heights.append(value * 0.1)
	# The survey is in coarse steps, so soften it.
	for turn in 2:
		var before := heights.duplicate()
		for j in range(1, count - 1):
			for i in range(1, count - 1):
				var k := j * count + i
				heights[k] = before[k] * 0.4 + (before[k - 1] + before[k + 1] + before[k - count] + before[k + count]) * 0.15
	return {"step": float(source.step), "half": float(source.half), "count": count, "heights": heights}


func natural(grid: Dictionary, x: float, z: float) -> float:
	var count: int = grid.count
	var u := clampf((x + grid.half) / grid.step, 0.0, count - 1.001)
	var v := clampf((z + grid.half) / grid.step, 0.0, count - 1.001)
	var i := int(u)
	var j := int(v)
	var h: PackedFloat32Array = grid.heights
	var k := j * count + i
	return lerpf(lerpf(h[k], h[k + 1], u - i), lerpf(h[k + count], h[k + count + 1], u - i), v - j)


func lay_road(line: Array) -> void:
	for point: Array in line:
		road.append(Vector3(point[0], 0, point[1]))
	road = open_bends(shapes.smooth_path(spaced(road), false))
	for i in road.size():
		road[i].y = natural(near, road[i].x, road[i].z)
	for turn in 30:
		for i in range(1, road.size() - 1):
			road[i].y = road[i].y * 0.4 + (road[i - 1].y + road[i + 1].y) * 0.3
	for i in range(1, road.size()):
		road[i].y = clampf(road[i].y, road[i - 1].y - STEEPEST * STEP, road[i - 1].y + STEEPEST * STEP)
	for i in road.size():
		var cell := Vector2i(floori(road[i].x / 20.0), floori(road[i].z / 20.0))
		road_cells.get_or_add(cell, PackedInt32Array())
		road_cells[cell].append(i)


# The map draws hairpins with a few points, sharper than they are. Ease them.
func open_bends(line: PackedVector3Array) -> PackedVector3Array:
	for turn in 400:
		var tight := PackedByteArray()
		tight.resize(line.size())
		var any := false
		for i in range(2, line.size() - 2):
			if radius(line, i) < TIGHTEST:
				any = true
				for k in range(maxi(1, i - 4), mini(line.size() - 1, i + 5)):
					tight[k] = 1
		if not any:
			break
		var before := line.duplicate()
		for i in range(1, line.size() - 1):
			if tight[i] == 1:
				line[i] = before[i] * 0.6 + (before[i - 1] + before[i + 1]) * 0.2
		if turn % 10 == 9:
			line = spaced(line)
	return spaced(line)


func radius(line: PackedVector3Array, i: int) -> float:
	var a := Vector2(line[i - 2].x, line[i - 2].z)
	var b := Vector2(line[i].x, line[i].z)
	var c := Vector2(line[i + 2].x, line[i + 2].z)
	return a.distance_to(b) * b.distance_to(c) * a.distance_to(c) / maxf(2.0 * absf((b - a).cross(c - a)), 0.001)


# Hairpins are wider than the rest of the road.
func half_width(i: int) -> float:
	return HALF_ROAD + 1.1 * (1.0 - smoothstep(10.0, 26.0, radius(road, clampi(i, 2, road.size() - 3))))


func spaced(points: PackedVector3Array) -> PackedVector3Array:
	var result := PackedVector3Array([points[0]])
	var need := STEP
	for i in range(1, points.size()):
		var span := points[i - 1].distance_to(points[i])
		var at := need
		while at <= span:
			result.append(points[i - 1].lerp(points[i], at / span))
			at += STEP
		need = at - span
	return result


# Closest point of the road as height, distance and sample, or INF beyond 60 m.
func beside_road(x: float, z: float) -> Vector3:
	var cell := Vector2i(floori(x / 20.0), floori(z / 20.0))
	var here := Vector2(x, z)
	var best := Vector3(0, INF, -1)
	for cx in range(-3, 4):
		for cz in range(-3, 4):
			for i: int in road_cells.get(cell + Vector2i(cx, cz), PackedInt32Array()):
				var gap := here.distance_to(Vector2(road[i].x, road[i].z))
				if gap < best.y:
					best = Vector3(road[i].y, gap, i)
	if best.z < 0.0:
		return best
	# Refine between samples.
	for other: int in [int(best.z) - 1, int(best.z) + 1]:
		if other < 0 or other >= road.size():
			continue
		var a := road[int(best.z)]
		var b := road[other]
		var flat := Vector2(b.x - a.x, b.z - a.z)
		var share := clampf((here - Vector2(a.x, a.z)).dot(flat) / flat.length_squared(), 0.0, 1.0)
		var gap := here.distance_to(Vector2(a.x, a.z) + flat * share)
		if gap < best.y:
			best = Vector3(lerpf(a.y, b.y, share), gap, best.z)
	return best


# The hillside, levelled under the road and cut or filled beside it.
func height(x: float, z: float) -> float:
	var wild := natural(near, x, z)
	var beside := beside_road(x, z)
	if beside.y > 24.0:
		return wild
	var level := beside.x - 0.12
	var reach := HALF_ROAD + 2.4
	if beside.y < reach:
		return level
	# Cuts and banks rise or fall about three metres for every two across.
	var slope := (beside.y - reach) * 1.4
	return clampf(wild, level - slope, level + slope)


func build_ground() -> void:
	var paint := ShaderMaterial.new()
	paint.shader = preload("res://scenes/hills/ground.gdshader")
	paint.set_shader_parameter("grass", preload("res://assets/environment/thottappally/Grass110.jpg"))
	paint.set_shader_parameter("earth", preload("res://assets/environment/first_pickup/gravel_road_diff_1k.jpg"))
	var half: float = near.half
	var cells := int(half * 2.0 / CHUNK)
	for cx in cells:
		for cz in cells:
			var corner := Vector2(-half + cx * CHUNK, -half + cz * CHUNK)
			var middle := corner + Vector2.ONE * CHUNK * 0.5
			var close := beside_road(middle.x, middle.y).y < CHUNK * 0.95
			add_tile(corner, CHUNK, FINE if close else COARSE, height, paint, close)
	var backdrop := paint.duplicate() as ShaderMaterial
	backdrop.set_shader_parameter("distant", true)
	var size := 3600.0
	for x in range(-2, 3):
		for z in range(-2, 3):
			var corner := Vector2(x - 0.5, z - 0.5) * size
			add_tile(corner, size, far.step, func(px: float, pz: float) -> float:
				var inside := maxf(absf(px), absf(pz)) < half - 130.0
				return natural(far, px, pz) - (160.0 if inside else 6.0), backdrop, false)


func add_tile(corner: Vector2, size: float, step: float, shape: Callable, paint: Material, solid: bool) -> void:
	var count := roundi(size / step)
	var row := count + 3
	var vertices := PackedVector3Array()
	var normals := PackedVector3Array()
	var colors := PackedColorArray()
	var indices := PackedInt32Array()
	# One extra ring gives normals at the edge, then drops down to hide seams.
	var heights := PackedFloat32Array()
	for j in row:
		for i in row:
			heights.append(shape.call(corner.x + (i - 1) * step, corner.y + (j - 1) * step))
	for j in row:
		for i in row:
			var edge := i == 0 or j == 0 or i == row - 1 or j == row - 1
			var ci := clampi(i, 1, row - 2)
			var cj := clampi(j, 1, row - 2)
			var k := cj * row + ci
			vertices.append(Vector3(corner.x + (ci - 1) * step, heights[k] - (step * 0.8 if edge else 0.0), corner.y + (cj - 1) * step))
			normals.append(Vector3(heights[k - 1] - heights[k + 1], 2.0 * step, heights[k - row] - heights[k + row]).normalized())
			var bare := beside_road(vertices[-1].x, vertices[-1].z).y if solid else INF
			colors.append(Color(1.0 - smoothstep(HALF_ROAD + 0.4, HALF_ROAD + 1.8, bare), 0, 0))
	for j in row - 1:
		for i in row - 1:
			var k := j * row + i
			indices.append_array([k, k + 1, k + row, k + 1, k + row + 1, k + row])
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = vertices
	arrays[Mesh.ARRAY_NORMAL] = normals
	arrays[Mesh.ARRAY_COLOR] = colors
	arrays[Mesh.ARRAY_INDEX] = indices
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	var tile := MeshInstance3D.new()
	tile.mesh = mesh
	tile.material_override = paint
	tile.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON if solid else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(tile)
	if solid:
		tile.set_meta(&"grip", 0.56)
		tile.create_trimesh_collision()


func build_road() -> void:
	var asphalt := SurfaceTool.new()
	asphalt.begin(Mesh.PRIMITIVE_TRIANGLES)
	var paint := StandardMaterial3D.new()
	paint.albedo_texture = preload("res://assets/environment/first_pickup/asphalt_02_diff_1k.jpg")
	paint.albedo_color = Color("9a9a98")
	paint.uv1_triplanar = true
	paint.uv1_world_triplanar = true
	paint.uv1_scale = Vector3.ONE / 3.0
	paint.roughness = 0.95
	paint.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
	asphalt.set_material(paint)
	var lines := SurfaceTool.new()
	lines.begin(Mesh.PRIMITIVE_TRIANGLES)
	var white := StandardMaterial3D.new()
	white.albedo_color = Color("e4dfd0")
	white.cull_mode = BaseMaterial3D.CULL_DISABLED
	lines.set_material(white)
	var stones: Array[Transform3D] = []
	for i in road.size() - 1:
		var a: Vector3 = shapes.lateral(road, i, false)
		var b: Vector3 = shapes.lateral(road, i + 1, false)
		var wide := half_width(i)
		var next := half_width(i + 1)
		quad(asphalt, road[i] - a * wide, road[i] + a * wide, road[i + 1] + b * next, road[i + 1] - b * next)
		for side: float in [-1.0, 1.0]:
			var rise := Vector3.UP * 0.015
			var p := road[i] + a * side * (wide - 0.25) + rise
			var q := road[i + 1] + b * side * (next - 0.25) + rise
			quad(lines, p - a * 0.06, p + a * 0.06, q + b * 0.06, q - b * 0.06)
			# Guard stones stand where the ground drops away.
			var edge := road[i] + a * side * (wide + 0.75)
			var beyond := road[i] + a * side * (HALF_ROAD + 7.0)
			if height(beyond.x, beyond.z) < road[i].y - 2.0:
				stones.append(Transform3D(Basis(a, Vector3.UP, a.cross(Vector3.UP)).scaled_local(Vector3(0.28, 0.8, 0.45)), edge + Vector3.UP * 0.3))
	var part := finish(asphalt, "HillRoad")
	part.set_meta(&"grip", 1.0)
	part.create_trimesh_collision()
	finish(lines, "HillLines")
	var stone := StandardMaterial3D.new()
	stone.albedo_color = Color("ddd8c8")
	var crowd := crowd_of(BoxMesh.new(), stones)
	crowd.material_override = stone
	var body := StaticBody3D.new()
	for pose in stones:
		var shape := BoxShape3D.new()
		shape.size = Vector3(0.3, 1.4, 0.5)
		var owner := body.create_shape_owner(self)
		body.shape_owner_add_shape(owner, shape)
		body.shape_owner_set_transform(owner, pose.orthonormalized())
	add_child(body)


# Corners in the same order as the home map's roads.
func quad(mesh: SurfaceTool, a: Vector3, b: Vector3, c: Vector3, d: Vector3) -> void:
	for p in [a, b, c, a, c, d]:
		mesh.add_vertex(p)


func finish(mesh: SurfaceTool, label: String) -> MeshInstance3D:
	mesh.generate_normals()
	var part := MeshInstance3D.new()
	part.name = label
	part.mesh = mesh.commit()
	part.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(part)
	return part


func crowd_of(mesh: Mesh, poses: Array[Transform3D]) -> MultiMeshInstance3D:
	var crowd := MultiMesh.new()
	crowd.transform_format = MultiMesh.TRANSFORM_3D
	crowd.mesh = mesh
	crowd.instance_count = poses.size()
	for i in poses.size():
		crowd.set_instance_transform(i, poses[i])
	var group := MultiMeshInstance3D.new()
	group.multimesh = crowd
	add_child(group)
	return group


# Tea in rows that follow the road round the hill, shade trees among it, and
# forest on the wild slopes.
func plant() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 41
	var tea := {}
	var trees := {}
	for i in road.size() - 1:
		var across: Vector3 = shapes.lateral(road, i, false)
		for k in 3:
			var along := road[i].lerp(road[i + 1], k / 3.0)
			var garden := clearings.get_noise_2d(along.x, along.z) > -0.12
			for side: float in [-1.0, 1.0]:
				var out := HALF_ROAD + 4.2
				while garden and out < TEA_REACH:
					var spot := along + across * side * out
					if absf(beside_road(spot.x, spot.z).y - out) < 0.45:
						file(tea, spot, rng, Vector3(1.35, rng.randf_range(0.72, 0.85), 1.35))
					out += TEA_ROW
	var half: float = near.half - 60.0
	var x := -half
	while x < half:
		var z := -half
		while z < half:
			var spot := Vector3(x + rng.randf_range(-3, 3), 0, z + rng.randf_range(-3, 3))
			var gap := beside_road(spot.x, spot.z).y
			var garden := clearings.get_noise_2d(spot.x, spot.z) > -0.12 and gap < TEA_REACH + 8.0
			if gap > HALF_ROAD + 3.0 and rng.randf() < (0.1 if garden else 0.72):
				var tall := rng.randf_range(8.0, 15.0)
				var kind := "tall" if garden or rng.randf() < 0.45 else "shade"
				file(trees.get_or_add(kind, {}), spot, rng, Vector3(tall * 0.9, tall, tall * 0.9))
			z += 8.5
		x += 8.5
	var info: Dictionary = Kit.KINDS.bush.duplicate()
	info.near = TEA_NEAR
	info.tint = Color(0.72, 0.9, 0.55)
	var close: Mesh = Kit.flatten(info)
	var flat: Mesh = Kit.far_mesh("bush").duplicate()
	var picture: ShaderMaterial = flat.surface_get_material(0).duplicate()
	picture.set_shader_parameter("reach", TEA_NEAR)
	picture.set_shader_parameter("vanish", 210.0)
	picture.set_shader_parameter("tint", Vector3(0.72, 0.9, 0.55))
	flat.surface_set_material(0, picture)
	for cell: Vector2i in tea:
		show_from(crowd_of(close, tea[cell]), TEA_NEAR + 32.0)
		show_from(crowd_of(flat, tea[cell]), 240.0)
	for kind: String in trees:
		for cell: Vector2i in trees[kind]:
			show_from(crowd_of(Kit.mesh(kind), trees[kind][cell]), 90.0)
			show_from(crowd_of(Kit.far_mesh(kind), trees[kind][cell]), 0.0)


func show_from(group: MultiMeshInstance3D, reach: float) -> void:
	group.visibility_range_end = reach
	group.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF


func file(store: Dictionary, spot: Vector3, rng: RandomNumberGenerator, size: Vector3) -> void:
	spot.y = height(spot.x, spot.z) - 0.08
	var poses: Array = store.get_or_add(Vector2i(floori(spot.x / 45.0), floori(spot.z / 45.0)), [] as Array[Transform3D])
	poses.append(Transform3D(Basis(Vector3.UP, rng.randf_range(0, TAU)).scaled_local(size), spot))


func build_light() -> void:
	var sun := DirectionalLight3D.new()
	sun.name = "Sun"
	sun.rotation_degrees = Vector3(-38, -60, 0)
	sun.light_color = Color("ffe2b8")
	sun.light_energy = 1.4
	sun.shadow_enabled = true
	sun.directional_shadow_max_distance = 80.0
	sun.directional_shadow_mode = DirectionalLight3D.SHADOW_PARALLEL_2_SPLITS
	add_child(sun)
	var air := Environment.new()
	air.background_mode = Environment.BG_SKY
	air.sky = Sky.new()
	var sky := ShaderMaterial.new()
	sky.shader = preload("res://scenes/world/career_sky.gdshader")
	for value: Array in [["daylight", 1.0], ["overcast", 0.25], ["horizon", Color("cfe0e6")], ["zenith", Color("4a83bd")], ["sun_direction", sun.basis.z]]:
		sky.set_shader_parameter(value[0], value[1])
	air.sky.sky_material = sky
	air.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	air.ambient_light_color = Color("a9c6ee")
	air.ambient_light_energy = 0.55
	air.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	air.tonemap_white = 1.6
	air.adjustment_enabled = true
	air.adjustment_saturation = 1.12
	# Hill haze: each ridge is paler than the one before it.
	air.fog_enabled = true
	air.fog_light_color = Color("bcd3dd")
	air.fog_density = 0.00042
	air.fog_sky_affect = 0.1
	var holder := WorldEnvironment.new()
	holder.environment = air
	add_child(holder)


func place_car(sample: int) -> void:
	var ahead := (road[sample + 1] - road[sample]).normalized()
	var pose := Transform3D(Basis(Vector3.UP, atan2(ahead.x, ahead.z)), road[sample] + shapes.lateral(road, sample, false) * 1.3 + Vector3.UP * 0.25)
	$Car.transform = pose
	$Car.spawn = pose
	$Car.reset_physics_interpolation()
