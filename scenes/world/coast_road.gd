extends Node3D

const TaxiStops := preload("res://scenes/world/taxi_stops.gd")
const ROAD_SURFACE := preload("res://scenes/world/coast_grain.gdshader")

const ROUTE: Array[Vector2] = [
	Vector2(0, 0), Vector2(-4, 37), Vector2(-12, 79), Vector2(-5, 126), Vector2(-11, 180), Vector2(4, 240),
	Vector2(62, 278), Vector2(135, 255), Vector2(153, 168), Vector2(146, 68),
	Vector2(102, -20), Vector2(50, -48), Vector2(10, -32),
]
const SCALE := 1.18
const CENTRE_LINE := 0.055
const DRY_SAND := Color("bda477")
const GRASS := Color("697b4d")
const ASPHALT := Color("555957")
const PICKUP_INDEX := 44
const DROPOFF_INDEX := 170
const BAY_OFFSET := 5.6
const SHOULDER_WIDTH := 0.84
const SHOULDER_DROP := 0.13

var road_points := PackedVector3Array()
var distances := PackedFloat32Array()
var lap_length := 0.0
var random := RandomNumberGenerator.new()


func _ready() -> void:
	random.seed = 371
	build_alignment()
	build_land()
	build_road()
	build_pull_offs()
	build_wayside()
	var pickup := bay_transform(PICKUP_INDEX, 1.0)
	var dropoff := bay_transform(DROPOFF_INDEX, -1.0)
	var stops := TaxiStops.new()
	stops.name = "TaxiStops"
	add_child(stops)
	stops.build(pickup, dropoff)
	$TaxiJob.configure(pickup, dropoff)


func _physics_process(_delta: float) -> void:
	var position_on_map: Vector3 = $Car.position
	if position_on_map.y < -1.5 or position_on_map.x < shoreline(position_on_map.z) - 7.0:
		$Car.reset_pending = true


func build_alignment() -> void:
	for i in ROUTE.size():
		var current := ROUTE[i] * SCALE
		var next := ROUTE[(i + 1) % ROUTE.size()] * SCALE
		var previous := ROUTE[posmod(i - 1, ROUTE.size())] * SCALE
		var after := ROUTE[(i + 2) % ROUTE.size()] * SCALE
		var steps := ceili(current.distance_to(next) / 1.3)
		for step in steps:
			var point := current.cubic_interpolate(next, previous, after, float(step) / steps)
			var sample := Vector3(point.x, 0.055, point.y)
			if not road_points.is_empty():
				lap_length += road_points[-1].distance_to(sample)
			distances.append(lap_length)
			sample.y += roughness(lap_length) * (0.011 * sin(lap_length * 2.2) + 0.048 * sin(lap_length * 0.87))
			road_points.append(sample)
	lap_length += road_points[-1].distance_to(road_points[0])


func roughness(distance: float) -> float:
	return smoothstep(605.0, 648.0, distance) * (1.0 - smoothstep(716.0, 749.0, distance))


func half_width(i: int) -> float:
	return 3.1 - 0.55 * roughness(distances[i])


func roadside(i: int) -> Vector3:
	var tangent := road_points[(i + 1) % road_points.size()] - road_points[posmod(i - 1, road_points.size())]
	return Vector3.UP.cross(tangent).normalized()


func edge(i: int, across: float, drop: float = 0.0) -> Vector3:
	return road_points[i] + roadside(i) * across - Vector3.UP * drop


func shoreline(z: float) -> float:
	return -27.0 + 3.0 * sin(z * 0.037) + 1.7 * sin(z * 0.071)


func build_land() -> void:
	var beach := surface_tool(DRY_SAND)
	var inland := surface_tool(GRASS, true)
	for z in range(-160, 430, 5):
		var a := shoreline(z)
		var b := shoreline(z + 5)
		quad(beach, Vector3(a - 4.0, -0.75, z), Vector3(a + 6.5, -0.12, z),
			Vector3(b + 6.5, -0.12, z + 5), Vector3(b - 4.0, -0.75, z + 5))
		inland.set_color(Color.WHITE.lerp(Color("918c69"), (1.0 + sin(z * 0.037)) * 0.12))
		quad(inland, Vector3(a + 6.5, -0.12, z), Vector3(325, -0.12, z),
			Vector3(325, -0.12, z + 5), Vector3(b + 6.5, -0.12, z + 5))
	commit_surface(beach, "Beach", 0.47)
	commit_surface(inland, "Ground", 0.57)


