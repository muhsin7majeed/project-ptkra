extends RefCounted

# The look of every screen, chosen by the owner as "Open road": the game's own
# world stays in view, with plain light text on a side that fades to dark. Amber
# marks the one thing to do next. No boxes where text alone will do.
const WHITE := Color("fbf6ec")
const SOFT := Color(0.984, 0.965, 0.925, 0.7)
const FAINT := Color(0.984, 0.965, 0.925, 0.16)
const AMBER := Color("ffc046")
const DARK := Color(0.05, 0.05, 0.09)
const GLASS := Color(0.05, 0.05, 0.09, 0.5)
const COAL := Color("1d1a14")
const WARN := Color("ff8a66")
const FONT := preload("res://assets/fonts/anek/AnekMalayalam.ttf")
const ICONS := "res://assets/ui/icons/%s.svg"
const FADE := preload("res://scenes/career/fade.gdshader")

static var cuts := {}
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
	label.add_theme_color_override("font_shadow_color", Color(DARK, 0.55))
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
			tone = color.lightened(0.18) if next else Color(0.2, 0.19, 0.22, 0.75)
		elif state == "pressed":
			tone = color.darkened(0.15) if next else Color(0.3, 0.28, 0.3, 0.8)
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
