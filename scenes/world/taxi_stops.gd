extends Node3D

var box := BoxMesh.new()
var sand_pot := CylinderMesh.new()
var paints: Dictionary[Color, StandardMaterial3D] = {}


func build(pickup: Transform3D, dropoff: Transform3D) -> void:
	build_tea_shop(facing_bay(pickup, 6.45, 1.1))
	build_lookout(facing_bay(dropoff, -4.25, -2.4))


func facing_bay(bay: Transform3D, across: float, along: float) -> Node3D:
	var root := Node3D.new()
	var toward_road := bay.basis.x * (-1.0 if across > 0.0 else 1.0)
	root.transform = Transform3D(Basis(Vector3.UP.cross(toward_road), Vector3.UP, toward_road), bay * Vector3(across, -0.045, along))
	add_child(root)
	return root


func build_tea_shop(shop: Node3D, title := "COAST ROAD TEA") -> void:
	sand_pot.top_radius = 0.5
	sand_pot.bottom_radius = 0.38
	sand_pot.height = 1.0
	sand_pot.radial_segments = 9
	shop.name = "TeaShop"
	var plaster := Color("d7ad78")
	var trim := Color("48756d")
	var wood := Color("684b3b")
	var stone := Color("9b9279")
	var inside := Color("514238")
	var iron := Color("3f4b47")
	piece(shop, stone, Vector3(0, 0.06, 0.44), Vector3(6.4, 0.12, 5.0))
	piece(shop, plaster, Vector3(0, 1.48, -1.9), Vector3(5.75, 2.8, 0.2))
	for x: float in [-2.78, 2.78]:
		piece(shop, plaster, Vector3(x, 1.48, -0.1), Vector3(0.20, 2.8, 3.6))
	for x: float in [-2.46, 2.46]:
		piece(shop, plaster, Vector3(x, 1.5, 1.65), Vector3(0.66, 2.72, 0.15))
	piece(shop, plaster, Vector3(0.0, 0.59, 1.65), Vector3(4.35, 0.98, 0.15))
	piece(shop, plaster, Vector3(0.0, 2.61, 1.65), Vector3(4.35, 0.55, 0.15))
	piece(shop, wood, Vector3(0, 1.10, 1.76), Vector3(4.47, 0.14, 0.54))
	piece(shop, inside, Vector3(0, 1.75, 0.2), Vector3(4.06, 1.26, 0.12))
	piece(shop, wood, Vector3(0, 1.45, 0.34), Vector3(3.92, 0.10, 0.25))
	for i in 9:
		var jar := instance(shop, sand_pot, Color("a9a17f").lerp(Color("bd7953"), float(i % 3) * 0.5), Vector3(-1.64 + 0.38 * i, 1.59, 0.38), Vector3(0.16, 0.24 + (i % 2) * 0.10, 0.16))
		piece(shop, iron, jar.position + Vector3.UP * jar.scale.y * 0.5, Vector3(0.16, 0.045, 0.16))
	for x: float in [-2.72, 2.72]:
		piece(shop, trim, Vector3(x, 1.25, 2.83), Vector3(0.14, 2.35, 0.15))
	for i in 13:
		var cloth := trim if i % 2 == 0 else Color("ddcc9d")
		var strip := piece(shop, cloth, Vector3((i - 6) * 0.45, 2.50, 2.21), Vector3(0.45, 0.045, 1.55))
		strip.rotation_degrees.x = 12
		piece(shop, cloth, Vector3((i - 6) * 0.45, 2.25, 2.96), Vector3(0.45, 0.16, 0.045))
	for side: float in [-1.0, 1.0]:
		var ridge_half := piece(shop, Color("965a45"), Vector3(0, 3.17, side * 1.06), Vector3(6.2, 0.14, 2.35))
		ridge_half.rotation_degrees.x = side * 20.0
		for i in 15:
			var seam := piece(shop, Color("804b3c"), Vector3((i - 7) * 0.40, 3.25, side * 1.06), Vector3(0.045, 0.06, 2.32))
			seam.rotation_degrees.x = side * 20.0
	piece(shop, wood, Vector3(0, 3.58, 0), Vector3(6.2, 0.12, 0.17))
	board(shop, title, Vector3(0.0, 2.77, 1.76), Vector2(2.9, 0.43), trim)
	bench(shop, Vector3(-1.75, 0.10, 2.48), wood, iron)
	instance(shop, sand_pot, Color("a86b4b"), Vector3(2.36, 0.3, 2.46), Vector3(0.62, 0.55, 0.62))
	piece(shop, Color("54754f"), Vector3(2.36, 0.66, 2.46), Vector3(0.55, 0.30, 0.45)).rotation.y = 0.5
	var lamp := OmniLight3D.new()
	lamp.position = Vector3(1.48, 2.13, 1.6)
	lamp.light_color = Color("ffc178")
	lamp.light_energy = 2.1
	lamp.omni_range = 4.8
	shop.add_child(lamp)
	collision_box(shop, Vector3(0, 1.42, -0.12), Vector3(5.76, 2.84, 3.65))