func build_road() -> void:
	var asphalt := surface_tool(ASPHALT, true)
	var shoulder := surface_tool(Color("958967"))
	var markings := surface_tool(Color("e6d8ab"))
	var patches := surface_tool(Color("3f4542"))
	for i in road_points.size():
		var j := (i + 1) % road_points.size()
		var wi := half_width(i)
		var wj := half_width(j)
		asphalt.set_color(Color.WHITE.lerp(Color("9a9588"), roughness(distances[i]) * 0.45))
		quad(asphalt, edge(i, -wi), edge(i, wi), edge(j, wj), edge(j, -wj))
		quad(shoulder, edge(i, -wi - SHOULDER_WIDTH, SHOULDER_DROP), edge(i, -wi), edge(j, -wj), edge(j, -wj - SHOULDER_WIDTH, SHOULDER_DROP))
		quad(shoulder, edge(i, wi), edge(i, wi + SHOULDER_WIDTH, SHOULDER_DROP), edge(j, wj + SHOULDER_WIDTH, SHOULDER_DROP), edge(j, wj))
		if i % 8 in [1, 2] and roughness(distances[i]) < 0.1:
			quad(markings, edge(i, -CENTRE_LINE, -0.014), edge(i, CENTRE_LINE, -0.014),
				edge(j, CENTRE_LINE, -0.014), edge(j, -CENTRE_LINE, -0.014))
		if roughness(distances[i]) > 0.45 and i % 11 in [2, 3]:
			var side := -1.0 if i % 22 < 11 else 1.0
			var centre := side * 1.25
			quad(patches, edge(i, centre - 0.58, -0.013), edge(i, centre + 0.5, -0.013),
				edge(j, centre + 0.42, -0.013), edge(j, centre - 0.49, -0.013))
	commit_surface(asphalt, "Asphalt", 1.0).material_override = grain_material(ASPHALT, 0.15)
	commit_surface(shoulder, "Shoulders", 0.62)
	commit_surface(markings, "CentreMarkings")
	commit_surface(patches, "Repairs")


func bay_transform(index: int, side: float) -> Transform3D:
	var across := roadside(index)
	return Transform3D(Basis(across, Vector3.UP, across.cross(Vector3.UP)), edge(index, side * BAY_OFFSET, SHOULDER_DROP))


func build_pull_offs() -> void:
	var pad := surface_tool(Color("a29b82"))
	add_pull_off(pad, PICKUP_INDEX, 1.0)
	add_pull_off(pad, DROPOFF_INDEX, -1.0)
	commit_surface(pad, "TaxiPullOffs", 0.82).material_override = grain_material(Color("a59c85"), 0.23)


func add_pull_off(pad: SurfaceTool, index: int, side: float) -> void:
	for i in range(index - 8, index + 8):
		var j := i + 1
		var inner_i := half_width(i) + SHOULDER_WIDTH
		var inner_j := half_width(j) + SHOULDER_WIDTH
		var outer_i := inner_i + 3.55 * (1.0 - smoothstep(4.0, 8.0, absf(i - index)))
		var outer_j := inner_j + 3.55 * (1.0 - smoothstep(4.0, 8.0, absf(j - index)))
		var a := edge(i, side * inner_i, SHOULDER_DROP)
		var b := edge(i, side * outer_i, SHOULDER_DROP)
		var c := edge(j, side * outer_j, SHOULDER_DROP)
		var d := edge(j, side * inner_j, SHOULDER_DROP)
		if side > 0.0:
			quad(pad, a, b, c, d)
		else:
			quad(pad, b, a, d, c)


func is_near_pull_off(index: int, side: float) -> bool:
	return (side > 0.0 and absi(index - PICKUP_INDEX) <= 9) or (side < 0.0 and absi(index - DROPOFF_INDEX) <= 9)


