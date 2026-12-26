extends RefCounted

# The look of every screen, taken from the logo: a coast at sunset, painted shop
# boards and taxi yellow. Sizes suit a phone held in two hands.
const NIGHT := Color("16303f")
const SEA := Color("2f8f8b")
const CORAL := Color("f2735c")
const PEACH := Color("fbc08a")
const CREAM := Color("fff4dc")
const TAXI := Color("ffc52e")
const INK := Color("1b2a33")
const QUIET := Color("6d7f85")
const ICONS := "res://assets/ui/icons/%s.svg"
const FONT := preload("res://assets/fonts/baloo/BalooChettan2.ttf")

static var weights := {}


static func font(weight := 600) -> Font:
	if not weights.has(weight):
		var face := FontVariation.new()
		face.base_font = FONT
		face.variation_opentype = {TextServerManager.get_primary_interface().name_to_tag("wght"): weight}
		# The letters sit in a tall box; trim it so lines stack neatly.
		face.spacing_top = -3
		face.spacing_bottom = -3
		weights[weight] = face
	return weights[weight]


static func text(words: String, size: int, color := INK, weight := 600) -> Label:
	var label := Label.new()
	label.text = words
	label.add_theme_font_override("font", font(weight))
	label.add_theme_font_size_override("font_size", size)
	label.add_theme_color_override("font_color", color)
	# Malayalam letters need room above and below; plain lines sit closer.
	label.add_theme_constant_override("line_spacing", -6)
	return label


static func icon(name: String, size: float, color := INK) -> TextureRect:
	var picture := TextureRect.new()
	picture.texture = load(ICONS % name)
	picture.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	picture.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	picture.custom_minimum_size = Vector2.ONE * size
	picture.modulate = color
	picture.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return picture


static func card(color: Color, radius := 22, padding := 18.0) -> StyleBoxFlat:
	var box := StyleBoxFlat.new()
	box.bg_color = color
	box.set_corner_radius_all(radius)
	box.set_content_margin_all(padding)
	box.anti_aliasing_size = 1.2
	return box


# A solid button standing on a darker edge, which it sinks onto when pressed.
static func dress(button: Button, color: Color, ink := INK, size := 26, height := 68.0) -> void:
	button.custom_minimum_size.y = height
	button.add_theme_font_override("font", font(700))
	button.add_theme_font_size_override("font_size", size)
	for state in ["font_color", "font_hover_color", "font_pressed_color", "font_focus_color", "icon_normal_color", "icon_hover_color", "icon_pressed_color", "icon_focus_color"]:
		button.add_theme_color_override(state, ink)
	button.add_theme_constant_override("h_separation", 12)
	button.add_theme_constant_override("icon_max_width", int(size * 1.1))
	for state: String in ["normal", "hover", "pressed"]:
		var box := card(color.lightened(0.08) if state == "hover" else color, 20, 0.0)
		box.content_margin_left = 26.0
		box.content_margin_right = 26.0
		box.border_width_bottom = 2 if state == "pressed" else 7
		box.border_color = color.darkened(0.24)
		box.expand_margin_top = -5.0 if state == "pressed" else 0.0
		box.content_margin_bottom = 0.0 if state == "pressed" else 7.0
		button.add_theme_stylebox_override(state, box)
	var ring := card(Color.TRANSPARENT, 24, 0.0)
	ring.set_border_width_all(4)
	ring.border_color = CREAM
	ring.set_expand_margin_all(5.0)
	button.add_theme_stylebox_override("focus", ring)
