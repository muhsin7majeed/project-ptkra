extends RefCounted

# Autorickshaw and private bus. No model with a suitable licence was found.
# Both face +Z and stand on Y = 0, with the same node names as the pack cars.
const BUS_BOARDS := ["ഹരിപ്പാട്", "ആലപ്പുഴ", "കരുവാറ്റ", "തോട്ടപ്പള്ളി"]


class Shape:
	var mesh := SurfaceTool.new()

	func _init() -> void:
		mesh.begin(Mesh.PRIMITIVE_TRIANGLES)

	func face(corners: Array[Vector3], color: Color) -> void:
		var normal := (corners[2] - corners[0]).cross(corners[1] - corners[0]).normalized()
		for k in range(1, corners.size() - 1):
			for corner: int in [0, k, k + 1]:
				mesh.set_normal(normal)
				mesh.set_color(color)
				mesh.add_vertex(corners[corner])

	func box(at: Vector3, size: Vector3, color: Color) -> void:
		var h := size * 0.5
		var p: Array[Vector3] = []
		for k in 8:
			p.append(at + Vector3(h.x if k & 1 else -h.x, h.y if k & 2 else -h.y, h.z if k & 4 else -h.z))
		for side: Array in [[0, 2, 3, 1], [4, 5, 7, 6], [0, 4, 6, 2], [1, 3, 7, 5], [2, 6, 7, 3], [0, 1, 5, 4]]:
			face([p[side[0]], p[side[3]], p[side[2]], p[side[1]]], color)

	# A side outline of (z, y) points, running clockwise from the front, given width.
	func extrude(outline: Array[Vector2], half: float, color: Color, side_color := Color.TRANSPARENT) -> void:
		var walls := side_color if side_color.a > 0.0 else color
		for k in outline.size():
			var a := outline[k]
			var b := outline[(k + 1) % outline.size()]
			face([Vector3(-half, a.y, a.x), Vector3(-half, b.y, b.x), Vector3(half, b.y, b.x), Vector3(half, a.y, a.x)], color)
		for side: float in [-half, half]:
			var pieces := Geometry2D.triangulate_polygon(PackedVector2Array(outline))
			for k in range(0, pieces.size(), 3):
				var corners: Array[Vector3] = []
				for corner in 3:
					var point := outline[pieces[k + corner]]
					corners.append(Vector3(side, point.y, point.x))
				face(corners, walls)

	func build(label: String, roughness := 0.55) -> MeshInstance3D:
		var paint := StandardMaterial3D.new()
		paint.vertex_color_use_as_albedo = true
		paint.vertex_color_is_srgb = true
		paint.roughness = roughness
		paint.cull_mode = BaseMaterial3D.CULL_DISABLED
		mesh.set_material(paint)
		var part := MeshInstance3D.new()
		part.name = label
		part.mesh = mesh.commit()
		return part


static func lamp(label: String, spots: Array, size: Vector3, color: Color) -> MeshInstance3D:
	var shape := Shape.new()
	for spot: Vector3 in spots:
		shape.box(spot, size, color)
	var part := shape.build(label, 0.2)
	(part.mesh.surface_get_material(0) as StandardMaterial3D).emission = color
	return part


static func wheel(label: String, at: Vector3, width: float) -> Node3D:
	var hub := MeshInstance3D.new()
	hub.name = label
	hub.position = at
	var shape := Shape.new()
	var sides := 16
	for k in sides:
		var a := TAU * k / sides
		var b := TAU * (k + 1) / sides
		var p := Vector3(0, sin(a), cos(a)) * at.y
		var q := Vector3(0, sin(b), cos(b)) * at.y
		var w := Vector3(width * 0.5, 0, 0)
		shape.face([p - w, q - w, q + w, p + w], Color("1b1c1e"))
		for side: float in [-1.0, 1.0]:
			shape.face([w * side, p + w * side, q + w * side], Color("1b1c1e"))
			shape.face([w * side * 1.04, p * 0.58 + w * side * 1.04, q * 0.58 + w * side * 1.04], Color("b9bdbf") if k % 4 else Color("6d7174"))
	var tyre := shape.build("tyre")
	hub.mesh = tyre.mesh
	tyre.free()
	return hub


