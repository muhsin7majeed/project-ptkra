extends CanvasLayer

# Covers the screen while the world is built a step at a time, so the window
# keeps answering and the player can see how far along it is.
const Hud := preload("res://scenes/career/driving_hud.gd")
const TIPS := [
	"Click the small map, or press M, to see every request.",
	"A ride without knocks earns a tip.",
	"Nights and rain pay more.",
	"Loans have no interest and no deadline.",
	"Press C to sit in the driver's seat.",
	"Press R if you get stuck. It puts you back on the nearest road.",
]

var step: Label = Hud.label(17, Hud.INK)
var bar := ProgressBar.new()


func _init() -> void:
	layer = 60
	var back := TextureRect.new()
	back.texture = preload("res://assets/title/coast.jpg")
	back.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	back.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	back.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(back)
	# Dark only at the bottom, behind the words.
	var shade := TextureRect.new()
	var ramp := GradientTexture2D.new()
	ramp.gradient = Gradient.new()
	ramp.gradient.offsets = PackedFloat32Array([0.55, 0.85])
	ramp.gradient.colors = PackedColorArray([Color(0.03, 0.07, 0.07, 0.0), Color(0.03, 0.07, 0.07, 0.82)])
	ramp.fill_to = Vector2(0, 1)
	shade.texture = ramp
	shade.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	shade.set_anchors_preset(Control.PRESET_FULL_RECT)
	back.add_child(shade)
	var box := VBoxContainer.new()
	box.anchor_left = 0.08
	box.anchor_right = 0.92
	box.anchor_top = 0.8
	box.anchor_bottom = 0.95
	box.add_theme_constant_override("separation", 12)
	shade.add_child(box)
	box.add_child(step)
	bar.show_percentage = false
	bar.max_value = 1.0
	bar.custom_minimum_size.y = 10.0
	bar.add_theme_stylebox_override("background", Hud.panel_style(Color("2c3a3a"), 0.0))
	bar.add_theme_stylebox_override("fill", Hud.panel_style(Color("f0b722"), 0.0))
	box.add_child(bar)
	var tip: Label = Hud.label(16, Hud.SOFT)
	tip.text = TIPS.pick_random()
	box.add_child(tip)


func show_step(text: String, share: float) -> void:
	step.text = text
	bar.value = maxf(bar.value, share)


# Fades to the world behind it.
func leave() -> void:
	if DisplayServer.get_name() == "headless":
		queue_free()
		return
	var tween := create_tween()
	tween.tween_property(get_child(0), "modulate:a", 0.0, 0.6)
	tween.tween_callback(queue_free)
