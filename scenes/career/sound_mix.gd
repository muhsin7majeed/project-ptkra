extends RefCounted

# How loud every kind of sound is, in decibels on top of its usual level. The sound
# desk changes these while driving; numbers the owner likes are written here.
const LEVELS := {
	"engine": 0.0, "turbo and crackle": 0.0, "road": 0.0, "gravel": 0.0, "squeal": 0.0, "potholes": 0.0, "crashes": 0.0, "horn": 0.0, "indicator": 0.0,
	"traffic engines": 0.0, "traffic horns": 0.0,
	"birds": 0.0, "insects": 0.0, "wind": 0.0, "sea": 0.0, "river": 0.0, "rain": 0.0, "rain on roof": 0.0, "thunder": 0.0,
	"phone": 0.0, "menus": 0.0, "radio": 0.0,
}
const FILE := "user://sound_desk.cfg"

static var tried := {} # What the desk has changed.
static var solo := ""


static func at(kind: String) -> float:
	if solo != "" and solo != kind:
		return -80.0
	return tried.get(kind, LEVELS[kind])


static func put(kind: String, level: float) -> void:
	tried[kind] = level
	keep()


static func restore() -> void:
	var file := ConfigFile.new()
	if DisplayServer.get_name() == "headless" or file.load(FILE) != OK:
		return
	for kind: String in LEVELS:
		var level: Variant = file.get_value("levels", kind, null)
		if level is float and is_finite(level):
			tried[kind] = clampf(level, -30.0, 15.0)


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
