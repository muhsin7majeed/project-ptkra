extends RefCounted

# The look of every screen, chosen by the owner as "Open road": the game's own
# world stays in view, with plain light text on a side that fades to dark. Amber
# marks the one thing to do next. No boxes where text alone will do.
const WHITE := Color("fbf6ec")
const SOFT := Color(0.984, 0.965, 0.925, 0.7)
const FAINT := Color(0.984, 0.965, 0.925, 0.16)
const AMBER := Color("ffc046")
const DARK := Color(0.05, 0.05, 0.09)
# Seen on bright road and dark panels alike.
const GLASS := Color(0.17, 0.17, 0.22, 0.66)
const COAL := Color("1d1a14")
const WARN := Color("ff8a66")
const FONT := preload("res://assets/fonts/anek/AnekMalayalam.ttf")
const ICONS := "res://assets/ui/icons/%s.svg"
const FADE := preload("res://scenes/career/fade.gdshader")

static var cuts := {}


# Touch keys and their words belong to phones, key names to everything else.
static func on_phone() -> bool:
	return OS.has_feature("mobile") or OS.has_environment("PTKR_TOUCH")


# A screen part comes in from a little way off instead of blinking into being.
static func arrive(part: Control, from := Vector2(0, 18), seconds := 0.24) -> void:
	if DisplayServer.get_name() == "headless" or not part.is_inside_tree():
		return
	if part.has_meta(&"arriving") and is_instance_valid(part.get_meta(&"arriving")):
		(part.get_meta(&"arriving") as Tween).custom_step(9.0)
	var home := part.position
	part.modulate.a = 0.0
	part.position = home + from
	var tween := part.create_tween().set_parallel().set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	tween.set_pause_mode(Tween.TWEEN_PAUSE_PROCESS)
	tween.tween_property(part, "modulate:a", 1.0, seconds)
	tween.tween_property(part, "position", home, seconds)
	part.set_meta(&"arriving", tween)


static var look: Theme


# Weight 100 to 800; width 75 (narrow) to 125.
static func font(weight := 450, width := 100) -> Font:
	var key := Vector2i(weight, width)
	if not cuts.has(key):
		var names := TextServerManager.get_primary_interface()
		var cut := FontVariation.new()
		cut.base_font = FONT
		cut.variation_opentype = {names.name_to_tag("wght"): weight, names.name_to_tag("wdth"): width}
		cuts[key] = cut
	return cuts[key]


static func text(words: String, size: int, color := WHITE, weight := 450, width := 100) -> Label:
	var label := Label.new()
	label.text = words
	style(label, size, color, weight, width)
	return label


static func style(label: Label, size: int, color := WHITE, weight := 450, width := 100) -> void:
	label.add_theme_font_override("font", font(weight, width))
	label.add_theme_font_size_override("font_size", size)
	label.add_theme_color_override("font_color", color)


# Text straight on the road needs a soft edge to stay readable on bright ground.
static func lift(label: Label) -> Label:
	label.add_theme_color_override("font_shadow_color", Color(DARK, 0.7))
	label.add_theme_constant_override("shadow_offset_x", 0)
	label.add_theme_constant_override("shadow_offset_y", 1)
	label.add_theme_constant_override("shadow_outline_size", clampi(label.get_theme_font_size("font_size") / 6, 3, 8))
	return label


# Shaves the empty room this font keeps above and below its digits, as shares of
# the size, so large figures sit close to what belongs to them.
static func trim(label: Label, above: float, below: float) -> Label:
	var size := label.get_theme_font_size("font_size")
	var cut: FontVariation = label.get_theme_font("font").duplicate()
	cut.spacing_top = -int(size * above)
	cut.spacing_bottom = -int(size * below)
	label.add_theme_font_override("font", cut)
	return label


static func box(color: Color, side := 0.0, up := 0.0, radius := 3) -> StyleBoxFlat:
	var shape := StyleBoxFlat.new()
	shape.bg_color = color
	shape.set_corner_radius_all(radius)
	shape.content_margin_left = side
	shape.content_margin_right = side
	shape.content_margin_top = up
	shape.content_margin_bottom = up
	return shape