func build_wayside() -> void:
	var scenery := Node3D.new()
	scenery.name = "Wayside"
	add_child(scenery)
	var box := BoxMesh.new()
	var roof_mesh := PrismMesh.new()
	var trunk := CylinderMesh.new()
	trunk.top_radius = 0.12
	trunk.bottom_radius = 0.24
	trunk.radial_segments = 7
	var leaf := palm_crown()
	var bark := material(Color("74543e"))
	var green := material(Color("365635"))
	var lime := material(Color("577447"))
	var white := material(Color("d5c5a0"))
	var dark := material(Color("303e3e"))
	var tile := material(Color("945442"))
	var plaster: Array[StandardMaterial3D] = [material(Color("c8a579")), material(Color("95aaa0")), material(Color("dbbc91"))]
	for i in range(7, road_points.size() - 4, 8):
		var distance := distances[i]
		var side := -1.0 if i % 3 == 0 else 1.0
		if distance < 310.0:
			side = 1.0 if i % 4 != 0 else -1.0
		var point := edge(i, side * random.randf_range(7.2, 14.0))
		if point.x > shoreline(point.z) + 6.8 and not is_near_pull_off(i, side):
			place_palm(scenery, trunk, leaf, bark, green if i % 3 == 0 else lime, point)
		if distance > 365.0 and distance < 455.0 and i % 3 != 0:
			var lot_side := 1.0 if i % 2 == 0 else -1.0
			var lot := edge(i, lot_side * 10.0)
			place_house(scenery, box, roof_mesh, plaster[i % 3], tile, dark, lot, roadside(i) * -lot_side)
	for i in range(4, road_points.size(), 10):
		if is_near_pull_off(i, -1.0):
			continue
		var point := edge(i, -half_width(i) - 0.67)
		mesh_at(scenery, box, white, point + Vector3.UP * 0.28, Vector3(0.13, 0.55, 0.13))
		mesh_at(scenery, box, dark, point + Vector3.UP * 0.46, Vector3(0.137, 0.12, 0.137))
	for i in [9, 27, 43, 57]:
		place_palm(scenery, trunk, leaf, bark, lime, edge(i, -7.2))
	add_wayside_scrub(scenery)
	var hill := SphereMesh.new()
	hill.radial_segments = 10
	hill.rings = 5
	var ridge := material(Color("626f59"))
	for i in 8:
		mesh_at(scenery, hill, ridge, Vector3(258 + random.randf_range(-16, 30), -7.0, -90 + i * 71.0),
			Vector3(random.randf_range(76, 112), random.randf_range(34, 55), random.randf_range(95, 135)))


func add_wayside_scrub(parent: Node3D) -> void:
	var scrub := SphereMesh.new()
	scrub.radial_segments = 7
	scrub.rings = 3
	var scatter := MultiMesh.new()
	scatter.transform_format = MultiMesh.TRANSFORM_3D
	scatter.use_colors = true
	scatter.mesh = scrub
	var sites: Array[Vector3] = []
	for i in range(0, road_points.size(), 4):
		for side in [-1.0, 1.0]:
			var site := edge(i, float(side) * random.randf_range(4.65, 11.5))
			if site.x > shoreline(site.z) + 5.0 and not is_near_pull_off(i, side):
				sites.append(site)
	scatter.instance_count = sites.size()
	for i in sites.size():
		var size := random.randf_range(0.45, 1.3)
		var point := sites[i]
		point.y = size * 0.22 - 0.12
		var basis := Basis(Vector3.UP, random.randf_range(0.0, TAU)).scaled(Vector3(1.55, 0.78, 1.0) * size)
		scatter.set_instance_transform(i, Transform3D(basis, point))
		scatter.set_instance_color(i, Color("395d45").lerp(Color("849359"), random.randf()))
	var plants := MultiMeshInstance3D.new()
	plants.multimesh = scatter
	var paint := material(Color.WHITE)
	paint.vertex_color_use_as_albedo = true
	plants.material_override = paint
	plants.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(plants)


func place_palm(parent: Node3D, trunk: Mesh, crown: Mesh, bark: Material, leaf: Material, point: Vector3) -> void:
	var palm := Node3D.new()
	parent.add_child(palm)
	palm.position = Vector3(point.x, -0.16, point.z)
	palm.rotation = Vector3(0.085, random.randf_range(0, TAU), 0.1)
	var height := random.randf_range(4.3, 7.4)
	var spread := random.randf_range(0.85, 1.25)
	mesh_at(palm, trunk, bark, Vector3.UP * height * 0.5, Vector3(1, height / 2.0, 1))
	mesh_at(palm, crown, leaf, Vector3.UP * height, Vector3(spread, spread, spread))
	var body := StaticBody3D.new()
	palm.add_child(body)
	var collider := CollisionShape3D.new()
	var shape := CylinderShape3D.new()
	shape.height = height
	shape.radius = 0.19
	collider.shape = shape
	collider.position.y = height * 0.5
	body.add_child(collider)


