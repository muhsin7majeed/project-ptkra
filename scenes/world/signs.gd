extends Node3D

# Place boards and traffic signs. Each finds clear ground beside the road, on the
# left of the driver it is meant for, and keeps plants out of its view.
const FOLDER := "res://assets/environment/road_signs/%s.glb"
const GREEN := Color("14603f")
const LETTERS := Color("f5f3ea")
# Ring sample, way (+1 for traffic along rising samples), Malayalam, English.
# Arrows go with the English line.
const BOARDS: Array[Array] = [
	[28, 1, "പല്ലന", "Pallana  ↑"],
	[318, 1, "കുമാരകോടി  ·  തൃക്കുന്നപ്പുഴ", "← Kumarakodi   Thrikkunnappuzha ↑"],
	[402, 1, "പല്ലന", "PALLANA"],
	[452, 1, "കുമാരകോടി പാലം", "Kumarakodi Bridge"],
	[528, -1, "കുമാരകോടി പാലം", "Kumarakodi Bridge"],
	[770, 1, "കണക്കാലിപ്പാലം", "← Kanakaalipalam"],
	[1174, 1, "ആലപ്പുഴ  ·  ഹരിപ്പാട്", "← Alappuzha   Haripad →"],
	[1486, 1, "കരുവാറ്റ", "KARUVATTA"],
	[1560, -1, "കരുവാറ്റ", "KARUVATTA"],
	[1858, 1, "കണക്കാലിപ്പാലം", "← Kanakaalipalam"],
	[2182, 1, "ആലപ്പുഴ  ·  തോട്ടപ്പള്ളി", "Alappuzha ↑   ← Thottappally"],
	[24, -1, "തോട്ടപ്പള്ളി", "THOTTAPPALLY"],
]
const SHIELDS: Array[Array] = [[1246, 1], [1590, -1], [1780, 1], [2060, -1]]
const ARROW := 0.72 # Metres.
const ROW := 1.4
const TURNS := {"↑": 0.0, "←": PI * 0.5, "→": -PI * 0.5}
# Small signs: file, ring sample, way.
const SMALL: Array[Array] = [
	["children", 612, 1], ["children", 668, -1], ["children", 1212, 1], ["children", 1262, -1], ["children", 1112, 1], ["children", 1150, -1],
	["hospital", 1478, 1], ["hospital", 1548, -1], ["bus_stop", 118, 1], ["bus_stop", 948, 1], ["bus_stop", 1340, 1], ["bus_stop", 1412, -1], ["bus_stop", 2090, 1],
	["bumps", 170, 1], ["bumps", 218, -1], ["bumps", 536, 1], ["bumps", 614, -1], ["bumps", 796, 1], ["bumps", 874, -1], ["bumps", 956, 1], ["bumps", 1044, -1],
	["petrol", 1700, 1], ["petrol", 1748, -1], ["petrol", 1918, 1], ["petrol", 1972, -1], ["petrol", 654, 1], ["petrol", 702, -1],
	["parking", 1552, 1], ["give_way", 1166, 1], ["no_parking", 1230, 1], ["no_parking", 380, 1],
]

var world: Node3D
var layout: RefCounted
var roadside: Node3D
var steel: StandardMaterial3D
var placed := 0
var arrow_shape: ArrayMesh
var missed: Array[String] = []


func build(owner_world: Node3D, owner_roadside: Node3D) -> void:
	world = owner_world
	layout = world.layout
	roadside = owner_roadside
	steel = world.paint(Color("8b9092"))
	for item in BOARDS:
		var spot := find_spot(item[0], item[1], 2.7, 1.9, 20)
		if spot != Transform3D.IDENTITY:
			place_board(spot, item[2], item[3])
		else:
			missed.append(item[3])
	for item in SHIELDS:
		var spot := find_spot(item[0], item[1], 0.7, 1.2, 16)
		if spot != Transform3D.IDENTITY:
			shield(spot)
	for town: Dictionary in roadside.TOWNS:
		for end: Array in [[town.from - 5, 1], [town.to + 5, -1]]:
			small("speed_40", end[0], end[1])
	for item in SMALL:
		small(item[0], item[1], item[2])
	# Black and white bars warn of each bridge's narrow ends.
	for bridge: Dictionary in layout.bridges:
		var reach := ceili((float(bridge.half_span) + 30.0) / layout.spacing)
		for way: int in [1, -1]:
			small("obstacle", bridge.index - way * reach, way, 0.3)


# The nearest clear place to the wanted sample, or IDENTITY. The frame's +Z faces
# the driver.
func find_spot(want: int, way: int, half: float, away: float, search: int) -> Transform3D:
	for step in search * 2:
		# Look back along the road first: early is better than late.
		var shift := (step + 1) / 2 * (-1 if step % 2 == 1 else 1) * way
		var i := posmod(want + shift, layout.ring.size())
		if layout.ring[i].y > 0.3 or roadside.leaves_loop(i, 3.5) or world.near_fare_stop(i):
			continue
		var left: Vector3 = layout.lateral(layout.ring, i, true) * way
		var ahead := left.cross(Vector3.UP)
		for extra: float in [0.0, 0.8, 1.8]:
			var foot: Vector3 = layout.ring[i] + left * (layout.widths[i] + 0.9 + away * 0.5 + half + extra - (half if half < 1.0 else 0.0))
			foot.y = world.LAND_Y
			var free := true
			for x: float in [-half, 0.0, half]:
				for z: float in [0.0, 4.0]:
					var at := foot + left * x - ahead * z
					free = free and roadside.is_clear(world, at, 0.15) and at.x > layout.shore_x(at.z) + 3.0
			if free:
				return Transform3D(Basis(Vector3.UP.cross(-ahead), Vector3.UP, -ahead), foot)
	return Transform3D.IDENTITY


