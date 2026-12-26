extends RefCounted

# Shared by the checks: a career that is already past its opening.
static func career(tree: SceneTree, path: String, registered := false) -> Node:
	for extra in ["", ".tmp"]:
		DirAccess.remove_absolute(path + extra)
	var scene = load("res://scenes/career/career.tscn").instantiate()
	scene.save_path = path
	tree.root.add_child(scene)
	scene.start_drive()
	scene.intro.finish()
	scene.licence.name_box.text = "Test Driver"
	scene.licence.submit()
	scene.showroom.act()
	if registered:
		scene.register_car()
	return scene


static func clean(path: String) -> void:
	for extra in ["", ".old", ".tmp"]:
		DirAccess.remove_absolute(path + extra)