func palm_crown() -> Mesh:
	var mesh := SurfaceTool.new()
	mesh.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in 8:
		var angle := i * TAU / 8.0
		var away := Vector3(cos(angle), 0.0, sin(angle))
		var across := Vector3.UP.cross(away)
		var mid := away * 1.05 + Vector3.UP * (0.4 + 0.11 * (i % 3))
		var rim := away * 2.3 - Vector3.UP * (0.35 + 0.17 * (i % 2))
		for side in [-1.0, 1.0]:
			var edge_of_leaf := mid + across * float(side) * 0.38 - Vector3.UP * 0.11
			for point in [Vector3.ZERO, edge_of_leaf, mid, mid, edge_of_leaf, rim]:
				mesh.add_vertex(point)
	mesh.generate_normals()
	return mesh.commit()


func place_house(parent: Node3D, box: Mesh, roof: Mesh, wall: Material, tile: Material, dark: Material, point: Vector3, facing: Vector3) -> void:
	var house := Node3D.new()
	parent.add_child(house)
	house.position = Vector3(point.x, -0.12, point.z)
	house.rotation.y = atan2(facing.x, facing.z)
	mesh_at(house, box, wall, Vector3(0, 1.25, 0), Vector3(5.2, 2.5, 4.7))
	mesh_at(house, roof, tile, Vector3(0, 3.05, 0), Vector3(5.8, 1.35, 5.3))
	mesh_at(house, box, dark, Vector3(0, 0.96, 2.36), Vector3(0.94, 1.9, 0.04))
	for x in [-1.58, 1.58]:
		mesh_at(house, box, dark, Vector3(x, 1.46, 2.36), Vector3(0.98, 0.76, 0.04))
	var body := StaticBody3D.new()
	house.add_child(body)
	var collision := CollisionShape3D.new()
	var shape := BoxShape3D.new()
	shape.size = Vector3(5.2, 2.5, 4.7)
	collision.shape = shape
	collision.position.y = 1.25
	body.add_child(collision)


func mesh_at(parent: Node3D, mesh: Mesh, paint: Material, point: Vector3, size: Vector3) -> void:
	var instance := MeshInstance3D.new()
	instance.mesh = mesh
	instance.material_override = paint
	instance.position = point
	instance.scale = size
	parent.add_child(instance)


func material(color: Color) -> StandardMaterial3D:
	var paint := StandardMaterial3D.new()
	paint.albedo_color = color
	paint.roughness = 0.94
	paint.cull_mode = BaseMaterial3D.CULL_DISABLED
	return paint


func surface_tool(color: Color, vertex_color: bool = false) -> SurfaceTool:
	var surface := SurfaceTool.new()
	surface.begin(Mesh.PRIMITIVE_TRIANGLES)
	var paint := material(color)
	paint.vertex_color_use_as_albedo = vertex_color
	surface.set_material(paint)
	return surface


func quad(surface: SurfaceTool, a: Vector3, b: Vector3, c: Vector3, d: Vector3) -> void:
	for point in [a, b, c, a, c, d]:
		surface.add_vertex(point)


func grain_material(color: Color, strength: float) -> ShaderMaterial:
	var paint := ShaderMaterial.new()
	paint.shader = ROAD_SURFACE
	paint.set_shader_parameter("surface_color", color)
	paint.set_shader_parameter("grain_strength", strength)
	return paint


func commit_surface(surface: SurfaceTool, surface_name: String, grip: float = -1.0) -> MeshInstance3D:
	surface.generate_normals()
	var mesh := MeshInstance3D.new()
	mesh.mesh = surface.commit()
	mesh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mesh.name = surface_name
	add_child(mesh)
	if grip >= 0.0:
		mesh.set_meta(&"grip", grip)
		mesh.create_trimesh_collision()
	return mesh
