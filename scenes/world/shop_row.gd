extends Node3D

# Small Kerala shopfronts: plastered rooms with rolling shutters, sheet or tile
# awnings and painted boards. Each street becomes one mesh.
# Made-up names in local patterns: an owner, a family house, a deity or star, a
# saint, or a cheerful word. None is meant to be a particular business.
const NAMES := [
	["Aiswarya Bakery", "ഐശ്വര്യ ബേക്കറി"],
	["New Kerala Bakery", "ന്യൂ കേരള ബേക്കറി"],
	["St. George Bakery", "സെന്റ് ജോർജ് ബേക്കറി"],
	["Best Bakers", "ബെസ്റ്റ് ബേക്കേഴ്സ്"],
	["Raghavan's Tea Shop", "രാഘവന്റെ ചായക്കട"],
	["Kuttan's Tea Shop", "കുട്ടന്റെ ചായക്കട"],
	["Sasi Stores", "ശശി സ്റ്റോഴ്സ്"],
	["Rajan Stores", "രാജൻ സ്റ്റോഴ്സ്"],
	["Sree Krishna Stores", "ശ്രീകൃഷ്ണ സ്റ്റോഴ്സ്"],
	["Al Ameen Stores", "അൽ അമീൻ സ്റ്റോഴ്സ്"],
	["Puthenpurayil Stores", "പുത്തൻപുരയിൽ സ്റ്റോഴ്സ്"],
	["Vadakkedath Agencies", "വടക്കേടത്ത് ഏജൻസീസ്"],
	["Amrutha Medicals", "അമൃത മെഡിക്കൽസ്"],
	["Jeeva Medicals", "ജീവ മെഡിക്കൽസ്"],
	["Hotel Udaya", "ഹോട്ടൽ ഉദയ"],
	["Hotel Malabar", "ഹോട്ടൽ മലബാർ"],
	["Amma Hotel", "അമ്മ ഹോട്ടൽ"],
	["Lekshmi Textiles", "ലക്ഷ്മി ടെക്സ്റ്റൈൽസ്"],
	["Kairali Textiles", "കൈരളി ടെക്സ്റ്റൈൽസ്"],
	["Revathi Silks", "രേവതി സിൽക്സ്"],
	["Nadan Vegetables", "നാടൻ പച്ചക്കറി"],
	["Karthika Fruits", "കാർത്തിക ഫ്രൂട്ട്സ്"],
	["Cell World", "സെൽ വേൾഡ്"],
	["Smart Mobiles", "സ്മാർട്ട് മൊബൈൽസ്"],
	["Friends Cool Bar", "ഫ്രണ്ട്സ് കൂൾ ബാർ"],
	["Noor Cool Bar", "നൂർ കൂൾ ബാർ"],
	["Star Tailors", "സ്റ്റാർ ടെയ്‌ലേഴ്സ്"],
	["Modern Tailors", "മോഡേൺ ടെയ്‌ലേഴ്സ്"],
	["Brothers Electricals", "ബ്രദേഴ്സ് ഇലക്ട്രിക്കൽസ്"],
	["Deepam Electricals", "ദീപം ഇലക്ട്രിക്കൽസ്"],
	["Vidya Stationery", "വിദ്യ സ്റ്റേഷനറി"],
	["Santhosh Saloon", "സന്തോഷ് സലൂൺ"],
	["Anugraha Jewellers", "അനുഗ്രഹ ജ്വല്ലേഴ്സ്"],
	["Chandran Cycle Works", "ചന്ദ്രൻ സൈക്കിൾ വർക്സ്"],
	["Sangeetha Studio", "സംഗീത സ്റ്റുഡിയോ"],
	["Thomas Hardware", "തോമസ് ഹാർഡ്‌വെയർ"],
]
const WALLS := [Color("f0dfb8"), Color("d8e6d0"), Color("f2c9a4"), Color("cfdfe8"), Color("efe9dc"), Color("e9b7a0"), Color("e6d27c")]
const BOARDS := [Color("a3262a"), Color("1f5fa8"), Color("23713f"), Color("d8a312"), Color("6b2b7a"), Color("0f7f86")]
const AWNINGS := [Color("a9583f"), Color("3d7899"), Color("4f8a5b"), Color("b34d32"), Color("8f9a9b")]
const DEPTH := 7.0

var mesh := SurfaceTool.new()
var lit := SurfaceTool.new()
var deck: Array = []
var count := 0


func _init() -> void:
	mesh.begin(Mesh.PRIMITIVE_TRIANGLES)
	lit.begin(Mesh.PRIMITIVE_TRIANGLES)


