extends SceneTree

var failed := false


func _initialize() -> void:
	call_deferred("run")


func run() -> void:
	var world := preload("res://scenes/world/north_alappuzha.tscn").instantiate()
	world.career_mode = true
	world.needs_registration = true
	root.add_child(world)
	await physics_frame
	await physics_frame
	var detail := world.get_node_or_null("FirstPickupDetail")
	if detail == null:
		printerr("The career opening has no roadside landmarks.")
		quit(1)
		return
	check(detail.has_node("RegistrationOffice") and detail.has_node("TeaShop"), "Both bays need a distinct landmark.")
	var bays: Array[Transform3D] = [world.registration_bay, world.bay_at(world.CAREER_PICKUP)]
	for bay in bays:
		for z: float in [-8.0, -2.5, 0.0, 2.5, 8.0]:
			for x: float in [-0.85, 0.85, 2.1, 5.0]:
				var point := bay * Vector3(x, 0.0, z)
				var query := PhysicsRayQueryParameters3D.create(point + Vector3.UP * 2.0, point - Vector3.UP)
				query.exclude = [world.get_node("Car").get_rid()]
				var hit: Dictionary = world.get_world_3d().direct_space_state.intersect_ray(query)
				check(not hit.is_empty() and hit.collider.get_parent().name == &"NetworkRoad" and hit.collider.get_parent().get_meta(&"grip") == 1.0, "The road and bay must stay clear at %s." % point)
	var free_drive := preload("res://scenes/world/north_alappuzha.tscn").instantiate()
	root.add_child(free_drive)
	check(not free_drive.has_node("FirstPickupDetail"), "The reference stretch must stay scoped to the career for now.")
	if not failed:
		print("First pickup detail check passed (two landmarks, clear asphalt bays and lanes, unchanged grip, career only).")
	quit(int(failed))


func check(condition: bool, message: String) -> void:
	if not condition:
		failed = true
		printerr(message)
