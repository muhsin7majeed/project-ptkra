extends SceneTree

# Every shipped asset must be named in a SOURCE.md, and every source in CREDITS.md.
const CHECKED := ["glb", "obj", "png", "jpg", "ogg", "wav", "ttf", "json"]
const OUR_OWN := ["res://assets/android/icon.png", "res://assets/android/foreground.png", "res://assets/android/background.png", "res://assets/title/logo.png", "res://assets/title/icon.png", "res://assets/title/splash.png"]
const NOT_WORKS := ["creativecommons.org", "openfontlicense.org", "opendatacommons.org", "/license", "/copyright", "api.openstreetmap", "/sites/default/", "sketchfab.com/bhagathartworks", "sketchfab.com/comrade1280", "sketchfab.com/DanielZhabotinsky", "sketchfab.com/nayanpachori19", "sketchfab.com/R3indeer"]
var failed := false
var credits := FileAccess.get_file_as_string("res://CREDITS.md")
var files := 0
var links := {}


func _initialize() -> void:
	scan("res://assets", "")
	for link: String in links:
		check(link in credits, "CREDITS.md does not list %s." % link)
	check(files > 80 and links.size() > 35, "The check looked at too little: %d files, %d links." % [files, links.size()])
	if not failed:
		print("Credits passed: %d asset files and %d sources." % [files, links.size()])
	quit(int(failed))


func scan(folder: String, notes: String) -> void:
	if FileAccess.file_exists(folder + "/SOURCE.md"):
		notes += FileAccess.get_file_as_string(folder + "/SOURCE.md")
		var finder := RegEx.create_from_string("https?://[^)\\s]+")
		for found in finder.search_all(notes):
			var link := found.get_string()
			if not NOT_WORKS.any(func(part: String) -> bool: return part in link):
				links[link] = true
	var names := DirAccess.get_files_at(folder)
	for file in names:
		var path := folder + "/" + file
		if not file.get_extension() in CHECKED or path in OUR_OWN:
			continue
		files += 1
		check(named(file, names, notes), "%s has no credit in a SOURCE.md." % path)
	for inner in DirAccess.get_directories_at(folder):
		scan(folder + "/" + inner, notes)


func named(file: String, names: PackedStringArray, notes: String) -> bool:
	var base := file.get_basename()
	if file in notes:
		return true
	var numbered := RegEx.create_from_string("^(.+)_\\d+$").search(base)
	if numbered:
		# Textures the importer unpacks from a credited model, or a listed series.
		var parent := numbered.get_string(1)
		return parent + "_*" in notes or (parent + ".glb" in names and parent + ".glb" in notes)
	return base.ends_with("_far") and "*_far.png" in notes


func check(ok: bool, message: String) -> void:
	if not ok:
		failed = true
		printerr(message)
