extends PanelContainer

# A slider for every kind of sound but music, used while the game goes on. Only in
# development builds, see Mix.has_desk(). "Copy numbers"
# puts the changes on the clipboard, to be sent to whoever sets the levels.
const Style := preload("res://scenes/career/style.gd")
const Mix := preload("res://scenes/career/sound_mix.gd")

var rows := {}
var told: Label = Style.text("", 17, Style.AMBER, 500)


func _ready() -> void:
	name = "SoundDesk"
	process_mode = Node.PROCESS_MODE_ALWAYS
	add_theme_stylebox_override("panel", Style.box(Color(Style.DARK, 0.86), 18.0, 12.0, 6))
	Style.place(self, Rect2(0, 0, 0, 1), Rect2(14, 14, 520, -28))
	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation", 6)
	add_child(column)
	column.add_child(Style.text("Sound desk", 34, Style.WHITE, 700, 80))
	var hint := Style.text("Drive around and set each sound by ear. Solo plays one alone. “Reset all” brings back the game’s own levels.", 17, Style.SOFT, 400)
	hint.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	column.add_child(hint)
	var scroll := ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	column.add_child(scroll)
	var list := VBoxContainer.new()
	list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	list.add_theme_constant_override("separation", 0)
	scroll.add_child(list)
	for kind: String in Mix.LEVELS:
		list.add_child(row(kind))
	told.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	column.add_child(told)
	var foot := HBoxContainer.new()
	foot.add_theme_constant_override("separation", 8)
	column.add_child(foot)
	for pair: Array in [["Copy numbers", copy], ["Reset all", reset], ["Close", close]]:
		var button := Style.button(foot, pair[0], pair[1], pair[0] == "Copy numbers", 19)
		button.focus_mode = Control.FOCUS_NONE
	hide()


func row(kind: String) -> HBoxContainer:
	var line := HBoxContainer.new()
	line.custom_minimum_size.y = 36.0
	line.add_theme_constant_override("separation", 10)
	var label := Style.text(kind.capitalize(), 18, Style.WHITE, 450)
	label.custom_minimum_size.x = 140.0
	line.add_child(label)
	var slider := HSlider.new()
	Style.dress_slider(slider)
	slider.min_value = Mix.LOWEST
	slider.max_value = Mix.HIGHEST
	slider.step = 1.0
	slider.value = Mix.at_rest(kind)
	slider.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	slider.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	# The arrow keys belong to the car.
	slider.focus_mode = Control.FOCUS_NONE
	line.add_child(slider)
	var figure := Style.text("", 18, Style.AMBER, 600)
	figure.custom_minimum_size.x = 44.0
	figure.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	line.add_child(figure)
	var alone := Button.new()
	alone.text = "Solo"
	alone.toggle_mode = true
	alone.focus_mode = Control.FOCUS_NONE
	alone.set_meta(&"silent", true)
	Style.segment(alone, false)
	alone.add_theme_font_size_override("font_size", 15)
	line.add_child(alone)
	slider.value_changed.connect(func(value: float) -> void:
		Mix.put(kind, value)
		figure.text = "%+d" % value)
	alone.toggled.connect(func(on: bool) -> void:
		Mix.solo = kind if on else ""
		for each: String in rows:
			rows[each][2].set_pressed_no_signal(each == Mix.solo)
			Style.segment(rows[each][2], each == Mix.solo)
			rows[each][2].add_theme_font_size_override("font_size", 15))
	figure.text = "%+d" % slider.value
	rows[kind] = [slider, figure, alone]
	return line


func copy() -> void:
	DisplayServer.clipboard_set(Mix.numbers())
	print(Mix.numbers())
	told.text = "Copied. " + Mix.numbers()


func reset() -> void:
	Mix.clear()
	for kind: String in rows:
		rows[kind][0].set_value_no_signal(Mix.LEVELS[kind])
		rows[kind][1].text = "%+d" % Mix.LEVELS[kind]
	told.text = "Back to the game’s own levels."


func close() -> void:
	Mix.solo = ""
	for kind: String in rows:
		rows[kind][2].set_pressed_no_signal(false)
		Style.segment(rows[kind][2], false)
	hide()


func _exit_tree() -> void:
	Mix.solo = ""