# The front faces +Z at z = 0; the building runs back from there.
func add_shop(pose: Transform3D, width: float, rng: RandomNumberGenerator) -> void:
	count += 1
	var wall: Color = WALLS[rng.randi() % WALLS.size()]
	var trim := wall.darkened(0.35)
	var board: Color = BOARDS[rng.randi() % BOARDS.size()]
	var tall := rng.randf() < 0.38
	var tiled := not tall and rng.randf() < 0.45
	var height := 3.3
	var w := width - 0.25
	block(pose, Vector3(0, 0.14, -DEPTH * 0.5 + 0.5), Vector3(w + 0.2, 0.5, DEPTH + 1.2), Color("9c968a"))
	block(pose, Vector3(0, height * 0.5 + 0.35, -DEPTH * 0.5 - 0.35), Vector3(w, height, DEPTH - 0.7), wall)
	var bays := 2 if width > 5.6 else 1
	var gap := w / bays
	for k in bays:
		var x := (k + 0.5) * gap - w * 0.5
		var open := rng.randf() < 0.62
		block(pose, Vector3(x, 1.6, -0.66), Vector3(gap - 0.55, 2.4, 0.1), Color("2a2523") if open else Color("8fa0a6"))
		block(pose, Vector3(x, 2.86, -0.6), Vector3(gap - 0.45, 0.2, 0.2), Color("6f7d82"))
		if open:
			stock(pose, x, gap - 0.8, rng)
		else:
			for line in 7:
				block(pose, Vector3(x, 0.62 + line * 0.32, -0.6), Vector3(gap - 0.6, 0.04, 0.03), Color("6f8087"))
	for k in bays + 1:
		block(pose, Vector3(k * gap - w * 0.5, 1.9, -0.45), Vector3(0.26, 3.1, 0.5), trim)
	slope(pose, w + 0.3, Vector2(3.35, -0.5), Vector2(2.75, 1.35), AWNINGS[rng.randi() % AWNINGS.size()])
	for side: float in [-1.0, 1.0]:
		block(pose, Vector3(side * (w * 0.5 - 0.05), 1.55, 1.2), Vector3(0.08, 2.4, 0.08), Color("5d625f"))
	if tall:
		block(pose, Vector3(0, 5.2, -DEPTH * 0.5 - 0.2), Vector3(w, 3.0, DEPTH - 1.0), wall.lightened(0.12))
		block(pose, Vector3(0, 6.8, -DEPTH * 0.5 - 0.1), Vector3(w + 0.5, 0.22, DEPTH - 0.3), trim)
		for k in bays:
			var x := (k + 0.5) * gap - w * 0.5
			block(pose, Vector3(x, 5.35, -0.68), Vector3(1.25, 1.2, 0.08), Color("38505a"))
			block(pose, Vector3(x, 5.35, -0.64), Vector3(0.07, 1.2, 0.05), Color("e8e2d2"))
			block(pose, Vector3(x, 6.08, -0.45), Vector3(1.6, 0.09, 0.55), trim)
	elif tiled:
		slope(pose, w + 0.7, Vector2(5.1, -DEPTH * 0.5 - 0.3), Vector2(3.5, 0.1), Color("a5553c"))
		slope(pose, w + 0.7, Vector2(5.1, -DEPTH * 0.5 - 0.3), Vector2(3.5, -DEPTH - 0.6), Color("a5553c"))
		for side: float in [-1.0, 1.0]:
			gable(pose, side * w * 0.5, wall)
	else:
		block(pose, Vector3(0, 3.95, -DEPTH * 0.5 - 0.35), Vector3(w + 0.2, 0.55, DEPTH - 0.5), wall.darkened(0.08))
	# Deal from a shuffled deck so a name never repeats within a street.
	if deck.is_empty():
		deck = NAMES.duplicate()
		for k in range(deck.size() - 1, 0, -1):
			var other := rng.randi() % (k + 1)
			var held: Variant = deck[k]
			deck[k] = deck[other]
			deck[other] = held
	var words: Array = deck.pop_back()
	var sign_width := minf(w - 0.3, 5.4)
	block(pose, Vector3(0, 3.86, 0.06), Vector3(sign_width, 0.94, 0.1), board)
	var text := Label3D.new()
	text.text = "%s\n%s" % [words[1], words[0]]
	text.line_spacing = -30.0
	text.font = preload("res://assets/fonts/NotoSansMalayalam-Bold.ttf")
	text.font_size = 64
	text.outline_size = 0
	text.modulate = Color("fff6dc")
	var widest := 1.0
	for line: String in words:
		widest = maxf(widest, text.font.get_string_size(line, HORIZONTAL_ALIGNMENT_LEFT, -1, 64).x)
	text.pixel_size = minf(0.0058, (sign_width - 0.3) / widest)
	text.visibility_range_end = 85.0
	text.transform = pose * Transform3D(Basis.IDENTITY, Vector3(0, 3.86, 0.125))
	add_child(text)
	var body := StaticBody3D.new()
	body.transform = pose
	var shape := CollisionShape3D.new()
	var solid := BoxShape3D.new()
	solid.size = Vector3(width, 4.0, DEPTH + 0.6)
	shape.shape = solid
	shape.position = Vector3(0, 2.0, -DEPTH * 0.5 + 0.2)
	body.add_child(shape)
	add_child(body)


