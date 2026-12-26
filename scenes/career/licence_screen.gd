extends Control

# The driving licence, filled in once at the start of a career.
signal signed(driver: String, colour: int)

const Hud := preload("res://scenes/career/driving_hud.gd")
const TONES: Array[Color] = [Color("6fa3b8"), Color("b8906f"), Color("7fae7a"), Color("a786b5"), Color("c2a94f")]
const LONGEST := 24

var name_box := LineEdit.new()
var sign := Button.new()
var photo := PanelContainer.new()
var initials: Label = Hud.label(64, Color("f7f4ea"))
var tone := 0
var middle: CenterContainer


func _ready() -> void:
	name = "Licence"
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var shade := ColorRect.new()
	shade.color = Color(0.03, 0.06, 0.07, 0.55)
	shade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(shade)
	middle = CenterContainer.new()
	middle.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(middle)
	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation", 18)
	middle.add_child(column)
	var card := PanelContainer.new()
	card.custom_minimum_size = Vector2(720, 0)
	card.add_theme_stylebox_override("panel", Hud.panel_style(Color("e9e2c8"), 26.0))
	column.add_child(card)
	var inside := VBoxContainer.new()
	inside.add_theme_constant_override("separation", 14)
	card.add_child(inside)
	var head: Label = Hud.label(24, Color("24433c"))
	head.text = "KERALA  ·  DRIVING LICENCE"
	inside.add_child(head)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 26)
	inside.add_child(row)
	photo.custom_minimum_size = Vector2(150, 180)
	initials.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	initials.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	photo.add_child(initials)
	var left := VBoxContainer.new()
	left.add_theme_constant_override("separation", 8)
	left.add_child(photo)
	var change := Button.new()
	change.text = "Change photo colour"
	change.pressed.connect(func() -> void: show_tone(tone + 1))
	left.add_child(change)
	row.add_child(left)
	var facts := VBoxContainer.new()
	facts.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	facts.add_theme_constant_override("separation", 9)
	row.add_child(facts)
	fact(facts, "Name")
	name_box.placeholder_text = "Type your name"
	name_box.max_length = LONGEST
	name_box.custom_minimum_size.y = 48.0
	name_box.add_theme_font_size_override("font_size", 24)
	name_box.text_changed.connect(func(_text: String) -> void: refresh())
	name_box.text_submitted.connect(func(_text: String) -> void: submit())
	facts.add_child(name_box)
	fact(facts, "Vehicle class", "LMV  ·  Transport")
	fact(facts, "Issued at", "RTO Alappuzha  ·  KL 04")
	sign.text = "Sign the licence"
	sign.custom_minimum_size.y = 52.0
	sign.add_theme_font_size_override("font_size", 21)
	sign.pressed.connect(submit)
	column.add_child(sign)
	show_tone(0)
	refresh()
	name_box.grab_focus.call_deferred()


func fact(column: VBoxContainer, title: String, value := "") -> void:
	var small: Label = Hud.label(14, Color("6b7262"))
	small.text = title
	column.add_child(small)
	if value:
		var line: Label = Hud.label(20, Color("1f2a26"))
		line.text = value
		column.add_child(line)


func show_tone(index: int) -> void:
	tone = posmod(index, TONES.size())
	photo.add_theme_stylebox_override("panel", Hud.panel_style(TONES[tone], 6.0))


func refresh() -> void:
	var words := name_box.text.strip_edges().split(" ", false)
	initials.text = "?" if words.is_empty() else words[0].left(1).to_upper() + (words[-1].left(1).to_upper() if words.size() > 1 else "")
	sign.disabled = words.is_empty()


func submit() -> void:
	var driver := name_box.text.strip_edges()
	if not driver.is_empty():
		signed.emit(driver, tone)


# A phone's keyboard covers half the screen, so lift the name above it.
func _process(_delta: float) -> void:
	var window := get_window()
	var covered := DisplayServer.virtual_keyboard_get_height() * get_viewport_rect().size.y / maxf(1.0, window.size.y) if DisplayServer.has_feature(DisplayServer.FEATURE_VIRTUAL_KEYBOARD) else 0.0
	var foot := name_box.get_global_rect().end.y - middle.position.y + 14.0
	middle.position.y = minf(0.0, get_viewport_rect().size.y - covered - foot) if covered > 0.0 else 0.0