static func rickshaw() -> Node3D:
	var root := Node3D.new()
	var body := Shape.new()
	var black := Color("1d2022")
	var yellow := Color("efb81f")
	var tub: Array[Vector2] = [Vector2(1.28, 0.3), Vector2(1.36, 0.62), Vector2(1.12, 0.98), Vector2(0.96, 0.98), Vector2(0.86, 0.34), Vector2(0.2, 0.3), Vector2(0.1, 0.62), Vector2(-1.15, 0.72), Vector2(-1.3, 0.62), Vector2(-1.3, 0.28)]
	body.extrude(tub, 0.6, black, Color("26292b"))
	body.box(Vector3(0, 0.29, -0.05), Vector3(1.2, 0.06, 2.3), black)
	# Hood: yellow canvas over a rounded frame.
	var hood: Array[Vector2] = [Vector2(0.82, 1.62), Vector2(0.62, 1.74), Vector2(-0.9, 1.76), Vector2(-1.2, 1.6), Vector2(-1.3, 0.72), Vector2(-1.22, 0.72), Vector2(-1.12, 1.54), Vector2(-0.88, 1.68), Vector2(0.62, 1.66)]
	body.extrude(hood, 0.62, yellow)
	for side: float in [-1.0, 1.0]:
		body.face([Vector3(side * 0.61, 0.72, -1.28), Vector3(side * 0.61, 1.62, -1.16), Vector3(side * 0.61, 1.7, -0.62), Vector3(side * 0.61, 0.68, -0.62)], yellow)
		body.face([Vector3(side * 0.56, 0.98, 1.05), Vector3(side * 0.56, 1.64, 0.78), Vector3(side * 0.5, 1.64, 0.76), Vector3(side * 0.5, 0.98, 1.03)], black)
		body.box(Vector3(side * 0.58, 1.15, 0.16), Vector3(0.05, 1.0, 0.05), black)
		body.box(Vector3(side * 0.66, 1.2, 0.98), Vector3(0.12, 0.09, 0.03), Color("9aa3a8"))
	# Rear window, black lower panel and plate.
	body.box(Vector3(0, 1.36, -1.245), Vector3(0.62, 0.26, 0.03), Color("20282c"))
	body.box(Vector3(0, 0.86, -1.305), Vector3(1.24, 0.3, 0.03), black)
	body.box(Vector3(0, 0.5, -1.32), Vector3(0.36, 0.13, 0.02), Color("e9c33a"))
	body.box(Vector3(0, 1.08, -1.29), Vector3(1.25, 0.05, 0.03), Color("c4362a"))
	body.box(Vector3(0, 0.62, -0.62), Vector3(1.05, 0.16, 0.5), Color("6a2f2a"))
	body.box(Vector3(0, 0.98, -0.92), Vector3(1.05, 0.55, 0.12), Color("6a2f2a"))
	body.box(Vector3(0, 0.66, 0.3), Vector3(0.5, 0.1, 0.36), Color("3a3230"))
	body.box(Vector3(0, 0.98, 0.72), Vector3(0.62, 0.04, 0.04), Color("777d80"))
	# Driver in a khaki shirt.
	var khaki := Color("b99a62")
	body.box(Vector3(0, 1.0, 0.32), Vector3(0.38, 0.52, 0.22), khaki)
	body.box(Vector3(0, 0.74, 0.52), Vector3(0.36, 0.14, 0.42), Color("4a4238"))
	body.box(Vector3(0, 1.38, 0.34), Vector3(0.19, 0.23, 0.2), Color("7a5238"))
	body.box(Vector3(0, 1.48, 0.32), Vector3(0.21, 0.08, 0.22), Color("16130f"))
	for side: float in [-1.0, 1.0]:
		body.box(Vector3(side * 0.24, 1.05, 0.52), Vector3(0.09, 0.09, 0.42), khaki)
	root.add_child(body.build("body"))
	var glass := Shape.new()
	glass.face([Vector3(-0.52, 1.0, 1.05), Vector3(-0.52, 1.62, 0.79), Vector3(0.52, 1.62, 0.79), Vector3(0.52, 1.0, 1.05)], Color("b9d2dc"))
	var pane := glass.build("glass", 0.1)
	var clear := pane.mesh.surface_get_material(0) as StandardMaterial3D
	clear.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	clear.albedo_color.a = 0.22
	root.add_child(pane)
	root.add_child(lamp("lamps_front", [Vector3(0, 0.76, 1.3)], Vector3(0.2, 0.18, 0.06), Color("fff1cc")))
	root.add_child(lamp("lamps_rear", [Vector3(-0.5, 0.52, -1.32), Vector3(0.5, 0.52, -1.32)], Vector3(0.12, 0.12, 0.05), Color("c81f16")))
	root.add_child(wheel("wheel_f", Vector3(0, 0.22, 1.05), 0.12))
	root.add_child(wheel("wheel_rl", Vector3(0.54, 0.22, -0.82), 0.12))
	root.add_child(wheel("wheel_rr", Vector3(-0.54, 0.22, -0.82), 0.12))
	return root


