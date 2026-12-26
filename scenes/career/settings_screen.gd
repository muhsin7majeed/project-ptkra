extends Control

# Settings, reached from the title and from pause.
signal closed

const Hud := preload("res://scenes/career/driving_hud.gd")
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
		["Menus", "menu", "slider"],
	],
	"Driving": [
		["Mouse look speed", "look", "speed"],
		["Camera shake", "shake", "switch"],
	],
}

var tabs := {}
var pages := {}
var controls := {}
var back := Button.new()


func _ready() -> void:
	name = "Settings"
	process_mode = Node.PROCESS_MODE_ALWAYS
	var column := frame(self, "Settings")
	var bar := HBoxContainer.new()
	bar.add_theme_constant_override("separation", 10)
	column.add_child(bar)
	var group := ButtonGroup.new()
	# Every page keeps the height of the tallest, so nothing jumps.
	var stack := MarginContainer.new()
	stack.custom_minimum_size = Vector2(620, 236)
	column.add_child(stack)
	for title: String in PAGES:
		var tab := Button.new()
		tab.toggle_mode = true
		tab.button_group = group
		button(bar, tab, title, turn_to.bind(title))
		tab.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		tab.add_theme_stylebox_override("pressed", Hud.panel_style(Color("c98a2b"), 9.0))
		tabs[title] = tab
		var grid := GridContainer.new()
		grid.columns = 2
		grid.add_theme_constant_override("h_separation", 46)
		grid.add_theme_constant_override("v_separation", 10)
		stack.add_child(grid)
		pages[title] = grid
		for row: Array in PAGES[title]:
			var label: Label = Hud.label(18, Hud.INK)
			label.text = row[0]
			label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			grid.add_child(label)
			var control := make(row[1], row[2])
			control.custom_minimum_size = Vector2(270, 38)
			grid.add_child(control)
			controls[row[1]] = control
	button(column, back, "Back", close)
	hide()


# A dimmed page with a centred panel, shared with the credits.
static func frame(page: Control, heading: String) -> VBoxContainer:
	page.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var shade := ColorRect.new()
	shade.color = Color(0.04, 0.07, 0.07, 0.72)
	shade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	page.add_child(shade)
	var middle := CenterContainer.new()
	middle.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	page.add_child(middle)
	var box := PanelContainer.new()
	box.add_theme_stylebox_override("panel", Hud.panel_style(Color("14201f"), 28.0))
	middle.add_child(box)
	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation", 16)
	box.add_child(column)
	var title: Label = Hud.label(30, Hud.INK)
	title.text = heading
	column.add_child(title)
	return column


static func button(column: Container, item: Button, text: String, action: Callable) -> void:
	item.text = text
	item.custom_minimum_size.y = 46.0
	item.add_theme_font_size_override("font_size", 19)
	item.add_theme_stylebox_override("normal", Hud.panel_style(Color("2c3d3b"), 9.0))
	item.add_theme_stylebox_override("hover", Hud.panel_style(Color("3a514d"), 9.0))
	item.pressed.connect(action)
	column.add_child(item)


func turn_to(title: String) -> void:
	for each: String in pages:
		pages[each].visible = each == title
		tabs[each].set_pressed_no_signal(each == title)


func make(key: String, kind: String) -> Control:
	if kind == "choice":
		var pick := OptionButton.new()
		for id: String in Settings.QUALITY:
			pick.add_item(Settings.QUALITY[id].name)
		pick.item_selected.connect(func(index: int) -> void: Settings.change(key, Settings.QUALITY.keys()[index], get_tree()))
		return pick
	if kind == "switch":
		var toggle := CheckButton.new()
		toggle.toggled.connect(func(on: bool) -> void: Settings.change(key, on, get_tree()))
		return toggle
	var slider := HSlider.new()
	slider.min_value = 0.2 if kind == "speed" else 0.0
	slider.max_value = 3.0 if kind == "speed" else 1.0
	slider.step = 0.1 if kind == "speed" else 0.05
	slider.value_changed.connect(func(value: float) -> void: Settings.change(key, value, get_tree()))
	return slider


func open() -> void:
	for key: String in controls:
		var control: Control = controls[key]
		if control is OptionButton:
			control.select(Settings.QUALITY.keys().find(Settings.values[key]))
		elif control is CheckButton:
			control.set_pressed_no_signal(Settings.values[key])
		else:
			control.set_value_no_signal(Settings.values[key])
	show()
	turn_to("Picture")
	tabs.Picture.grab_focus()


func close() -> void:
	hide()
	closed.emit()


func _input(event: InputEvent) -> void:
	if visible and (event.is_action_pressed(&"ui_cancel") or event.is_action_pressed(&"game_pause")):
		# An open drop-down closes itself first.
		if controls.quality.get_popup().visible:
			return
		close()
		get_viewport().set_input_as_handled()
