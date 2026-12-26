extends Control

# Speed in figures inside an arc of engine revs, with the gear and a line of
# petrol below. A round soft shadow keeps it readable on any road.
const Style := preload("res://scenes/career/style.gd")
const REACH := 74.0
const FROM := deg_to_rad(140.0)
const SWEEP := deg_to_rad(260.0)

var car: Node
var shade: GradientTexture2D
var revs := 0.0


func _init() -> void:
	custom_minimum_size = Vector2(190, 186)
	mouse_filter = MOUSE_FILTER_IGNORE
	texture_filter = TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	shade = GradientTexture2D.new()
	shade.width = 128
	shade.height = 128
	shade.fill = GradientTexture2D.FILL_RADIAL
	shade.fill_from = Vector2(0.5, 0.5)
	shade.fill_to = Vector2(1.0, 0.5)
	shade.gradient = Gradient.new()
	# Fully clear before the picture's edge, so no box can show.
	shade.gradient.offsets = PackedFloat32Array([0.0, 0.55, 0.96])
	shade.gradient.colors = PackedColorArray([Color(Style.DARK, 0.5), Color(Style.DARK, 0.3), Color(Style.DARK, 0.0)])


func _process(delta: float) -> void:
	if is_visible_in_tree():
		revs = lerpf(revs, clampf(inverse_lerp(car.idle_rpm * 0.6, car.red_rpm * 1.08, car.shown_rpm()), 0.0, 1.0), 1.0 - exp(-14.0 * delta))
		queue_redraw()


func _draw() -> void:
	var middle := Vector2(size.x * 0.5, 86.0)
	draw_texture_rect(shade, Rect2(middle - Vector2.ONE * 132.0, Vector2.ONE * 264.0), false)
	draw_arc(middle, REACH, FROM, FROM + SWEEP, 56, Color(Style.WHITE, 0.24), 5.0, true)
	var hot := revs > 0.86
	draw_arc(middle, REACH, FROM, FROM + SWEEP * maxf(revs, 0.01), 56, Style.AMBER if hot else Style.WHITE, 5.0, true)
	write("%.0f" % (car.linear_velocity.length() * 3.6), middle + Vector2(0, 19), 62, Style.WHITE, 700, 80)
	write("km/h", middle + Vector2(0, 42), 18, Color(Style.WHITE, 0.8), 500)
	write("R" if car.reversing else str(car.gear), middle + Vector2(0, 74), 25, Style.AMBER, 650)
	if car.fuel == INF:
		return
	var full: float = preload("res://scenes/career/cars.gd").LIST[car.get_meta(&"choice").id].tank
	var share := clampf(car.fuel / full, 0.0, 1.0)
	var low := share < 0.12
	var line := Rect2(middle.x - 42.0, middle.y + 86.0, 98.0, 4.0)
	var tone := Style.WARN if low else Style.WHITE
	draw_texture_rect(Style.icon("gas-pump-fill"), Rect2(line.position + Vector2(-32, -12), Vector2(26, 26)), false, tone)
	draw_rect(line, Color(Style.WHITE, 0.24))
	draw_rect(Rect2(line.position, Vector2(line.size.x * share, line.size.y)), tone)


func write(words: String, at: Vector2, height: int, color: Color, weight: int, width := 100) -> void:
	var font := Style.font(weight, width)
	var wide := font.get_string_size(words, HORIZONTAL_ALIGNMENT_LEFT, -1, height).x
	draw_string(font, at - Vector2(wide * 0.5, 0), words, HORIZONTAL_ALIGNMENT_LEFT, -1, height, color)
