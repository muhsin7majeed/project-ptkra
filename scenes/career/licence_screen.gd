extends Control

# The driving licence, filled in once at the start of a career: a face, a name and
# a signature.
signal signed(driver: String, face: int)

const Style := preload("res://scenes/career/style.gd")
const FACES := 12
const LONGEST := 24
const PAPER := Color("efe6cf")
const INK := Color("22302c")

var name_box := LineEdit.new()
var sign := Button.new()
var photo := TextureRect.new()
var face := 0
var picks: Array[Button] = []


func _ready() -> void:
	name = "Licence"
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	Style.shade(self, Vector2.ZERO, Vector2.RIGHT, 0.9, 0.85)
	Style.shade(self, Vector2.DOWN, Vector2.ZERO, 0.6, 0.4)
	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation", 0)
	Style.place(column, Rect2(0, 0, 0, 0), Rect2(60, 62, 560, 0))
	add_child(column)
	column.add_child(Style.text("RTO Alappuzha", 25, Style.AMBER, 600, 80))
	column.add_child(Style.text("Your licence", 78, Style.WHITE, 700, 75))
	column.add_child(Style.text("Pick a photo, write your name and sign.", 22, Style.SOFT, 400))
	Style.space(column, 24)
	var grid := GridContainer.new()
	grid.columns = 6
	grid.add_theme_constant_override("h_separation", 12)
	grid.add_theme_constant_override("v_separation", 12)
	column.add_child(grid)
	for i in FACES:
		var pick := Style.portrait_button("driver_%02d" % (i + 1), 82.0)
		pick.pressed.connect(choose.bind(i))
		grid.add_child(pick)
		picks.append(pick)
	build_card()
	sign.text = "Sign the licence"
	Style.dress(sign, true)
	sign.pressed.connect(submit)
	sign.anchor_left = 1.0
	sign.anchor_right = 1.0
	sign.anchor_top = 1.0
	sign.anchor_bottom = 1.0
	sign.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	sign.grow_vertical = Control.GROW_DIRECTION_BEGIN
	sign.offset_right = -56.0
	sign.offset_bottom = -38.0
	add_child(sign)
	choose(0)
	refresh()
	name_box.grab_focus.call_deferred()


# The card itself is paper, as it is in a driver's wallet.
func build_card() -> void:
	var card := PanelContainer.new()
	card.add_theme_stylebox_override("panel", Style.box(PAPER, 26.0, 20.0, 12))
	card.anchor_left = 1.0
	card.anchor_right = 1.0
	card.offset_left = -606.0
	card.offset_right = -56.0
	card.offset_top = 84.0
	add_child(card)
	var inside := VBoxContainer.new()
	inside.add_theme_constant_override("separation", 10)
	card.add_child(inside)
	var head := HBoxContainer.new()
	inside.add_child(head)
	var title := Style.text("KERALA", 26, Color("1f6b3c"), 750, 90)
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	head.add_child(title)
	head.add_child(Style.text("DRIVING LICENCE", 21, INK, 600, 80))
	var rule := ColorRect.new()
	rule.color = Color("1f6b3c")
	rule.custom_minimum_size.y = 3.0
	inside.add_child(rule)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 24)
	inside.add_child(row)
	var frame := PanelContainer.new()
	frame.add_theme_stylebox_override("panel", Style.box(Color("c4d3cf"), 0.0, 0.0, 6))
	frame.custom_minimum_size = Vector2(176, 206)
	frame.clip_children = CanvasItem.CLIP_CHILDREN_AND_DRAW
	photo.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	photo.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	frame.add_child(photo)
	row.add_child(frame)
	var facts := VBoxContainer.new()
	facts.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	facts.add_theme_constant_override("separation", 0)
	row.add_child(facts)
	facts.add_child(Style.text("Name", 17, Color(INK, 0.65), 450))
	name_box.placeholder_text = "Type your name"
	name_box.max_length = LONGEST
	name_box.add_theme_font_override("font", Style.font(650))
	name_box.add_theme_font_size_override("font_size", 28)
	for state in ["font_color", "caret_color", "font_selected_color"]:
		name_box.add_theme_color_override(state, INK)
	name_box.add_theme_color_override("font_placeholder_color", Color(INK, 0.4))
	name_box.add_theme_color_override("selection_color", Color(Style.AMBER, 0.6))
	for state in ["normal", "focus"]:
		var line := Style.box(Color(1, 1, 1, 0.45), 10.0, 5.0, 4)
		line.border_width_bottom = 3
		line.border_color = Style.AMBER.darkened(0.12) if state == "focus" else Color(INK, 0.35)
		name_box.add_theme_stylebox_override(state, line)
	name_box.text_changed.connect(func(_text: String) -> void: refresh())
	name_box.text_submitted.connect(func(_text: String) -> void: submit())
	facts.add_child(name_box)
	Style.space(facts, 10)
	for pair: Array in [["May drive", "Taxi and light vehicles"], ["Office", "Alappuzha, KL 04"]]:
		facts.add_child(Style.text(pair[0], 17, Color(INK, 0.65), 450))
		facts.add_child(Style.text(pair[1], 23, INK, 600))


func choose(which: int) -> void:
	face = posmod(which, FACES)
	photo.texture = Style.portrait("driver_%02d" % (face + 1))
	for i in picks.size():
		Style.mark(picks[i], i == face)


func refresh() -> void:
	sign.disabled = name_box.text.strip_edges().is_empty()


func submit() -> void:
	var driver := name_box.text.strip_edges()
	if not driver.is_empty():
		signed.emit(driver, face)


# A phone's keyboard covers half the screen, so lift the name above it.
func _process(_delta: float) -> void:
	var window := get_window()
	var covered := DisplayServer.virtual_keyboard_get_height() * get_viewport_rect().size.y / maxf(1.0, window.size.y) if DisplayServer.has_feature(DisplayServer.FEATURE_VIRTUAL_KEYBOARD) else 0.0
	var foot := name_box.get_global_rect().end.y - position.y + 14.0
	position.y = minf(0.0, get_viewport_rect().size.y - covered - foot) if covered > 0.0 else 0.0
