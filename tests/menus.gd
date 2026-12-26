extends SceneTree

const PATH := "user://ptkr-menus-check.cfg"
const Start := preload("res://tests/support/start.gd")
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
	check(title.visible and title.drive.text == "Start" and title.drive.has_focus() and not title.garage.visible and not title.restart.visible, "A new player starts at the title.")
	# Settings by gamepad and keyboard, remembered in their own file.
	title.adjust.grab_focus()
	button(JOY_BUTTON_A)
	check(title.settings.visible and title.settings.tabs.Picture.has_focus(), "Gamepad must open the settings.")
	title.settings.tabs.Sound.pressed.emit()
	check(title.settings.pages.Sound.visible and not title.settings.pages.Picture.visible and title.settings.tabs.Sound.button_pressed and not title.settings.tabs.Picture.button_pressed, "One settings page must show at a time.")
	check("confirm" in preload("res://scenes/career/menu_sounds.gd").only.said, "Menus must answer with a sound.")
	title.settings.controls.quality.item_selected.emit(0)
	check(root.scaling_3d_scale < 0.8, "Low graphics must render fewer pixels.")
	title.settings.controls.world.value = 0.0
	check(AudioServer.is_bus_mute(AudioServer.get_bus_index(&"World")), "Volume at zero must be silent.")
	title.settings.controls.flashes.button_pressed = false
	# Music stays apart from the effects.
	title.settings.controls.effects.value = 0.0
	var fx := AudioServer.get_bus_index(&"Effects")
	check(AudioServer.is_bus_mute(fx) and not AudioServer.is_bus_mute(AudioServer.get_bus_index(&"Music")) and AudioServer.get_bus_send(AudioServer.get_bus_index(&"Music")) == &"Master", "Turning effects off must leave the music.")
	for part in [&"Vehicles", &"Traffic", &"World"]:
		check(AudioServer.get_bus_send(AudioServer.get_bus_index(part)) == &"Effects" and AudioServer.get_bus_index(part) > fx, "%s must go through the effects." % part)
	title.settings.controls.effects.value = 1.0
	# The sound desk is for development: only preview exports may have it.
	var presets := ConfigFile.new()
	presets.load("res://export_presets.cfg")
	for section in presets.get_sections():
		if presets.has_section_key(section, "name"):
			check("Preview" in str(presets.get_value(section, "name")) or not "dev_tools" in str(presets.get_value(section, "custom_features", "")), "%s would ship the sound desk." % presets.get_value(section, "name"))
	# Every station must be complete.
	var radio: Node = career.radio
	check(radio.station == "calm" and radio.player.stream != null, "The radio must start on the calm station.")
	for station: Dictionary in radio.stations:
		for track: Dictionary in station.tracks:
			check(ResourceLoader.exists(radio.FOLDER + track.file), "%s is missing." % track.file)
	for i in radio.stations.size():
		radio.turn_dial()
	check(radio.station == "off" and radio.player.stream == null, "The dial must end at off.")
	radio.turn_dial()
	check(radio.station == "calm", "After off comes the first station.")
	# The sound desk only tells what was changed.
	var Mix := preload("res://scenes/career/sound_mix.gd")
	Mix.put("engine", -3.0)
	check(Mix.numbers() == "Sound desk: engine -3" and is_equal_approx(Mix.at("engine"), -3.0), "The desk must report its numbers.")
	Mix.clear()
	check(Mix.numbers() == "Sound desk: no changes", "Reset must clear the desk.")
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
	career.free()
	career = Start.career(self, PATH)
	await process_frame
	check(career.world.weather.sun.directional_shadow_max_distance < 50.0 and not career.world.get_node("Storm").flashes, "Settings must reach the world.")
	# Settings from pause apply at once, and Escape closes one layer at a time.
	press(KEY_ESCAPE)
	career.hud.pause.settings.open()
	career.hud.pause.settings.controls.quality.item_selected.emit(2)
	check(career.world.weather.sun.directional_shadow_max_distance == 74.0, "Graphics must change during a drive.")
	press(KEY_ESCAPE)
	check(paused and career.hud.pause.visible and not career.hud.pause.settings.visible, "Escape must return to the pause menu.")
	press(KEY_ESCAPE)
	check(not paused, "Escape must resume.")
	career.register_car()
	career.profile.balance = 4321
	career.free()
	Settings.values = Settings.DEFAULTS.duplicate()
	career = open()
	check(Settings.values.quality == "high" and Settings.values.world == 0.0 and Settings.values.flashes == false, "Settings must survive a restart.")
	check(career.title.drive.visible and career.title.drive.has_focus() and career.title.restart.visible, "A saved career must offer Continue.")
	press(KEY_ENTER)
	check(career.world != null and career.profile.balance == 4321, "Continue must go straight to the drive.")
	career.free()
	# Starting again keeps the old career beside the new one.
	career = open()
	career.title.restart_requested.emit()
	check(FileAccess.file_exists(PATH + ".old") and career.profile.driver.is_empty() and career.intro != null, "A new career must set the old one aside and start with the intro.")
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
	check(career.title.visible and not career.title.drive.visible and career.title.restart.visible and career.title.note.text != "", "A damaged career must be explained and offer a new one.")
	career.title.restart_requested.emit()
	check(career.world != null and career.intro != null, "A new career must work after a damaged one.")
	career.free()
	for path in [PATH, OPTIONS, PATH + ".old", PATH + ".tmp"]:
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
