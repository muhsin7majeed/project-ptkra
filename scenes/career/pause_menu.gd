extends Control

signal garage_requested
signal test_ended

const Style := preload("res://scenes/career/style.gd")
const CONTROLS := [
	["Accelerate / brake", "W  S   or arrows", "RT  LT"],
	["Steer", "A  D   or arrows", "Left stick"],
	["Handbrake", "Space", "X / Square"],
	["Horn", "G", "Left stick click"],
	["Reverse", "Stop, then brake", "Same with LT"],
	["Accept, fill up, go in", "E", "A / Cross"],
	["Decline, cancel", "X", "B / Circle"],
	["Phone: bank, people, work", "Tab", "D-pad up"],
	["Map", "M or click the map", "Back / Select"],
	["Next radio station", "N", "RB / R1"],
	["Headlights", "H", "LB / L1"],
	["Indicators left / right", ",   .", "D-pad left / right"],
	["Hazard lights", "J", "–"],
	["Change view", "C", "Right stick click"],
	["Look around", "Hold right mouse", "–"],
	["Back to the nearest road", "R", "Y / Triangle"],
	["Pause", "Esc", "Start"],
]

var resume := Button.new()
var end_test := Button.new() # Only shown on a test drive.
var garage := Button.new()
var sheet: Control
var settings := preload("res://scenes/career/settings_screen.gd").new()


func _ready() -> void:
	name = "Pause"
	process_mode = Node.PROCESS_MODE_ALWAYS
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var veil := ColorRect.new()
	veil.color = Color(Style.DARK, 0.62)
	veil.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(veil)
	Style.shade(self, Vector2.ZERO, Vector2.RIGHT, 0.7, 0.6)
	Style.shade(self, Vector2.RIGHT, Vector2.ZERO, 0.6, 0.75)
	# What to do on the left, how to drive on the right.
	var column := VBoxContainer.new()
	column.alignment = BoxContainer.ALIGNMENT_CENTER
	column.add_theme_constant_override("separation", 12)
	Style.place(column, Rect2(0, 0, 0, 1), Rect2(60, 30, 300, -60))
	add_child(column)
	sheet = column
	column.add_child(Style.text("Paused", 72, Style.WHITE, 700, 75))
	for item: Array in [[resume, "Resume", toggle], [Button.new(), "Settings", settings.open], [end_test, "End test drive", test_ended.emit], [garage, "Garage", garage_requested.emit], [Button.new(), "Save and quit", quit_game]]:
		var button: Button = item[0]
		button.text = item[1]
		Style.dress(button, button == resume, 23)
		button.pressed.connect(item[2])
		column.add_child(button)
		if item[1] == "Settings":
			settings.closed.connect(button.grab_focus.call_deferred)
	var grid := GridContainer.new()
	grid.columns = 3
	grid.add_theme_constant_override("h_separation", 34)
	grid.add_theme_constant_override("v_separation", 1)
	Style.place(grid, Rect2(1, 0.5, 0, 0), Rect2(-60, 0, 0, 0))
	grid.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	grid.grow_vertical = Control.GROW_DIRECTION_BOTH
	add_child(grid)
	for row: Array in [["", "Keyboard", "Gamepad"]] + CONTROLS:
		for i in 3:
			var head: bool = row[0] == ""
			grid.add_child(Style.text(row[i], 18, Style.AMBER if head else (Style.SOFT if i == 0 else Style.WHITE), 600 if head or i > 0 else 400))
	# There are no keys to explain on a phone.
	grid.visible = not Style.on_phone()
	add_child(settings)
	settings.visibility_changed.connect(func() -> void:
		column.visible = not settings.visible
		grid.visible = not settings.visible and not Style.on_phone())
	hide()


# Input runs before the career scene, so a paused game ignores driving keys.
func _input(event: InputEvent) -> void:
	# While nobody is driving, these keys may be typing a name.
	if not visible and not (get_parent() as Control).visible:
		return
	if event.is_action_pressed(&"game_pause") or (visible and event.is_action_pressed(&"ui_cancel")):
		toggle()
		get_viewport().set_input_as_handled()


func toggle() -> void:
	visible = not visible
	get_tree().paused = visible
	preload("res://scenes/career/menu_sounds.gd").tell("open" if visible else "back")
	if visible:
		Style.arrive(sheet, Vector2(-26, 0), 0.2)
		end_test.visible = get_parent().testing != ""
		garage.visible = not end_test.visible
		resume.grab_focus()


func quit_game() -> void:
	get_tree().paused = false
	get_tree().quit()


func _exit_tree() -> void:
	if visible:
		get_tree().paused = false
