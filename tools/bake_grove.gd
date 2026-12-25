extends SceneTree

# Works out where every plant and home goes and saves it. Run after changing the
# lanes, the layout or the planting rules: godot --headless --path . -s tools/bake_grove.gd
const Grove := preload("res://scenes/world/grove.gd")


func _initialize() -> void:
	call_deferred("run")


func run() -> void:
	if FileAccess.file_exists(Grove.SAVED):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(Grove.SAVED))
	var began := Time.get_ticks_msec()
	var world := preload("res://scenes/world/north_alappuzha.tscn").instantiate()
	world.get_node("Audio").free()
	world.career_mode = true
	root.add_child(world)
	var data: Resource = world.get_node("Grove").data
	var error := ResourceSaver.save(data, Grove.SAVED, ResourceSaver.FLAG_COMPRESS)
	var total := 0
	for cell: Dictionary in data.near.values():
		for rows: PackedFloat32Array in cell.values():
			total += rows.size() / 12
	print("Saved %d plants and %d homes in %d areas (%s, %.1f s, %.1f MB)." % [total, data.homes.size(), data.near.size(), error_string(error), (Time.get_ticks_msec() - began) / 1000.0, FileAccess.get_file_as_bytes(Grove.SAVED).size() / 1e6])
	world.free()
	quit(error)
