extends Control

signal garage_requested

const Hud := preload("res://scenes/career/driving_hud.gd")
const CONTROLS := [
	["Accelerate / brake", "W  S   or arrows", "RT  LT"],
	["Steer", "A  D   or arrows", "Left stick"],
	["Handbrake", "Space", "X / Square"],
	["Horn", "G", "Left stick click"],
	["Reverse", "Stop, then brake", "Same with LT"],
	["Accept, fill up, go in", "E", "A / Cross"],
	["Decline, cancel, end test", "X", "B / Circle"],
	["Phone: bank, people, work", "Tab", "D-pad up"],
	["Map", "M or click the map", "Back / Select"],
	["Headlights", "H", "LB / L1"],
	["Indicators left / right", ",   .", "D-pad left / right"],
	["Hazard lights", "J", "–"],
	["Change view", "C", "Right stick click"],
	["Look around", "Hold right mouse", "–"],
	["Back to the nearest road", "R", "Y / Triangle"],
	["Pause", "Esc", "Start"],
]

var resume := Button.new()
var settings := preload("res://scenes/career/settings_screen.gd").new()


func _ready() -> void:
	name = "Pause"
	process_mode = Node.PROCESS_MODE_ALWAYS
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var shade := ColorRect.new()
	shade.color = Color(0.04, 0.07, 0.07, 0.62)
	shade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(shade)
	var middle := CenterContainer.new()
	middle.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(middle)
	var box := PanelContainer.new()
	box.add_theme_stylebox_override("panel", Hud.panel_style(Color("14201ff5"), 28.0))
	middle.add_child(box)
	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation", 14)
	box.add_child(column)
	var title: Label = Hud.label(30, Hud.INK)
	title.text = "Paused"
	column.add_child(title)
	var grid := GridContainer.new()
	grid.columns = 3
	grid.add_theme_constant_override("h_separation", 34)
	grid.add_theme_constant_override("v_separation", 5)
	for heading: String in ["", "Keyboard", "Gamepad"]:
		var cell: Label = Hud.label(14, Hud.SOFT)
		cell.text = heading
		grid.add_child(cell)
	for row: Array in CONTROLS:
		for i in 3:
			var cell: Label = Hud.label(17, Hud.INK if i == 0 else Hud.GOLD)
			cell.text = row[i]
			grid.add_child(cell)
	column.add_child(grid)
	var leave := Button.new()
	var garage := Button.new()
	var adjust := Button.new()
	for item: Array in [[resume, "Resume", toggle], [adjust, "Settings", settings.open], [garage, "Garage", garage_requested.emit], [leave, "Save and quit", quit_game]]:
		var button: Button = item[0]
		button.text = item[1]
		button.custom_minimum_size.y = 44.0
		button.add_theme_font_size_override("font_size", 19)
		button.pressed.connect(item[2])
		column.add_child(button)
	add_child(settings)
	settings.closed.connect(adjust.grab_focus)
	hide()


# Input runs before the career scene, so a paused game ignores driving keys.
func _input(event: InputEvent) -> void:
	if event.is_action_pressed(&"game_pause") or (visible and event.is_action_pressed(&"ui_cancel")):
		toggle()
		get_viewport().set_input_as_handled()


func toggle() -> void:
	visible = not visible
	get_tree().paused = visible
	preload("res://scenes/career/menu_sounds.gd").tell("open" if visible else "back")
	if visible:
		resume.grab_focus()


func quit_game() -> void:
	get_tree().paused = false
	get_tree().quit()


func _exit_tree() -> void:
	if visible:
		get_tree().paused = false
