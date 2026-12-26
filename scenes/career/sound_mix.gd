extends RefCounted

# How loud every kind of sound is, in decibels on top of its usual level, as the
# owner set them by ear on 2026-12-26. The sound desk changes these while driving,
# in development builds only. Music is not here: it has its own slider.
const LEVELS := {
	"engine": 2.0, "turbo and crackle": 0.0, "road": 6.0, "gravel": 5.0, "squeal": 0.0, "potholes": 0.0, "crashes": -3.0, "horn": 12.0, "indicator": 7.0,
	"traffic engines": 10.0, "traffic horns": -2.0,
	"birds": -14.0, "insects": -16.0, "wind": -12.0, "sea": 0.0, "river": -2.0, "rain": 0.0, "rain on roof": -1.0, "thunder": 0.0,
	"phone": 0.0, "menus": 0.0,
}
const LOWEST := -30.0
const HIGHEST := 18.0
const FILE := "user://sound_desk.cfg"

static var tried := {} # What the desk has changed.
static var solo := ""


# The desk exists when the game runs from Godot, and in exports whose preset has
# the custom feature "dev_tools". Store builds must not have it.
static func has_desk() -> bool:
	return OS.has_feature("editor") or OS.has_feature("dev_tools")


static func at(kind: String) -> float:
	if solo != "" and solo != kind:
		return -80.0
	return tried.get(kind, LEVELS[kind])


static func put(kind: String, level: float) -> void:
	tried[kind] = level
	keep()


static func restore() -> void:
	var file := ConfigFile.new()
	if not has_desk() or DisplayServer.get_name() == "headless" or file.load(FILE) != OK:
		return
	for kind: String in LEVELS:
		var level: Variant = file.get_value("levels", kind, null)
		if level is float and is_finite(level):
			tried[kind] = clampf(level, LOWEST, HIGHEST)


static func keep() -> void:
	if DisplayServer.get_name() == "headless":
		return
	var file := ConfigFile.new()
	for kind: String in tried:
		file.set_value("levels", kind, tried[kind])
	file.save(FILE)


static func clear() -> void:
	tried.clear()
	keep()


# Everything that differs from the game's own levels, ready to send.
static func numbers() -> String:
	var parts: Array[String] = []
	for kind: String in LEVELS:
		if at_rest(kind) != LEVELS[kind]:
			parts.append("%s %+d" % [kind, at_rest(kind)])
	return "Sound desk: " + (", ".join(parts) if not parts.is_empty() else "no changes")


static func at_rest(kind: String) -> float:
	return tried.get(kind, LEVELS[kind])