func stock(pose: Transform3D, x: float, span: float, rng: RandomNumberGenerator) -> void:
	var goods := [Color("d8562f"), Color("e4b62d"), Color("5c9a3c"), Color("c8d4d8"), Color("b8433c"), Color("e8dcae"), Color("4f7fb2")]
	block(pose, Vector3(x, 0.78, -0.25), Vector3(span, 0.8, 0.5), Color("7a5a3c"))
	# The back wall and tube light glow after dark.
	for panel: Rect2 in [Rect2(-span * 0.5, 1.4, span, 1.3), Rect2(-0.6, 2.66, 1.2, 0.07)]:
		var z := -0.6 if panel.size.y > 1.0 else -0.3
		var corners: Array[Vector3] = [Vector3(panel.position.x, panel.position.y, z), Vector3(panel.position.x, panel.end.y, z), Vector3(panel.end.x, panel.end.y, z), Vector3(panel.end.x, panel.position.y, z)]
		for corner: int in [0, 1, 2, 0, 2, 3]:
			lit.set_normal(pose.basis.z)
			lit.add_vertex(pose * (corners[corner] + Vector3(x, 0, 0)))
	var pieces := int(span / 0.42)
	for k in pieces:
		var at := x - span * 0.5 + (k + 0.5) * span / pieces
		block(pose, Vector3(at, 1.27, -0.25), Vector3(0.34, 0.2, 0.42), goods[rng.randi() % goods.size()])
		for shelf in 2:
			block(pose, Vector3(at, 1.85 + shelf * 0.42, -0.57), Vector3(0.32, 0.26, 0.08), goods[rng.randi() % goods.size()])
	# Banana bunches hang from the awning.
	if rng.randf() < 0.5:
		block(pose, Vector3(x + span * 0.32, 2.2, 0.35), Vector3(0.24, 0.55, 0.24), Color("d9c23a"))


func finish(world: Node3D, glow: Material) -> void:
	if count == 0:
		return
	var plaster: StandardMaterial3D = world.paint(Color(1.55, 1.52, 1.48))
	plaster.vertex_color_use_as_albedo = true
	plaster.vertex_color_is_srgb = true
	plaster.albedo_texture = preload("res://assets/environment/first_pickup/concrete_floor_02_diff_1k.jpg")
	plaster.uv1_triplanar = true
	plaster.uv1_world_triplanar = true
	plaster.uv1_scale = Vector3.ONE * 0.4
	mesh.set_material(plaster)
	var part := MeshInstance3D.new()
	part.name = "Fronts"
	part.mesh = mesh.commit()
	add_child(part)
	lit.set_material(glow)
	var lamps := MeshInstance3D.new()
	lamps.name = "Lights"
	lamps.mesh = lit.commit()
	lamps.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(lamps)


func block(pose: Transform3D, centre: Vector3, size: Vector3, color: Color) -> void:
	var half := size * 0.5
	for axis in 3:
		for side: float in [-1.0, 1.0]:
			var normal := Vector3.ZERO
			normal[axis] = side
			var u := Vector3.ZERO
			u[(axis + 1) % 3] = half[(axis + 1) % 3]
			var v := Vector3.ZERO
			v[(axis + 2) % 3] = half[(axis + 2) % 3] * side
			var middle := centre + normal * half[axis]
			face(pose, [middle - u - v, middle - u + v, middle + u + v, middle + u - v], normal, color)


func face(pose: Transform3D, corners: Array[Vector3], normal: Vector3, color: Color) -> void:
	for k: int in [0, 1, 2, 0, 2, 3]:
		mesh.set_normal(pose.basis * normal)
		mesh.set_color(color)
		mesh.add_vertex(pose * corners[k])


# A thin roof sheet between two (height, z) edges.
func slope(pose: Transform3D, width: float, high: Vector2, low: Vector2, color: Color) -> void:
	var x := Vector3(width * 0.5, 0, 0)
	var a := Vector3(0, high.x, high.y)
	var b := Vector3(0, low.x, low.y)
	var normal := Vector3.RIGHT.cross(a - b).normalized()
	if normal.y < 0.0:
		normal = -normal
	face(pose, [a - x, a + x, b + x, b - x], normal, color)
	var ribs := int(width / 0.45)
	for k in ribs:
		var at := Vector3(-width * 0.5 + (k + 0.5) * width / ribs, 0, 0)
		var r := Vector3(0.05, 0, 0)
		face(pose, [a + at - r + normal * 0.03, a + at + r + normal * 0.03, b + at + r + normal * 0.03, b + at - r + normal * 0.03], normal, color.darkened(0.22))


func gable(pose: Transform3D, x: float, color: Color) -> void:
	var corners: Array[Vector3] = [Vector3(x, 3.6, -0.4), Vector3(x, 5.0, -DEPTH * 0.5 - 0.3), Vector3(x, 3.6, -DEPTH - 0.1)]
	for corner in corners:
		mesh.set_normal(pose.basis * Vector3(signf(x), 0, 0))
		mesh.set_color(color)
		mesh.add_vertex(pose * corner)