func stand(spot: Transform3D, sight: bool) -> Node3D:
	var holder := Node3D.new()
	holder.transform = spot
	add_child(holder)
	holder.add_to_group(&"road_signs")
	if sight:
		world.sign_spots.append(spot.affine_inverse())
	placed += 1
	return holder


# Each destination has its own row: a painted arrow beside both languages.
# Letters for arrows are too thin to read from a moving car.
func place_board(spot: Transform3D, malayalam: String, english: String) -> void:
	var holder := stand(spot, true)
	var here := malayalam.split("  ·  ")
	var names: Array[String] = []
	var turns: Array[String] = []
	for part in english.split("   ") if here.size() > 1 else PackedStringArray([english]):
		var turn := ""
		for arrow: String in TURNS:
			if arrow in part:
				turn = arrow
		turns.append(turn)
		names.append(part.replace(turn, "").strip_edges() if turn else part)
	var tall := ROW * here.size() + 0.1
	var foot := 2.2
	for x: float in [-1.5, 1.5]:
		world.local_box(holder, Vector3(x, (foot + tall) * 0.5, -0.06), Vector3(0.11, foot + tall, 0.11), steel)
	world.local_box(holder, Vector3(0, foot + tall * 0.5, 0.0), Vector3(4.4, tall, 0.05), world.paint(Color("f5f3ea"), true))
	world.local_box(holder, Vector3(0, foot + tall * 0.5, 0.012), Vector3(4.26, tall - 0.14, 0.05), world.paint(GREEN, true))
	for row in here.size():
		var middle := foot + tall - 0.05 - ROW * (row + 0.5)
		var x := 0.0
		var room := 3.9
		if turns[row]:
			var side := 1.0 if turns[row] == "→" else -1.0
			room = 3.9 - ARROW - 0.2
			x = -side * (ARROW + 0.2) * 0.5
			var arrow := MeshInstance3D.new()
			arrow.mesh = arrow_mesh()
			arrow.position = Vector3(side * (1.95 - ARROW * 0.5), middle, 0.045)
			arrow.rotation.z = TURNS[turns[row]]
			arrow.visibility_range_end = 160.0
			arrow.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			holder.add_child(arrow)
		write(holder, here[row], Vector3(x, middle + 0.31, 0.045), 0.0062, room)
		write(holder, names[row], Vector3(x, middle - 0.32, 0.045), 0.0052, room)


# Points up, faces the driver.
func arrow_mesh() -> ArrayMesh:
	if arrow_shape != null:
		return arrow_shape
	var half := ARROW * 0.5
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	tool.set_normal(Vector3.BACK)
	for point: Vector2 in [Vector2(-1, 0.05), Vector2(0, 1), Vector2(1, 0.05), Vector2(-0.3, 0.06), Vector2(0.3, 0.06), Vector2(0.3, -1), Vector2(-0.3, 0.06), Vector2(0.3, -1), Vector2(-0.3, -1)]:
		tool.add_vertex(Vector3(point.x, point.y, 0) * half)
	tool.set_material(world.paint(LETTERS, true))
	arrow_shape = tool.commit()
	return arrow_shape


func write(holder: Node3D, text: String, at: Vector3, size: float, room: float) -> void:
	var label := Label3D.new()
	label.text = text
	label.font = world.SIGN_FONT
	label.font_size = 80
	label.outline_size = 0
	label.modulate = LETTERS
	label.position = at
	label.pixel_size = minf(size, room / world.SIGN_FONT.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, 80).x)
	label.visibility_range_end = 160.0
	holder.add_child(label)


func shield(spot: Transform3D) -> void:
	var holder := stand(spot, true)
	world.local_box(holder, Vector3(0, 1.1, 0), Vector3(0.09, 2.3, 0.09), steel)
	world.local_box(holder, Vector3(0, 2.35, 0.02), Vector3(0.92, 1.06, 0.05), world.paint(Color("20242a")))
	world.local_box(holder, Vector3(0, 2.35, 0.05), Vector3(0.82, 0.96, 0.04), world.paint(Color("f0b722")))
	var text := Label3D.new()
	text.text = "NH\n66"
	text.font = world.SIGN_FONT
	text.font_size = 72
	text.pixel_size = 0.0055
	text.line_spacing = -26.0
	text.outline_size = 0
	text.modulate = Color("20242a")
	text.position = Vector3(0, 2.33, 0.08)
	holder.add_child(text)


func small(file: String, want: int, way: int, height := 1.9) -> void:
	var spot := find_spot(want, way, 0.45, 0.7, 12)
	if spot == Transform3D.IDENTITY:
		missed.append(file)
		return
	var holder := stand(spot, true)
	if height > 1.0:
		world.local_box(holder, Vector3(0, height * 0.5 + 0.3, -0.04), Vector3(0.07, height + 0.6, 0.07), steel)
	var face := (load(FOLDER % file) as PackedScene).instantiate() as Node3D
	face.position.y = height
	holder.add_child(face)
	for mesh: MeshInstance3D in face.find_children("*", "MeshInstance3D", true, false):
		mesh.visibility_range_end = 140.0