func build_lookout(deck: Node3D) -> void:
	deck.name = "BeachLookout"
	var timber := Color("96735a")
	var dark := Color("625044")
	var pale := Color("c1a489")
	var blue := Color("466c70")
	for i in 13:
		var plank := timber.lerp(pale, float(i % 4) * 0.18)
		piece(deck, plank, Vector3((i - 6) * 0.29, -0.045, -0.7), Vector3(0.275, 0.15, 2.72))
	for x: float in [-1.8, 0.0, 1.8]:
		piece(deck, dark, Vector3(x, 0.04, -2.02), Vector3(0.13, 2.02, 0.13))
		piece(deck, dark, Vector3(x, -0.40, 0.42), Vector3(0.16, 0.8, 0.16))
	for y: float in [0.37, 0.82]:
		piece(deck, timber, Vector3(0.0, y, -2.03), Vector3(3.76, 0.12, 0.09))
	var seat := Node3D.new()
	seat.position = Vector3(0.56, 0.035, -1.2)
	seat.rotation.y = PI
	deck.add_child(seat)
	bench(seat, Vector3.ZERO, pale, dark)
	piece(deck, dark, Vector3(-1.52, 0.58, 0.46), Vector3(0.11, 1.25, 0.11))
	board(deck, "TIDE POINT", Vector3(-1.52, 1.29, 0.47), Vector2(1.37, 0.34), blue)
	collision_box(deck, Vector3(0, -0.045, -0.7), Vector3(3.76, 0.15, 2.72))
	collision_box(deck, Vector3(0, 0.38, -2.03), Vector3(3.76, 1.13, 0.13))


func bench(parent: Node3D, at: Vector3, board_color: Color, frame_color: Color) -> void:
	for x: float in [-0.66, 0.66]:
		piece(parent, frame_color, at + Vector3(x, 0.23, 0.0), Vector3(0.12, 0.47, 0.45))
		piece(parent, frame_color, at + Vector3(x, 0.53, -0.20), Vector3(0.10, 0.62, 0.09))
	for z: float in [-0.12, 0.02, 0.16]:
		piece(parent, board_color, at + Vector3(0, 0.46, z), Vector3(1.63, 0.07, 0.12))
	for y: float in [0.64, 0.78]:
		piece(parent, board_color, at + Vector3(0, y, -0.21), Vector3(1.63, 0.11, 0.055))


func board(parent: Node3D, text: String, at: Vector3, size: Vector2, color: Color) -> void:
	piece(parent, color, at, Vector3(size.x, size.y, 0.075))
	var label := Label3D.new()
	label.text = text
	label.position = at + Vector3(0.0, -0.008, 0.045)
	label.modulate = Color("fae6bc")
	label.outline_size = 0
	label.font_size = 62
	label.pixel_size = size.y / 76.0
	parent.add_child(label)


func collision_box(parent: Node3D, at: Vector3, size: Vector3) -> void:
	var body := StaticBody3D.new()
	var shape := BoxShape3D.new()
	shape.size = size
	var collider := CollisionShape3D.new()
	collider.shape = shape
	collider.position = at
	body.add_child(collider)
	parent.add_child(body)


func piece(parent: Node3D, color: Color, at: Vector3, size: Vector3) -> MeshInstance3D:
	return instance(parent, box, color, at, size)


func instance(parent: Node3D, mesh: Mesh, color: Color, at: Vector3, size: Vector3) -> MeshInstance3D:
	if not paints.has(color):
		var surface := StandardMaterial3D.new()
		surface.albedo_color = color
		surface.roughness = 0.9
		paints[color] = surface
	var item := MeshInstance3D.new()
	item.mesh = mesh
	item.material_override = paints[color]
	item.position = at
	item.scale = size
	parent.add_child(item)
	return item
