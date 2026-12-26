extends SceneTree

var failed := false


func _initialize() -> void:
	call_deferred("run")


func run() -> void:
	for career in [true, false]:
		var world := preload("res://scenes/world/north_alappuzha.tscn").instantiate()
		world.get_node("Audio").free()
		world.career_mode = career
		root.add_child(world)
		await physics_frame
		await physics_frame
		var layout = world.layout
		var road: PackedVector3Array = layout.connector
		var colors: PackedColorArray = world.get_node("NetworkRoad").mesh.surface_get_arrays(0)[Mesh.ARRAY_COLOR]
		for i in [19, layout.gravel_junction, 195, 256, 370]:
			check((colors[(layout.ring.size() + i) * 6].a > 0.95) == career, "Unexpected road detail at connector %d (career=%s)." % [i, career])
		var village := world.get_node_or_null("Kanakaalipalam")
		check((village != null) == career, "Kanakaalipalam scenery belongs in career only.")
		if career and village:
			check(village.has_node("Shelter") and village.has_node("Bench"), "Missing sourced roadside furniture.")
			check(village.has_node("Lots") and village.get_node("Lots").get_child_count() >= 12, "Missing village frontage.")
			check(village.ponds.size() >= 3 and world.has_node("InlandPaddy"), "Missing ponds or field view.")
			check(world.has_node("InlandPonds") and world.get_node("InlandPonds").get_active_material(0) in world.weather.water, "Pond water ignores the time of day.")
			check_ponds(world, village)
			var space: PhysicsDirectSpaceState3D = world.get_world_3d().direct_space_state
			for i in range(1, road.size() - 1):
				var across: Vector3 = layout.lateral(road, i, false)
				for offset in [-2.1, 0.0, 2.1]:
					var site: Vector3 = road[i] + across * offset
					var hit := space.intersect_ray(PhysicsRayQueryParameters3D.create(site + Vector3.UP * 3.0, site - Vector3.UP))
					check(not hit.is_empty() and (hit.collider.get_parent().name == &"NetworkRoad" and hit.collider.get_parent().get_meta(&"grip") == 1.0 and absf(hit.position.y - site.y) < 0.005 or hit.collider.get_parent().name == &"SpeedHumps" and hit.position.y - site.y < 0.065), "Road blocked or changed at %d, offset %.1f." % [i, offset])
			for shape: CollisionShape3D in village.find_children("*", "CollisionShape3D", true, false):
				var bounds := AABB(-shape.shape.size * 0.5, shape.shape.size)
				for path in [road, layout.gravel_spur]:
					for point: Vector3 in path:
						var clearance := 8.0 if point == layout.gravel_spur[-1] else 3.4
						check(not bounds.grow(clearance).has_point(shape.to_local(point)), "Scenery too close to road: %s at %s." % [shape.get_path(), point])
			for group: MultiMeshInstance3D in world.find_children("Inland*", "MultiMeshInstance3D", false, false):
				check(group.visibility_range_end > 0.0 and group.material_override.albedo_texture != null, "Unbounded or untextured planting.")
				if DisplayServer.get_name() == "headless":
					continue
				for i in group.multimesh.instance_count:
					var base := group.multimesh.get_instance_transform(i).origin
					var nearest: Vector3 = road[layout.closest_index(road, base)]
					check(base.distance_to(nearest) > 3.4 and not world.reserved_for_branch(base, 0.0) and not village.on_driveway(base), "Plant obstructs access at %s." % base)
		world.free()
	if not failed:
		print("Kanakaalipalam passed: career frontage, ponds, lane grip, gravel access and turnaround.")
	quit(int(failed))


func check_ponds(world: Node3D, village: Node3D) -> void:
	var road: PackedVector3Array = world.layout.connector
	var space: PhysicsDirectSpaceState3D = world.get_world_3d().direct_space_state
	for pond: PackedVector2Array in village.ponds:
		var nearest := Vector3.ZERO
		var from := Vector3.ZERO
		var lowest := INF
		for corner in pond:
			var shore := Vector3(corner.x, world.LAND_Y, corner.y)
			var i: int = world.layout.closest_index(road, shore)
			var gap := Vector2(road[i].x, road[i].z).distance_to(corner)
			check(gap > 3.75, "Pond bank reaches the shoulder at %s." % shore)
			if gap < lowest:
				lowest = gap
				nearest = shore
				from = road[i]
		var hit := space.intersect_ray(PhysicsRayQueryParameters3D.create(from + Vector3.UP * 1.25, nearest + Vector3.UP * 0.3))
		check(hit.is_empty() or hit.collider == world.get_node("Car"), "Pond hidden from the road at %s." % nearest)
		for shape: CollisionShape3D in village.find_children("*", "CollisionShape3D", true, false):
			var half: Vector3 = shape.shape.size * 0.5
			var footprint := PackedVector2Array()
			for corner: Vector2 in [Vector2(-1, -1), Vector2(1, -1), Vector2(1, 1), Vector2(-1, 1)]:
				var point := shape.global_transform * Vector3(corner.x * half.x, 0, corner.y * half.z)
				footprint.append(Vector2(point.x, point.z))
			check(Geometry2D.intersect_polygons(footprint, pond).is_empty(), "%s stands in a pond." % shape.get_path())


func check(ok: bool, message: String) -> void:
	if not ok:
		failed = true
		printerr(message)
