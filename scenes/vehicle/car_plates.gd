extends Node3D

# Number plates and the taxi roof sign. Taxis carry black letters on yellow;
# a new car has a plain white board until it is registered.
const YELLOW := Color("f2b90f")
const WHITE := Color("eeeeea")
const FONT := preload("res://assets/fonts/NotoSansMalayalam-Bold.ttf")
const SIGN := preload("res://assets/vehicles/cars/taxi_sign.glb")

var parts: Dictionary
var roof := 1.45
var front := 2.4
var boards: Array[MeshInstance3D] = []
var letters: Array[Label3D] = []
var panel: StandardMaterial3D
var sign: Node3D
var paint := StandardMaterial3D.new()


func _ready() -> void:
	var car := get_parent() as Node3D
	var choice: Dictionary = car.get_meta(&"choice", {})
	paint.roughness = 0.6
	for place: Array in [["plate_front", 1.0], ["plate_rear", -1.0]]:
		var box := AABB(Vector3(-0.15, 0.36, front - 0.03), Vector3(0.3, 0.15, 0.02))
		if parts.has(place[0]):
			var old: MeshInstance3D = parts[place[0]]
			box = car.global_transform.affine_inverse() * old.global_transform * old.get_aabb()
			old.hide()
		var board := MeshInstance3D.new()
		var sheet := BoxMesh.new()
		sheet.size = Vector3(0.36, 0.17, 0.012)
		board.mesh = sheet
		board.material_override = paint
		add_child(board)
		board.position = box.get_center() + Vector3(0, 0, place[1] * (box.size.z * 0.5 + 0.004))
		board.rotation.y = 0.0 if place[1] > 0.0 else PI
		var text := Label3D.new()
		text.font = FONT
		text.font_size = 64
		text.pixel_size = 0.00098
		text.line_spacing = -22.0
		text.outline_size = 0
		text.modulate = Color("111111")
		text.position.z = 0.008
		text.visibility_range_end = 40.0
		board.add_child(text)
		boards.append(board)
		letters.append(text)
	build_sign()
	show_plate(choice.get("plate", ""), choice.get("registered", false))


func build_sign() -> void:
	sign = SIGN.instantiate() as Node3D
	add_child(sign)
	# The windscreen end of the roof is lower than its crown.
	sign.position = Vector3(0, roof - 0.03, -0.1)
	sign.rotation.y = -PI * 0.5
	sign.scale = Vector3.ONE * 1.25
	panel = StandardMaterial3D.new()
	panel.albedo_color = Color("f4e6b4")
	panel.emission = Color("ffd257")
	panel.emission_energy_multiplier = 0.0
	panel.emission_enabled = true
	for side: float in [1.0, -1.0]:
		var glass := MeshInstance3D.new()
		var pane := BoxMesh.new()
		pane.size = Vector3(0.36, 0.085, 0.01)
		glass.mesh = pane
		glass.material_override = panel
		add_child(glass)
		glass.position = sign.position + Vector3(0, 0.062, side * 0.052)
		glass.rotation.y = 0.0 if side > 0.0 else PI
		var word := Label3D.new()
		word.font = FONT
		word.text = "TAXI"
		word.font_size = 64
		word.pixel_size = 0.0014
		word.outline_size = 0
		word.modulate = Color("16181a")
		word.position.z = 0.007
		word.visibility_range_end = 70.0
		glass.add_child(word)


func show_plate(number: String, registered: bool) -> void:
	paint.albedo_color = YELLOW if registered else WHITE
	for text in letters:
		text.text = number.replace("|", "\n") if registered and number else "NEW\nCAR"
		text.modulate = Color("111111") if registered else Color("b3231b")
		# Long numbers shrink to stay on the plate.
		var wide := FONT.get_multiline_string_size(text.text, HORIZONTAL_ALIGNMENT_CENTER, -1, text.font_size).x
		text.pixel_size = minf(0.00098, 0.325 / maxf(wide, 1.0))
	for child in get_children():
		if not boards.has(child as MeshInstance3D):
			child.visible = registered


# Lit when the taxi is free, like the real ones.
func set_free(free: bool, dark: bool) -> void:
	panel.emission_energy_multiplier = (1.6 if dark else 0.7) if free else 0.0


# KL-04 is Alappuzha. Shown on two lines.
static func new_number(rng: RandomNumberGenerator) -> String:
	const SAFE := "ABCDEFGHJKLMNPRSTUVWXYZ"
	return "KL 04|%s%s %04d" % [SAFE[rng.randi() % SAFE.length()], SAFE[rng.randi() % SAFE.length()], rng.randi_range(100, 9999)]