# Buttons are quiet glass unless they are the next step.
static func dress(button: Button, next := false, size := 24) -> Button:
	var color := AMBER if next else GLASS
	var ink := COAL if next else WHITE
	button.add_theme_font_override("font", font(700 if next else 600))
	button.add_theme_font_size_override("font_size", size)
	for state in ["font_color", "font_hover_color", "font_pressed_color", "font_focus_color", "font_hover_pressed_color"]:
		button.add_theme_color_override(state, ink)
	button.add_theme_color_override("font_disabled_color", Color(WHITE, 0.4))
	var up := size * 0.52
	for state: String in ["normal", "hover", "pressed", "disabled", "hover_pressed"]:
		var tone := color
		if "hover" in state:
			tone = color.lightened(0.18) if next else Color(0.28, 0.27, 0.32, 0.85)
		elif state == "pressed":
			tone = color.darkened(0.15) if next else Color(0.36, 0.34, 0.38, 0.9)
		elif state == "disabled":
			tone = Color(DARK, 0.35)
		button.add_theme_stylebox_override(state, box(tone, size, up))
	button.add_theme_stylebox_override("focus", ring())
	return button


static func ring() -> StyleBoxFlat:
	var edge := box(Color.TRANSPARENT, 0.0, 0.0, 5)
	edge.draw_center = false
	edge.set_border_width_all(2)
	edge.border_color = WHITE
	edge.set_expand_margin_all(4.0)
	return edge


static func button(parent: Node, words: String, action: Callable, next := false, size := 24) -> Button:
	var result := Button.new()
	result.text = words
	dress(result, next, size)
	if action.is_valid():
		result.pressed.connect(action)
	parent.add_child(result)
	return result


static func icon(name: String) -> Texture2D:
	return load(ICONS % name)


static func line(parent: Node) -> void:
	var rule := ColorRect.new()
	rule.color = FAINT
	rule.custom_minimum_size.y = 1.0
	rule.mouse_filter = Control.MOUSE_FILTER_IGNORE
	parent.add_child(rule)


static func space(parent: Node, tall: float) -> void:
	var gap := Control.new()
	gap.custom_minimum_size.y = tall
	gap.mouse_filter = Control.MOUSE_FILTER_IGNORE
	parent.add_child(gap)


# One fact: its name on the left, its value on the right, a thin line below.
static func fact(parent: Node, name: String, value: String) -> Label:
	var row := HBoxContainer.new()
	row.custom_minimum_size.y = 40.0
	parent.add_child(row)
	var words := text(name, 22, SOFT, 400)
	words.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(words)
	var figure := text(value, 24, WHITE, 600)
	row.add_child(figure)
	line(parent)
	return figure


# Darkens one side of the screen, from an edge inwards.
static func shade(parent: Node, from: Vector2, to: Vector2, strength := 0.85, end := 0.6) -> ColorRect:
	var cover := ColorRect.new()
	var fade := ShaderMaterial.new()
	fade.shader = FADE
	fade.set_shader_parameter("tone", Color(DARK, strength))
	fade.set_shader_parameter("from", from)
	fade.set_shader_parameter("to", to)
	fade.set_shader_parameter("end", end)
	cover.material = fade
	cover.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	cover.mouse_filter = Control.MOUSE_FILTER_IGNORE
	parent.add_child(cover)
	return cover


static func place(node: Control, anchors: Rect2, offsets: Rect2) -> void:
	node.anchor_left = anchors.position.x
	node.anchor_top = anchors.position.y
	node.anchor_right = anchors.end.x
	node.anchor_bottom = anchors.end.y
	node.offset_left = offsets.position.x
	node.offset_top = offsets.position.y
	node.offset_right = offsets.end.x
	node.offset_bottom = offsets.end.y


