extends SceneTree

var failed := false


func _initialize() -> void:
	call_deferred("run")


func run() -> void:
	var world := preload("res://scenes/world/north_alappuzha.tscn").instantiate()
	world.get_node("Audio").free()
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
	for surface: String in ["NetworkRoad", "Verge"]:
		var material := world.get_node(surface).get_active_material(0) as ShaderMaterial
		check(material != null and material.get_shader_parameter("detail_albedo") is Texture2D, "The pilot needs sourced textures on %s." % surface)
	var grass := world.get_node_or_null("PickupGrass") as MultiMeshInstance3D
	check(grass != null and grass.multimesh.instance_count > 0 and grass.material_override.albedo_texture != null, "The road verge needs instanced textured grass.")
	for pattern in ["PickupPalms*", "CoastalShrubs*"]:
		var groups := world.find_children(pattern, "MultiMeshInstance3D", false, false)
		check(groups.size() > 1, "Split %s into local batches." % pattern)
		for group: MultiMeshInstance3D in groups:
			check(group.multimesh.instance_count > 0 and group.material_override.albedo_texture != null, "Empty or untextured grove.")
			check(group.visibility_range_end > 0.0 and group.visibility_range_end_margin > 0.0, "Unlimited grove draw distance: %s" % group.name)
			for i in group.multimesh.instance_count:
				var base := group.multimesh.get_instance_transform(i).origin
				check(not world.reserved_for_branch(base, 0.0), "Plant on the pocket road at %s." % base)
	var lots := detail.get_node_or_null("CoastalLots")
	if lots == null:
		printerr("Missing sourced frontage between registration and Thottappally Lane.")
		quit(1)
		return
	var ground := world.get_node("Ground").material_override as ShaderMaterial
	check(ground != null and ground.get_shader_parameter("grass") is Texture2D, "Career yards need textured ground.")
	var bays: Array[Transform3D] = [world.registration_bay, world.bay_at(world.CAREER_PICKUP), world.pocket_dropoff_bay()]
	var clumps: Array[Transform3D] = world.pickup_grass_transforms()
	check(clumps.size() == grass.multimesh.instance_count, "Grass placement changed between builds.")
	var variants := {}
	for lot: Node3D in lots.get_children():
		variants[lot.get_child(0).scene_file_path] = true
		for path: MeshInstance3D in lot.find_children("*", "MeshInstance3D", false, false):
			var footprint := (path.transform * path.get_aabb()).grow(0.32)
			for clump in clumps:
				check(not footprint.has_point(lot.to_local(clump.origin)), "Grass on driveway at %s." % lot.name)
		for mesh: MeshInstance3D in lot.get_child(0).find_children("*", "MeshInstance3D", true, false):
			var facade := mesh.get_active_material(0) as BaseMaterial3D
			check(facade != null and facade.albedo_texture != null and facade.shading_mode != BaseMaterial3D.SHADING_MODE_UNSHADED, "%s needs a textured, lit facade." % lot.name)
			var bounds := mesh.global_transform * mesh.get_aabb()
			for i in range(10, 200):
				var road: Vector3 = world.layout.ring[i]
				check(not bounds.grow(world.layout.widths[i] + 0.75).has_point(road), "%s obstructs road at %d" % [lot.name, i])
			for point: Vector3 in world.layout.coastal_pocket:
				check(not bounds.grow(2.9).has_point(point), "%s obstructs the lane" % lot.name)
			for bay in bays:
				for z in [-4, 0, 4]:
					check(not bounds.grow(2.5).has_point(bay * Vector3(-1, 0, z)), "%s obstructs bay access" % lot.name)
	check(variants.size() >= 3, "Use varied sourced frontage.")
	var rebuilt := detail.get_script().new() as Node3D
	world.add_child(rebuilt)
	rebuilt.decorate(world.registration_bay, world.bay_at(world.CAREER_PICKUP), world.LAND_Y, world.layout)
	for lot: Node3D in lots.get_children():
		var other := rebuilt.get_node("CoastalLots/" + str(lot.name)) as Node3D
		check(lot.transform == other.transform, "Rebuilding moved %s." % lot.name)
	rebuilt.free()
	bays.pop_back()
	for bay in bays:
		for z: float in [-8.0, -2.5, 0.0, 2.5, 8.0]:
			for x: float in [-0.85, 0.85, 2.1, 5.0]:
				var point := bay * Vector3(x, 0.0, z)
				var query := PhysicsRayQueryParameters3D.create(point + Vector3.UP * 2.0, point - Vector3.UP)
				query.exclude = [world.get_node("Car").get_rid()]
				var hit: Dictionary = world.get_world_3d().direct_space_state.intersect_ray(query)
				check(not hit.is_empty() and hit.collider.get_parent().name == &"NetworkRoad" and hit.collider.get_parent().get_meta(&"grip") == 1.0, "The road and bay must stay clear at %s." % point)
	var free_drive := preload("res://scenes/world/north_alappuzha.tscn").instantiate()
	free_drive.get_node("Audio").free()
	root.add_child(free_drive)
	check(not free_drive.has_node("FirstPickupDetail"), "The reference stretch must stay scoped to the career for now.")
	world.queue_free()
	free_drive.queue_free()
	await process_frame
	await process_frame
	if not failed:
		print("First pickup detail check passed (sourced surfaces and grass, two landmarks, clear bays and lanes, unchanged grip, career only).")
	quit(int(failed))


func check(condition: bool, message: String) -> void:
	if not condition:
		failed = true
		printerr(message)