static func bus(style: int) -> Node3D:
	var root := Node3D.new()
	var schemes := [[Color("1f6fb8"), Color("eef1ee"), Color("e2a51c")], [Color("b5302a"), Color("f0c337"), Color("f3efe2")], [Color("23824f"), Color("f1eee0"), Color("d8462f")]]
	var scheme: Array = schemes[style % schemes.size()]
	var body := Shape.new()
	var shell: Array[Vector2] = [Vector2(4.35, 0.45), Vector2(4.42, 1.25), Vector2(4.2, 2.62), Vector2(4.0, 2.9), Vector2(-4.2, 2.95), Vector2(-4.38, 2.7), Vector2(-4.4, 0.55)]
	body.extrude(shell, 1.17, scheme[0], scheme[0])
	body.box(Vector3(0, 2.98, -0.4), Vector3(1.9, 0.08, 6.6), scheme[1])
	for side: float in [-1.0, 1.0]:
		body.box(Vector3(side * 1.175, 1.12, 0), Vector3(0.02, 0.26, 8.5), scheme[1])
		body.box(Vector3(side * 1.177, 0.9, 0), Vector3(0.02, 0.1, 8.5), scheme[2])
		body.box(Vector3(side * 1.177, 2.62, 0), Vector3(0.02, 0.2, 8.2), scheme[1])
		# Open window bays with rolled shutters, typical of local private buses.
		for k in 8:
			var z := -3.55 + k * 0.92
			body.box(Vector3(side * 1.18, 1.86, z), Vector3(0.02, 0.92, 0.78), Color("20282c"))
			body.box(Vector3(side * 1.19, 2.27, z), Vector3(0.02, 0.12, 0.76), Color("5d6a70"))
			body.box(Vector3(side * 1.195, 1.6, z), Vector3(0.02, 0.03, 0.78), Color("b9c0c2"))
		body.box(Vector3(side * 1.38, 1.95, 4.3), Vector3(0.22, 0.34, 0.06), Color("22272a"))
	# Passenger doors are on the left, the kerb side.
	for z: float in [3.72, -3.3]:
		body.box(Vector3(1.185, 1.5, z), Vector3(0.03, 1.95, 0.74), Color("171b1d"))
	body.box(Vector3(0, 0.62, 4.42), Vector3(2.3, 0.26, 0.14), Color("33383b"))
	body.box(Vector3(0, 0.62, -4.44), Vector3(2.3, 0.24, 0.12), Color("33383b"))
	body.box(Vector3(0, 1.05, 4.42), Vector3(1.0, 0.3, 0.05), Color("2a2f32"))
	body.box(Vector3(0, 2.0, -4.42), Vector3(1.7, 0.8, 0.03), Color("20282c"))
	body.box(Vector3(0, 2.6, 4.23), Vector3(1.9, 0.34, 0.1), Color("f2e9c9"))
	root.add_child(body.build("body"))
	var glass := Shape.new()
	glass.face([Vector3(-1.06, 1.38, 4.415), Vector3(-1.06, 2.36, 4.26), Vector3(1.06, 2.36, 4.26), Vector3(1.06, 1.38, 4.415)], Color("27343b"))
	root.add_child(glass.build("glass", 0.08))
	root.add_child(lamp("lamps_front", [Vector3(-0.88, 0.98, 4.42), Vector3(0.88, 0.98, 4.42)], Vector3(0.28, 0.22, 0.06), Color("fff1cc")))
	root.add_child(lamp("lamps_rear", [Vector3(-0.98, 1.0, -4.42), Vector3(0.98, 1.0, -4.42)], Vector3(0.16, 0.34, 0.05), Color("c81f16")))
	for spot: Array in [["wheel_fl", 1.0, 2.75], ["wheel_fr", -1.0, 2.75], ["wheel_rl", 1.0, -2.45], ["wheel_rr", -1.0, -2.45]]:
		root.add_child(wheel(spot[0], Vector3(spot[1], 0.48, spot[2]), 0.3))
	var board := Label3D.new()
	board.text = BUS_BOARDS[style % BUS_BOARDS.size()]
	board.font = preload("res://assets/fonts/NotoSansMalayalam-Bold.ttf")
	board.font_size = 64
	board.pixel_size = 0.0042
	board.outline_size = 0
	board.modulate = Color("8f1d18")
	board.position = Vector3(0, 2.6, 4.29)
	board.visibility_range_end = 70.0
	root.add_child(board)
	return root
