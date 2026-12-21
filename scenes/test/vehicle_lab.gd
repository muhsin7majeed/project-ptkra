extends Node3D

const HALF_WIDTH := 3.4
const SHOULDER_WIDTH := 1.2
const ROAD_START := -10.0
const ROAD_END := 110.0
const STEP := 0.5

func _ready() -> void:
	add_strip("Asphalt", -HALF_WIDTH, HALF_WIDTH, Color("484e50"), 1.0)
	add_strip("LeftShoulder", -HALF_WIDTH - SHOULDER_WIDTH, -HALF_WIDTH, Color("927756"), 0.62)
	add_strip("RightShoulder", HALF_WIDTH, HALF_WIDTH + SHOULDER_WIDTH, Color("927756"), 0.62)
	for z in range(2, 106, 6):
		var marker := MeshInstance3D.new()
		var dash := PlaneMesh.new()
		dash.size = Vector2(0.09, 1.5)
		marker.mesh = dash
		marker.material_override = flat_material(Color("d9caa0"))
		marker.position = road_point(0.0, z) + Vector3.UP * 0.012
		var tangent := road_point(0.0, z + 0.5) - road_point(0.0, z - 0.5)
		marker.rotation = Vector3(-atan2(tangent.y, Vector2(tangent.x, tangent.z).length()), atan2(tangent.x, tangent.z), 0.0)
		add_child(marker)


func road_point(offset: float, z: float) -> Vector3:
	var bend := 12.0 * smoothstep(24.0, 58.0, z)
	var rise := 2.8 * (smoothstep(56.0, 79.0, z) - smoothstep(84.0, 108.0, z))
	var bump := 0.13 * (1.0 - smoothstep(0.0, 1.35, absf(z - 20.0)))
	return Vector3(bend + offset, rise + bump, z)


func add_strip(strip_name: String, left: float, right: float, color: Color, grip: float) -> void:
	var surface := SurfaceTool.new()
	surface.begin(Mesh.PRIMITIVE_TRIANGLES)
	surface.set_material(flat_material(color))
	for i in range(roundi((ROAD_END - ROAD_START) / STEP)):
		var z := ROAD_START + STEP * i
		var a := road_point(left, z)
		var b := road_point(right, z)
		var c := road_point(right, z + STEP)
		var d := road_point(left, z + STEP)
		for point in [a, b, c, a, c, d]:
			surface.add_vertex(point)
	surface.generate_normals()
	var strip := MeshInstance3D.new()
	strip.name = strip_name
	strip.set_meta(&"grip", grip)
	strip.mesh = surface.commit()
	add_child(strip)
	strip.create_trimesh_collision()


func flat_material(color: Color) -> StandardMaterial3D:
	var material := StandardMaterial3D.new()
	material.albedo_color = color
	return material
