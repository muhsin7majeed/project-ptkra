extends Control

var held := {}
var look_finger := -1
@onready var camera = get_node("../../Camera")


func _ready() -> void:
	mouse_filter = MOUSE_FILTER_IGNORE
	set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	key("drive_left", "◀", PRESET_BOTTOM_LEFT, Rect2(54, -184, 136, 130))
	key("drive_right", "▶", PRESET_BOTTOM_LEFT, Rect2(204, -184, 136, 130))
	key("drive_brake", "BRAKE\nREV", PRESET_BOTTOM_RIGHT, Rect2(-354, -184, 144, 130))
	key("drive_accelerate", "GAS", PRESET_BOTTOM_RIGHT, Rect2(-196, -222, 142, 168))
	key("drive_camera", "View", PRESET_BOTTOM_LEFT, Rect2(54, -278, 136, 76))
	key("drive_headlights", "Lights", PRESET_BOTTOM_LEFT, Rect2(204, -278, 136, 76))
	key("drive_reset", "Reset", PRESET_BOTTOM_RIGHT, Rect2(-196, -316, 142, 76))
	key("fare_switch", "Skip", PRESET_BOTTOM_RIGHT, Rect2(-354, -278, 144, 76))
	key("fare_accept", "Accept", PRESET_BOTTOM_RIGHT, Rect2(-354, -370, 144, 76))
	key("game_pause", "Pause", PRESET_BOTTOM_LEFT, Rect2(54, -372, 136, 76))
	key("career_repay", "Repay", PRESET_BOTTOM_RIGHT, Rect2(-196, -410, 142, 76))


func key(action: String, title: String, anchor: LayoutPreset, rect: Rect2) -> void:
	var button := Button.new()
	button.name = action
	button.text = title
	button.mouse_filter = MOUSE_FILTER_IGNORE
	button.focus_mode = FOCUS_NONE
	button.toggle_mode = true
	button.add_theme_font_size_override("font_size", 30 if action in ["drive_left", "drive_right"] else 23)
	var panel := StyleBoxFlat.new()
	panel.set_corner_radius_all(22)
	panel.set_border_width_all(2)
	panel.border_color = Color(1, 1, 1, 0.48)
	panel.bg_color = Color(0.04, 0.09, 0.10, 0.72)
	button.add_theme_stylebox_override("normal", panel)
	var active := panel.duplicate() as StyleBoxFlat
	active.bg_color = Color("ffcc72")
	button.add_theme_stylebox_override("pressed", active)
	button.add_theme_color_override("font_pressed_color", Color("102024"))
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
	if what in [NOTIFICATION_APPLICATION_FOCUS_OUT, NOTIFICATION_APPLICATION_PAUSED, NOTIFICATION_PAUSED, NOTIFICATION_EXIT_TREE]:
		for index in held.keys():
			release(index)
		if look_finger != -1:
			release(look_finger)
