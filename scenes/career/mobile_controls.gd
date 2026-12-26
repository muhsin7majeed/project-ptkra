extends Control

const Style := preload("res://scenes/career/style.gd")

var held := {}
var look_finger := -1
var hud: Control # Set by the career.
@onready var world := get_node("../..")
@onready var camera = get_node("../../Camera")


func _ready() -> void:
	mouse_filter = MOUSE_FILTER_IGNORE
	set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	# Thumbs rest on the big keys. Everything else is small and out of the way.
	key("drive_left", "arrow-left-bold", PRESET_BOTTOM_LEFT, Rect2(44, -188, 146, 146))
	key("drive_right", "arrow-right-bold", PRESET_BOTTOM_LEFT, Rect2(204, -188, 146, 146))
	key("signal_left", "caret-left-bold", PRESET_BOTTOM_LEFT, Rect2(44, -272, 66, 66), true)
	key("horn", "megaphone-simple-fill", PRESET_BOTTOM_LEFT, Rect2(124, -272, 146, 66), true)
	key("signal_right", "caret-right-bold", PRESET_BOTTOM_LEFT, Rect2(284, -272, 66, 66), true)
	key("drive_accelerate", "Go", PRESET_BOTTOM_RIGHT, Rect2(-184, -232, 140, 190))
	key("drive_brake", "Brake", PRESET_BOTTOM_RIGHT, Rect2(-344, -188, 146, 146))
	key("handbrake", "Hand\nbrake", PRESET_BOTTOM_RIGHT, Rect2(-476, -146, 118, 104))
	key("fare_accept", "Accept", PRESET_BOTTOM_RIGHT, Rect2(-344, -272, 146, 70))
	key("fare_switch", "Pass", PRESET_BOTTOM_RIGHT, Rect2(-476, -272, 118, 70))
	var across := -110
	for small: Array in [["game_pause", "pause-fill"], ["open_phone", "phone-fill"], ["drive_headlights", "headlights-fill"], ["drive_camera", "video-camera-fill"]]:
		key(small[0], small[1], PRESET_TOP_RIGHT, Rect2(across, 118, 66, 58), true)
		across -= 78
	key("drive_reset", "arrow-counter-clockwise-bold", PRESET_TOP_RIGHT, Rect2(-110, 188, 66, 58), true)
	refresh()


func _process(_delta: float) -> void:
	refresh()


# The two answer keys follow what they would do now.
func refresh() -> void:
	var fares := world.get_node_or_null("TaxiFares")
	var asked: bool = fares != null and fares.waiting_for_answer()
	var riding: bool = fares != null and fares.accepted and fares.trip.stage < 2
	var trying: bool = hud != null and hud.testing != ""
	var offered: bool = hud != null and not hud.action.is_empty()
	var accept := get_node("fare_accept") as Button
	accept.visible = asked or offered
	accept.text = "OK" if offered else "Accept"
	var switch := get_node("fare_switch") as Button
	switch.visible = asked or riding or trying
	switch.text = "Finish" if trying else ("Cancel" if riding else "Pass")


# The face is an icon if there is one of that name, and words otherwise.
func key(action: String, face: String, anchor: LayoutPreset, rect: Rect2, small := false) -> void:
	var button := Button.new()
	button.name = action
	button.mouse_filter = MOUSE_FILTER_IGNORE
	button.set_meta(&"silent", true)
	button.focus_mode = FOCUS_NONE
	button.toggle_mode = true
	if ResourceLoader.exists(Style.ICONS % face):
		button.icon = Style.icon(face)
		button.expand_icon = true
		button.icon_alignment = HORIZONTAL_ALIGNMENT_CENTER
		button.add_theme_constant_override("icon_max_width", 32 if small else 58)
	else:
		button.text = face
	button.add_theme_font_override("font", Style.font(650))
	button.add_theme_font_size_override("font_size", 25)
	var rest := Style.box(Color(Style.DARK, 0.32 if small else 0.4), 6.0, 6.0, 16)
	rest.set_border_width_all(1)
	rest.border_color = Color(Style.WHITE, 0.35)
	var down := Style.box(Color(Style.AMBER, 0.92), 6.0, 6.0, 16)
	for state: String in ["normal", "hover", "disabled"]:
		button.add_theme_stylebox_override(state, rest)
	for state: String in ["pressed", "hover_pressed"]:
		button.add_theme_stylebox_override(state, down)
	for state in ["font_color", "icon_normal_color", "font_hover_color", "icon_hover_color"]:
		button.add_theme_color_override(state, Style.WHITE)
	for state in ["font_pressed_color", "icon_pressed_color", "font_hover_pressed_color", "icon_hover_pressed_color"]:
		button.add_theme_color_override(state, Style.COAL)
	add_child(button)
	button.set_anchors_preset(anchor)
	button.offset_left = rect.position.x
	button.offset_top = rect.position.y
	button.offset_right = rect.end.x
	button.offset_bottom = rect.end.y


func _input(event: InputEvent) -> void:
	if event is InputEventScreenDrag and event.index == look_finger:
		camera.look_by(event.relative)
	elif event is InputEventScreenTouch:
		if not event.pressed or event.canceled:
			release(event.index)
			return
		for button: Button in get_children():
			if button.visible and button.get_rect().has_point(event.position):
				if not button.button_pressed:
					held[event.index] = button
					send(button, true)
				return
		if look_finger == -1:
			look_finger = event.index
			camera.looking = true


func send(button: Button, pressed: bool) -> void:
	button.button_pressed = pressed
	var event := InputEventAction.new()
	event.action = button.name
	event.pressed = pressed
	Input.parse_input_event(event)


func release(index: int) -> void:
	if index == look_finger:
		look_finger = -1
		camera.end_look()
	elif held.has(index):
		var button: Button = held[index]
		held.erase(index)
		send(button, false)


func _notification(what: int) -> void:
	# The map, phone and pause menu have the screen to themselves.
	if what == NOTIFICATION_PAUSED:
		modulate.a = 0.0
	elif what == NOTIFICATION_UNPAUSED:
		modulate.a = 1.0
	if what in [NOTIFICATION_APPLICATION_FOCUS_OUT, NOTIFICATION_APPLICATION_PAUSED, NOTIFICATION_PAUSED, NOTIFICATION_EXIT_TREE]:
		for index in held.keys():
			release(index)
		if look_finger != -1:
			release(look_finger)
