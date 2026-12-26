extends Node3D

# A street of sourced shops with our own name boards.
const FOLDER := "res://assets/environment/shops/"
# File, scale, turn that brings the front to +Z, then the board: middle height,
# size and how far it stands in front of the model, in metres after scaling.
const MODELS := [
	{"file": "old_store", "scale": 0.86, "turn": 0.0, "width": 7.4, "board": Vector3(6.7, 1.35, 0.0), "at": 2.86},
	{"file": "asian_shop", "scale": 1.5, "turn": 0.0, "width": 4.7, "board": Vector3(4.4, 1.0, 0.0), "at": 3.88},
	{"file": "shutter_shop", "scale": 0.8, "turn": -PI * 0.5, "width": 5.2, "board": Vector3(4.5, 1.7, 0.0), "at": 5.1},
	{"file": "shop_house", "scale": 0.82, "turn": 0.0, "width": 6.0, "board": Vector3(4.9, 0.85, 0.0), "at": 3.05},
]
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
const BOARDS := [Color("a3262a"), Color("1f5fa8"), Color("23713f"), Color("b9780e"), Color("6b2b7a"), Color("0f7f86")]
const TINTS := [Color.WHITE, Color("f3e3c0"), Color("d5e4ea"), Color("f0cdb8"), Color("d9e6cc")]

var deck: Array = []
var count := 0
var lots: Array[Transform3D] = []
var last := -1
static var paints := {}


# Which model comes next, never the same twice running.
func choose(rng: RandomNumberGenerator) -> int:
	# The shuttered shop is the most detailed, so it appears less often.
	var pool := [0, 0, 1, 1, 2, 3, 3].filter(func(i: int) -> bool: return i != last)
	return pool[rng.randi() % pool.size()]


# The front faces +Z at z = 0; the building runs back from there.
func add_shop(pose: Transform3D, kind: int, rng: RandomNumberGenerator, board_paints: Array[StandardMaterial3D]) -> void:
	count += 1
	last = kind
	lots.append(pose)
	var info: Dictionary = MODELS[kind]
	var lot := Node3D.new()
	lot.transform = pose
	add_child(lot)
	var model := (load(FOLDER + info.file + ".glb") as PackedScene).instantiate() as Node3D
	lot.add_child(model)
	model.rotation.y = info.turn
	model.scale = Vector3.ONE * float(info.scale)
	var bounds := AABB()
	var first := true
	var tint: Color = TINTS[rng.randi() % TINTS.size()]
	for part: MeshInstance3D in model.find_children("*", "MeshInstance3D", true, false):
		var chain := part.transform
		var node := part.get_parent()
		while node != lot:
			chain = node.transform * chain
			node = node.get_parent()
		var box := chain * part.get_aabb()
		bounds = box if first else bounds.merge(box)
		first = false
		part.visibility_range_end = 230.0
		if kind != 3:
			part.material_override = tinted(part.get_active_material(0), tint)
	var middle := bounds.get_center()
	model.position -= Vector3(middle.x, bounds.position.y, bounds.end.z)
	hang_board(lot, info, rng, board_paints)
	var body := StaticBody3D.new()
	var shape := CollisionShape3D.new()
	var solid := BoxShape3D.new()
	solid.size = Vector3(bounds.size.x, bounds.size.y, maxf(1.2, bounds.size.z))
	shape.shape = solid
	shape.position = Vector3(0, bounds.size.y * 0.5, -solid.size.z * 0.5)
	body.add_child(shape)
	lot.add_child(body)


static func tinted(source: Material, tint: Color) -> Material:
	var key := [source, tint]
	if not paints.has(key):
		var paint := source.duplicate() as BaseMaterial3D
		paint.albedo_color *= tint
		paint.metallic = 0.0
		paint.roughness = maxf(paint.roughness, 0.7)
		paints[key] = paint
	return paints[key]


func hang_board(lot: Node3D, info: Dictionary, rng: RandomNumberGenerator, board_paints: Array[StandardMaterial3D]) -> void:
	var size: Vector3 = info.board
	var panel := MeshInstance3D.new()
	var quad := QuadMesh.new()
	quad.size = Vector2(size.x, size.y)
	panel.mesh = quad
	panel.material_override = board_paints[rng.randi() % board_paints.size()]
	panel.position = Vector3(0, info.at, 0.06)
	panel.visibility_range_end = 230.0
	lot.add_child(panel)
	# Deal from a shuffled deck so a name never repeats within a street.
	if deck.is_empty():
		deck = NAMES.duplicate()
		for k in range(deck.size() - 1, 0, -1):
			var other := rng.randi() % (k + 1)
			var held: Variant = deck[k]
			deck[k] = deck[other]
			deck[other] = held
	var words: Array = deck.pop_back()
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
	text.pixel_size = minf(size.y / 170.0, (size.x - 0.35) / widest)
	text.visibility_range_end = 85.0
	text.position = Vector3(0, info.at, 0.09)
	lot.add_child(text)