# A thin slider with an amber part and a large handle for thumbs.
static func dress_slider(slider: Slider) -> void:
	slider.add_theme_stylebox_override("slider", box(Color(WHITE, 0.22), 0.0, 3.0, 3))
	slider.add_theme_stylebox_override("grabber_area", box(AMBER, 0.0, 3.0, 3))
	slider.add_theme_stylebox_override("grabber_area_highlight", box(AMBER, 0.0, 3.0, 3))
	var knob := GradientTexture2D.new()
	knob.width = 30
	knob.height = 30
	knob.fill = GradientTexture2D.FILL_RADIAL
	knob.fill_from = Vector2(0.5, 0.5)
	knob.fill_to = Vector2(1.0, 0.5)
	knob.gradient = Gradient.new()
	knob.gradient.offsets = PackedFloat32Array([0.0, 0.9, 1.0])
	knob.gradient.colors = PackedColorArray([WHITE, WHITE, Color(WHITE, 0.0)])
	for state in ["grabber", "grabber_highlight", "grabber_disabled"]:
		slider.add_theme_icon_override(state, knob)


# --- Faces -----------------------------------------------------------------

static func portrait(id: String) -> Texture2D:
	return load("res://assets/ui/portraits/%s.png" % id)


# A round picture of someone.
static func face(id: String, size: float) -> PanelContainer:
	var frame := PanelContainer.new()
	frame.custom_minimum_size = Vector2.ONE * size
	frame.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	frame.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	frame.mouse_filter = Control.MOUSE_FILTER_IGNORE
	frame.add_theme_stylebox_override("panel", box(Color("8fa7a3"), 0.0, 0.0, int(size * 0.5)))
	frame.clip_children = CanvasItem.CLIP_CHILDREN_AND_DRAW
	var picture := TextureRect.new()
	picture.texture = portrait(id)
	picture.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	picture.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	picture.mouse_filter = Control.MOUSE_FILTER_IGNORE
	frame.add_child(picture)
	return frame


static func portrait_button(id: String, size: float) -> Button:
	var button := Button.new()
	button.custom_minimum_size = Vector2.ONE * size
	var picture := face(id, size - 8.0)
	picture.position = Vector2.ONE * 4.0
	button.add_child(picture)
	mark(button, false)
	return button


# An amber ring around the chosen one.
static func mark(button: Button, chosen: bool) -> void:
	var size := int(button.custom_minimum_size.x * 0.5)
	for state: String in ["normal", "hover", "pressed"]:
		button.add_theme_stylebox_override(state, box(AMBER if chosen else (Color(WHITE, 0.45) if state == "hover" else Color(WHITE, 0.0)), 0.0, 0.0, size))
	var edge := ring()
	edge.set_corner_radius_all(size + 5)
	button.add_theme_stylebox_override("focus", edge)


# --- Settings controls -----------------------------------------------------

# One of a few answers, side by side.
static func segment(button: Button, chosen: bool) -> void:
	dress(button, chosen, 20)
	button.add_theme_font_override("font", font(650 if chosen else 500))
	for state: String in ["normal", "hover", "pressed", "hover_pressed"]:
		var tone := AMBER if chosen else Color(WHITE, 0.14 if state == "hover" else 0.07)
		button.add_theme_stylebox_override(state, box(tone, 16.0, 7.0))


static func dress_switch(toggle: CheckButton) -> void:
	for pair: Array in [["checked", true], ["unchecked", false]]:
		var fill := "#ffc046" if pair[1] else "#fbf6ec"
		var svg := '<svg xmlns="http://www.w3.org/2000/svg" width="68" height="36"><rect x="1" y="1" width="66" height="34" rx="17" fill="%s" fill-opacity="%s"/><circle cx="%d" cy="18" r="13" fill="%s"/></svg>' % [fill, "1" if pair[1] else "0.22", 50 if pair[1] else 18, "#1d1a14" if pair[1] else "#fbf6ec"]
		var picture := Image.new()
		picture.load_svg_from_string(svg, 2.0)
		var made := ImageTexture.create_from_image(picture)
		made.set_size_override(Vector2i(68, 36))
		for state in ["", "_disabled", "_mirrored", "_disabled_mirrored"]:
			toggle.add_theme_icon_override(pair[0] + state, made)
	for state in ["normal", "hover", "pressed", "hover_pressed", "disabled"]:
		toggle.add_theme_stylebox_override(state, StyleBoxEmpty.new())
	var edge := ring()
	toggle.add_theme_stylebox_override("focus", edge)
