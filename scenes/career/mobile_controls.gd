extends Control

const Style := preload("res://scenes/career/style.gd")
const FULL_TURN := 115.0 # Degrees of the wheel for full lock.

var held := {}
var look_finger := -1
var steering := "buttons" # Or "wheel" or "tilt".
var wheel := Control.new()
var wheel_finger := -1
var wheel_turn := 0.0 # Degrees, to the right.
var grip := 0.0 # The angle at which the finger last held it.
var steered := false
var hud: Control # Set by the career.
@onready var world := get_node("../..")
@onready var camera = get_node("../../Camera")


func _ready() -> void:
	mouse_filter = MOUSE_FILTER_IGNORE
	set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	add_to_group(&"touch_keys")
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
	wheel.name = "Wheel"
	wheel.mouse_filter = MOUSE_FILTER_IGNORE
	wheel.draw.connect(draw_wheel)
	add_child(wheel)
	Style.place(wheel, Rect2(0, 1, 0, 0), Rect2(40, -276, 240, 240))
	set_steering(preload("res://scenes/career/settings.gd").values.steer)
	refresh()


func _process(delta: float) -> void:
	refresh()
	if steering == "wheel":
		if wheel_finger < 0 and wheel_turn != 0.0:
			wheel_turn = move_toward(lerpf(wheel_turn, 0.0, 1.0 - exp(-9.0 * delta)), 0.0, 20.0 * delta)
			wheel.queue_redraw()
		steer(wheel_turn / FULL_TURN)
	elif steering == "tilt":
		steer(lean(Input.get_accelerometer(), preload("res://scenes/career/settings.gd").values.tilt))


# Buttons, a wheel under the left thumb, or tilting the phone. With tilt the left
# thumb is free, so it gets the brake.
func set_steering(way: String) -> void:
	let_go()
	steering = way
	for side in ["drive_left", "drive_right"]:
		get_node(side).visible = way == "buttons"
	wheel.visible = way == "wheel"
	var up := -372.0 if way == "wheel" else -272.0
	for small in ["signal_left", "horn", "signal_right"]:
		get_node(small).offset_top = up
		get_node(small).offset_bottom = up + 66.0
	var brake := get_node("drive_brake") as Button
	Style.place(brake, Rect2(0, 1, 0, 0) if way == "tilt" else Rect2(1, 1, 0, 0), Rect2(44, -188, 306, 146) if way == "tilt" else Rect2(-344, -188, 146, 146))


# Positive is right. Shares go out as a stick would send them.
func steer(share: float) -> void:
	share = clampf(share, -1.0, 1.0)
	if absf(share) < 0.01:
		if steered:
			for side: StringName in [&"drive_left", &"drive_right"]:
				Input.action_release(side)
			steered = false
		return
	steered = true
	Input.action_press(&"drive_right" if share > 0.0 else &"drive_left", absf(share))
	Input.action_release(&"drive_left" if share > 0.0 else &"drive_right")


# How far the phone leans like a wheel, from its feeling of down. A few degrees
# near level do nothing, so the car runs straight in a relaxed hand.
static func lean(down: Vector3, strength: float) -> float:
	if down.length() < 1.0:
		return 0.0
	var angle := rad_to_deg(atan2(down.x, Vector2(down.y, down.z).length()))
	return signf(angle) * clampf((absf(angle) - 2.0) / (28.0 / strength), 0.0, 1.0)


func draw_wheel() -> void:
	var middle := wheel.size * 0.5
	var reach := middle.x - 12.0
	wheel.draw_circle(middle, reach + 10.0, Color(Style.DARK, 0.3), true, -1.0, true)
	wheel.draw_arc(middle, reach, 0.0, TAU, 72, Color(Style.WHITE, 0.75), 17.0, true)
	wheel.draw_circle(middle, 25.0, Color(Style.WHITE, 0.6), true, -1.0, true)
	for spoke: float in [0.0, 90.0, 180.0]:
		var way := Vector2.from_angle(deg_to_rad(wheel_turn + spoke))
		wheel.draw_line(middle + way * 24.0, middle + way * reach, Color(Style.WHITE, 0.6), 13.0, true)
	# A mark at the top shows how far it is turned.
	var top := deg_to_rad(wheel_turn - 90.0)
	wheel.draw_arc(middle, reach, top - 0.13, top + 0.13, 8, Style.AMBER, 17.0, true)


func turn_wheel(at: Vector2) -> void:
	var from := at - wheel.position - wheel.size * 0.5
	if from.length() < 22.0:
		return # Too close to the middle to tell an angle.
	var angle := rad_to_deg(from.angle())
	wheel_turn = clampf(wheel_turn + wrapf(angle - grip, -180.0, 180.0), -FULL_TURN, FULL_TURN)
	grip = angle
	wheel.queue_redraw()


func let_go() -> void:
	wheel_finger = -1
	wheel_turn = 0.0
	steer(0.0)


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
	if event is InputEventScreenDrag and event.index == wheel_finger:
		turn_wheel(event.position)
	elif event is InputEventScreenDrag and event.index == look_finger:
		camera.look_by(event.relative)
	elif event is InputEventScreenTouch:
		if not event.pressed or event.canceled:
			release(event.index)
			return
		if wheel.visible and wheel_finger < 0 and wheel.get_rect().grow(14.0).has_point(event.position):
			wheel_finger = event.index
			grip = rad_to_deg((event.position - wheel.position - wheel.size * 0.5).angle())
			return
		for button: Button in get_children().filter(func(node: Node) -> bool: return node is Button):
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
	if index == wheel_finger:
		wheel_finger = -1
	elif index == look_finger:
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
		let_go()
		if look_finger != -1:
			release(look_finger)
