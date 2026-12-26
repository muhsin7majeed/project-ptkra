extends SceneTree

var failed := false


func _initialize() -> void:
	call_deferred("run")


func run() -> void:
	var world := preload("res://scenes/world/north_alappuzha.tscn").instantiate()
	world.get_node("Audio").free()
	world.career_mode = true
	root.add_child(world)
	await physics_frame
	await physics_frame
	var layout = world.layout
	var side_scene := world.get_node_or_null("Roadside")
	if side_scene == null:
		printerr("Most of the loop has no sourced frontage.")
		quit(1)
		return
	for town: Dictionary in side_scene.TOWNS:
		check(side_scene.get_node(town.name).count >= 1, "%s has no shops." % town.name)
	check(side_scene.get_node("Pallana").count >= 12, "Pallana needs a continuous shop street.")
	check(world.get_node("Grove").data.homes.size() > 500, "Too few homes around the loop.")
	# Drive lanes stay clear at bumper height, all the way round.
	var space: PhysicsDirectSpaceState3D = world.get_world_3d().direct_space_state
	var car: RID = world.get_node("Car").get_rid()
	var narrowest := INF
	for i in layout.ring.size():
		var across: Vector3 = layout.lateral(layout.ring, i, true)
		var half: float = layout.paved[i]
		var next: Vector3 = layout.ring[(i + 1) % layout.ring.size()]
		for offset: float in [-half + 0.5, -half * 0.5, half * 0.5, half - 0.5]:
			var from: Vector3 = layout.ring[i] + across * offset
			var step: Vector3 = from + (next - layout.ring[i])
			var query := PhysicsRayQueryParameters3D.create(from + Vector3.UP * 0.55, step + Vector3.UP * 0.55, 1, [car])
			query.hit_from_inside = true
			check(space.intersect_ray(query).is_empty(), "Something stands in the road at %d, %.1f m." % [i, offset])
			var ground := space.intersect_ray(PhysicsRayQueryParameters3D.create(from + Vector3.UP * 0.5, from - Vector3.UP * 0.5, 1, [car]))
			check(not ground.is_empty() and ground.collider.get_parent().name == &"NetworkRoad", "No asphalt at %d, %.1f m." % [i, offset])
	for shape: CollisionShape3D in side_scene.find_children("*", "CollisionShape3D", true, false):
		var at := shape.global_position
		check(not layout.is_wet(Vector2(at.x, at.z)), "%s stands in water." % shape.get_path())
		var solid := AABB(-shape.shape.size * 0.5, shape.shape.size)
		for road: PackedVector3Array in [layout.connector, layout.coastal_pocket, layout.gravel_spur] + (layout.exits + layout.side_roads).map(func(item: Dictionary) -> PackedVector3Array: return item.points):
			var near: Vector3 = road[layout.closest_index(road, at)]
			check(not solid.grow(2.6).has_point(shape.to_local(near)), "%s blocks a side road." % shape.get_path())
	# The highway works: old road in the middle, room for machines beside it.
	var middle: int = (layout.junctions[2] + layout.ring.size()) / 2
	check(layout.widths[middle] > 8.0 and layout.widths[layout.junctions[2]] < 5.0, "NH66 must widen between its junctions.")
	check(layout.paved[middle] < 4.2 and world.has_node("HighwayWorks") and world.get_node("HighwaySite").props > 60, "NH66 needs its works.")
	for i: int in [layout.connector_junctions[1], world.FARE_STOPS[3]]:
		check(not world.get_node("HighwaySite").open_at(i, 1.0) and not world.get_node("HighwaySite").open_at(i, -1.0), "A wall closes the way in at %d." % i)
	# Boards and signs can be read from the road.
	var signs: Node3D = world.get_node("Signs")
	check(signs.placed > 60 and signs.missed.size() < 8, "%d signs, missing %s." % [signs.placed, signs.missed])
	for item: Array in signs.BOARDS:
		check(not item[3] in signs.missed, "No room for the board %s." % item[3])
	for inverse: Transform3D in world.sign_spots:
		var foot: Vector3 = inverse.affine_inverse().origin
		for from: float in [12.0, 24.0]:
			var i: int = layout.nearest_index(inverse.affine_inverse() * Vector3(0, 0, from))
			var driver: Vector3 = layout.ring[i] + Vector3.UP * 1.3
			var seen_sign := space.intersect_ray(PhysicsRayQueryParameters3D.create(driver, foot + Vector3.UP * 2.6, 1, [car]))
			check(seen_sign.is_empty(), "A sign at %s is hidden behind %s." % [foot, seen_sign.collider.get_path() if not seen_sign.is_empty() else ""])
	for town: Dictionary in side_scene.TOWNS:
		var seen := {}
		for board: Label3D in side_scene.get_node(town.name).find_children("*", "Label3D", true, false):
			check(not seen.has(board.text), "%s repeats a shop name." % town.name)
			seen[board.text] = true
	for shop: Label3D in side_scene.get_node("Pallana").find_children("*", "Label3D", true, false):
		check(shop.font.has_char(shop.text.unicode_at(0)), "Missing Malayalam glyphs.")
	if DisplayServer.get_name() != "headless":
		for group: MultiMeshInstance3D in world.find_children("Inland*", "MultiMeshInstance3D", false, false):
			for i in group.multimesh.instance_count:
				var base := group.multimesh.get_instance_transform(i).origin
				var near: int = layout.nearest_index(base)
				var gap: float = Vector2(base.x, base.z).distance_to(Vector2(layout.ring[near].x, layout.ring[near].z))
				check(gap > layout.widths[near] or gap < 0.1, "Plant on the road at %s." % base)
				check(not layout.in_deep_water(Vector2(base.x, base.z)), "Plant in the river at %s." % base)
	world.free()
	var plain := preload("res://scenes/world/north_alappuzha.tscn").instantiate()
	plain.get_node("Audio").free()
	root.add_child(plain)
	check(not plain.has_node("Roadside") and plain.layout.widths[1700] == 4.5, "The comparison loop must stay unchanged.")
	plain.free()
	if not failed:
		print("Roadside passed: towns, homes, divided NH66 and clear lanes around the loop.")
	quit(int(failed))


func check(ok: bool, message: String) -> void:
	if not ok:
		failed = true
		printerr(message)
