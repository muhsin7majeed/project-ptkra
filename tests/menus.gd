extends SceneTree

const PATH := "user://ptkr-menus-check.cfg"
const OPTIONS := "user://ptkr-menus-settings.cfg"
const Settings := preload("res://scenes/career/settings.gd")
var failed := false


func _initialize() -> void:
	call_deferred("run")


func run() -> void:
	for path in [PATH, OPTIONS, PATH + ".old"]:
		if FileAccess.file_exists(path):
			printerr("Refusing to overwrite an earlier menu check at %s." % path)
			quit(1)
			return
	Settings.path = OPTIONS
	var career := open()
	var title: Control = career.title
	check(title.visible and title.garage.text == "New career" and not title.drive.visible and title.garage.has_focus(), "A new player starts at the title.")
	# Settings by gamepad and keyboard, remembered in their own file.
	title.adjust.grab_focus()
	button(JOY_BUTTON_A)
	check(title.settings.visible and title.settings.controls.quality.has_focus(), "Gamepad must open the settings.")
	title.settings.controls.quality.item_selected.emit(0)
	check(root.scaling_3d_scale < 0.8, "Low graphics must render fewer pixels.")
	title.settings.controls.world.value = 0.0
	check(AudioServer.is_bus_mute(AudioServer.get_bus_index(&"World")), "Volume at zero must be silent.")
	title.settings.controls.flashes.button_pressed = false
	press(KEY_ESCAPE)
	check(not title.settings.visible and title.visible and title.adjust.has_focus(), "Escape must go back one step.")
	# Every creator in CREDITS.md is on the credits page.
	title.thanks.grab_focus()
	press(KEY_ENTER)
	check(title.credits.visible, "Enter must open the credits.")
	var shown: String = title.credits.text.get_parsed_text()
	var names := 0
	for line in FileAccess.get_file_as_string("res://CREDITS.md").split("\n"):
		if line.begins_with("| [") or line.begins_with("| ") and "](http" in line:
			var cells := line.trim_suffix("|").split("|")
			var maker := RegEx.create_from_string("\\[([^\\]]+)\\]\\([^)]+\\)").sub(cells[-2], "$1", true).strip_edges()
			names += 1
			check(maker in shown, "%s is missing from the credits page." % maker)
	check(names > 45 and "OpenStreetMap" in shown and "Godot" in shown and not "](" in shown, "The credits page is incomplete: %d entries." % names)
	button(JOY_BUTTON_B)
	check(not title.credits.visible, "Gamepad must leave the credits.")
	# To the garage and back, then into a career.
	title.garage.grab_focus()
	press(KEY_ENTER)
	check(not title.visible and career.buy_button.has_focus(), "New career must lead to the garage.")
	press(KEY_ESCAPE)
	check(title.visible, "Escape must return to the title.")
	career.show_garage()
	press(KEY_ENTER)
	check(career.world != null and not title.visible, "Buying must start the drive.")
	await process_frame
	check(career.world.weather.sun.directional_shadow_max_distance < 50.0 and not career.world.get_node("Storm").flashes, "Settings must reach the world.")
	# Settings from pause apply at once, and Escape closes one layer at a time.
	press(KEY_ESCAPE)
	career.hud.pause.settings.open()
	career.hud.pause.settings.controls.quality.item_selected.emit(2)
	check(career.world.weather.sun.directional_shadow_max_distance == 80.0, "Graphics must change during a drive.")
	press(KEY_ESCAPE)
	check(paused and career.hud.pause.visible and not career.hud.pause.settings.visible, "Escape must return to the pause menu.")
	press(KEY_ESCAPE)
	check(not paused, "Escape must resume.")
	career.register_car()
	career.credit_fare(250)
	career.free()
	Settings.values = Settings.DEFAULTS.duplicate()
	career = open()
	check(Settings.values.quality == "high" and Settings.values.world == 0.0 and Settings.values.flashes == false, "Settings must survive a restart.")
	check(career.title.drive.visible and career.title.drive.has_focus() and career.title.restart.visible, "A saved career must offer Continue.")
	press(KEY_ENTER)
	check(career.world != null and career.save.balance == 250, "Continue must go straight to the drive.")
	career.free()
	# Starting again keeps the old career beside the new one.
	career = open()
	career.title.restart_requested.emit()
	check(FileAccess.file_exists(PATH + ".old") and not FileAccess.file_exists(PATH) and not career.loaded and career.buy_button.visible, "A new career must set the old one aside.")
	career.buy()
	check(career.save.debt == 600 and career.save.balance == 0 and not career.save.registered, "A new career must start from nothing.")
	career.free()
	# Damaged files never block the menus.
	var broken := FileAccess.open(PATH, FileAccess.WRITE)
	broken.store_string("not a save")
	broken.close()
	broken = FileAccess.open(OPTIONS, FileAccess.WRITE)
	broken.store_string("[settings]\nquality=\"huge\"\nmaster=\"loud\"\nlook=99.0\n")
	broken.close()
	career = open()
	check(Settings.values.quality == "high" and Settings.values.master == 1.0 and Settings.values.look == 3.0, "Bad settings must fall back to defaults.")
	check(career.title.visible and not career.title.drive.visible and career.title.restart.visible, "A damaged career must still offer a new one.")
	career.title.restart_requested.emit()
	career.buy()
	check(career.world != null, "A new career must work after a damaged one.")
	career.free()
	for path in [PATH, OPTIONS, PATH + ".old"]:
		DirAccess.remove_absolute(path)
	if not failed:
		print("Menus passed: title, settings, %d credits, pause, restart and damaged files." % names)
	quit(int(failed))


func open() -> Node:
	var career: Node = load("res://scenes/career/career.tscn").instantiate()
	career.save_path = PATH
	root.add_child(career)
	return career


func press(code: Key) -> void:
	for down in [true, false]:
		var event := InputEventKey.new()
		event.physical_keycode = code
		event.keycode = code
		event.pressed = down
		root.push_input(event)


func button(index: JoyButton) -> void:
	for down in [true, false]:
		var event := InputEventJoypadButton.new()
		event.button_index = index
		event.pressed = down
		root.push_input(event)


func check(ok: bool, message: String) -> void:
	if not ok:
		failed = true
		printerr(message)
