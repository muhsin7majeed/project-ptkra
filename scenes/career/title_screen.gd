extends Control

# First screen: a picture of the coast road, the name and the main choices.
signal drive_requested
signal garage_requested
signal restart_requested

const Hud := preload("res://scenes/career/driving_hud.gd")
const Page := preload("res://scenes/career/settings_screen.gd")

var drive := Button.new()
var garage := Button.new()
var restart := Button.new()
var adjust := Button.new()
var thanks := Button.new()
var leave := Button.new()
var settings := Page.new()
var credits := preload("res://scenes/career/credits_screen.gd").new()
var sure := ConfirmationDialog.new()
var last: Button
var broken := false # The save can't be read.
var note: Label = Hud.label(15, Hud.GOLD)


func _ready() -> void:
	name = "Title"
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var picture := TextureRect.new()
	picture.texture = preload("res://assets/title/coast.jpg")
	picture.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	picture.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	picture.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(picture)
	# Darken the right side, where the words are.
	var fade := TextureRect.new()
	var ramp := GradientTexture2D.new()
	ramp.gradient = Gradient.new()
	ramp.gradient.set_color(0, Color(0.03, 0.07, 0.07, 0.0))
	ramp.gradient.set_color(1, Color(0.03, 0.07, 0.07, 0.85))
	fade.texture = ramp
	fade.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	fade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	fade.anchor_left = 0.42
	add_child(fade)
	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation", 11)
	add_child(column)
	column.set_anchors_and_offsets_preset(Control.PRESET_CENTER_RIGHT)
	column.grow_vertical = Control.GROW_DIRECTION_BOTH
	column.offset_left = -404.0
	column.offset_right = -84.0
	var logo := TextureRect.new()
	logo.texture = preload("res://assets/title/logo.png")
	logo.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	logo.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	logo.custom_minimum_size.y = 268.0
	column.add_child(logo)
	var gap := Control.new()
	gap.custom_minimum_size.y = 2.0
	column.add_child(gap)
	Page.button(column, drive, "Continue", drive_requested.emit)
	Page.button(column, garage, "Garage", garage_requested.emit)
	Page.button(column, restart, "New career", sure.popup_centered)
	Page.button(column, adjust, "Settings", open_page.bind(settings, adjust))
	Page.button(column, thanks, "Credits", open_page.bind(credits, thanks))
	Page.button(column, leave, "Quit", func() -> void: get_tree().quit())
	leave.visible = not OS.has_feature("mobile")
	note.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	column.add_child(note)
	var map: Label = Hud.label(13, Color(1, 1, 1, 0.75))
	map.text = "Map data © OpenStreetMap contributors"
	add_child(map)
	map.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_LEFT, Control.PRESET_MODE_MINSIZE, 14)
	sure.title = "New career"
	sure.dialog_text = "Start again from the licence office?\nYour current career is set aside as career.cfg.old."
	sure.ok_button_text = "Start again"
	sure.confirmed.connect(restart_requested.emit)
	add_child(sure)
	for page: Control in [settings, credits]:
		add_child(page)
		page.closed.connect(func() -> void: last.grab_focus())


func open_page(page: Control, from: Button) -> void:
	last = from
	page.open()


func greet(started: bool, has_car: bool) -> void:
	drive.visible = not broken
	drive.text = "Continue" if started else "Start"
	garage.visible = has_car
	restart.visible = started
	show()
	(drive if drive.visible else restart).grab_focus()


func say(text: String) -> void:
	note.text = text
