extends Control

# Settings, reached from the title and from pause.
signal closed
signal desk_requested # For setting every sound by ear while driving.

const Style := preload("res://scenes/career/style.gd")
const Settings := preload("res://scenes/career/settings.gd")
const PAGES := {
	"Picture": [
		["Graphics", "quality", "choice"],
		["Fullscreen", "fullscreen", "switch"],
		["Wait for the screen (VSync)", "vsync", "switch"],
		["Lightning flashes", "flashes", "switch"],
	],
	"Sound": [
		["Overall volume", "master", "slider"],
		["My car", "vehicles", "slider"],
		["Traffic", "traffic", "slider"],
		["Nature and weather", "world", "slider"],
		["Radio", "music", "slider"],
		["Menus", "menu", "slider"],
		["Menu sounds", "chimes", "chimes"],
	],
	"Driving": [
		["Steer with", "steer", "steer"],
		["Tilt strength", "tilt", "tilt"],
		["Look around speed", "look", "speed"],
		["Camera shake", "shake", "switch"],
	],
}

var tabs := {}
var sheet: Control
var desk := Button.new()
var pages := {}
var controls := {}
var back := Button.new()


func _ready() -> void:
	name = "Settings"
	process_mode = Node.PROCESS_MODE_ALWAYS
	var column := frame(self, "Settings")
	sheet = column
	var bar := HBoxContainer.new()
	bar.add_theme_constant_override("separation", 10)
	column.add_child(bar)
	var group := ButtonGroup.new()
	# Every page keeps the height of the tallest, so nothing jumps.
	var stack := MarginContainer.new()
	stack.custom_minimum_size = Vector2(700, 392)
	column.add_child(stack)
	for title: String in PAGES:
		var tab := Button.new()
		tab.toggle_mode = true
		tab.button_group = group
		tab.text = title
		tab.pressed.connect(turn_to.bind(title))
		bar.add_child(tab)
		tabs[title] = tab
		var list := VBoxContainer.new()
		list.add_theme_constant_override("separation", 3)
		stack.add_child(list)
		pages[title] = list
		for row: Array in PAGES[title]:
			# Wheel and tilt only mean something on a touch screen.
			if row[1] in ["steer", "tilt"] and not touch():
				continue
			# A phone is always full screen.
			if row[1] in ["fullscreen", "vsync"] and Style.on_phone():
				continue
			var line := HBoxContainer.new()
			line.custom_minimum_size.y = 50.0
			list.add_child(line)
			var label := Style.text(row[0], 23, Style.WHITE, 450)
			label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			line.add_child(label)
			var control := make(row[1], row[2])
			control.size_flags_vertical = Control.SIZE_SHRINK_CENTER
			line.add_child(control)
			controls[row[1]] = control
			Style.line(list)
	var foot := HBoxContainer.new()
	foot.add_theme_constant_override("separation", 10)
	column.add_child(foot)
	button(foot, back, "Back", close)
	button(foot, desk, "Sound desk", desk_requested.emit)
	hide()


static func touch() -> bool:
	return Style.on_phone()


# A page over whatever is behind it: a dark side, a large heading and a column.
# Shared with the credits.
static func frame(page: Control, heading: String) -> VBoxContainer:
	page.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	page.mouse_filter = Control.MOUSE_FILTER_STOP
	var veil := ColorRect.new()
	veil.color = Color(Style.DARK, 0.6)
	veil.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	page.add_child(veil)
	Style.shade(page, Vector2.ZERO, Vector2.RIGHT, 0.9, 0.95)
	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation", 14)
	column.alignment = BoxContainer.ALIGNMENT_CENTER
	Style.place(column, Rect2(0, 0, 0, 1), Rect2(60, 20, 700, -40))
	page.add_child(column)
	column.add_child(Style.text(heading, 72, Style.WHITE, 700, 75))
	return column


static func button(column: Container, item: Button, text: String, action: Callable) -> void:
	item.text = text
	Style.dress(item, false, 23)
	item.pressed.connect(action)
	column.add_child(item)


func turn_to(title: String) -> void:
	for each: String in pages:
		pages[each].visible = each == title
		tabs[each].set_pressed_no_signal(each == title)
		Style.segment(tabs[each], each == title)
	# Only on the road, where there is something to hear.
	desk.visible = title == "Sound" and not desk_requested.get_connections().is_empty()


func make(key: String, kind: String) -> Control:
	if kind == "chimes":
		var Sounds := preload("res://scenes/career/menu_sounds.gd")
		return Answers.new(Sounds.THEMES.keys(), Sounds.THEMES.values(), func(id: String) -> void:
			Settings.change(key, id, get_tree())
			Sounds.try_out())
	if kind in ["choice", "steer"]:
		var options: Array = Settings.QUALITY.keys() if kind == "choice" else Settings.STEERING.keys()
		var names: Array = options.map(func(id: String) -> String: return Settings.QUALITY[id].name if kind == "choice" else Settings.STEERING[id])
		return Answers.new(options, names, func(id: String) -> void: Settings.change(key, id, get_tree()))
	if kind == "switch":
		var toggle := CheckButton.new()
		Style.dress_switch(toggle)
		toggle.toggled.connect(func(on: bool) -> void: Settings.change(key, on, get_tree()))
		return toggle
	var slider := HSlider.new()
	Style.dress_slider(slider)
	slider.custom_minimum_size = Vector2(300, 40)
	var wide: bool = kind in ["speed", "tilt"]
	slider.min_value = (0.2 if kind == "speed" else 0.5) if wide else 0.0
	slider.max_value = (3.0 if kind == "speed" else 2.0) if wide else 1.0
	slider.step = 0.1 if wide else 0.05
	slider.value_changed.connect(func(value: float) -> void: Settings.change(key, value, get_tree()))
	return slider


# A row of answers with the chosen one in amber.
class Answers extends HBoxContainer:
	signal item_selected(index: int)

	var ids: Array
	var chosen: Callable


	func _init(options: Array, names: Array, action: Callable) -> void:
		ids = options
		chosen = action
		add_theme_constant_override("separation", 6)
		for i in names.size():
			var pick := Button.new()
			pick.text = names[i]
			pick.pressed.connect(func() -> void: item_selected.emit(i))
			add_child(pick)
		item_selected.connect(func(index: int) -> void:
			select(index)
			chosen.call(ids[index]))


	func select(index: int) -> void:
		for i in get_child_count():
			Style.segment(get_child(i), i == index)


func open() -> void:
	for key: String in controls:
		var control: Control = controls[key]
		if control is Answers:
			control.select(control.ids.find(Settings.values[key]))
		elif control is CheckButton:
			control.set_pressed_no_signal(Settings.values[key])
		else:
			control.set_value_no_signal(Settings.values[key])
	show()
	Style.arrive(sheet, Vector2(-26, 0))
	turn_to("Picture")
	tabs.Picture.grab_focus()


func close() -> void:
	hide()
	closed.emit()


func _input(event: InputEvent) -> void:
	if visible and (event.is_action_pressed(&"ui_cancel") or event.is_action_pressed(&"game_pause")):
		close()
		get_viewport().set_input_as_handled()
