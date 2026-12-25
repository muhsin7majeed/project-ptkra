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
		var space: PhysicsDirectSpaceState3D = world.get_world_3d().direct_space_state
		var colors: PackedColorArray = world.get_node("NetworkRoad").mesh.surface_get_arrays(0)[Mesh.ARRAY_COLOR]
		var middle: int = layout.bridges[0].index
		for i in [middle - 24, middle, middle + 24, layout.bridges[1].index]:
			check((colors[i * 6].a > 0.95) == career, "Wrong asphalt coverage at %d (career=%s)." % [i, career])
		for bridge in layout.bridges:
			var improved: bool = career and bridge.index == middle
			var span := 23 if improved else 1
			for i in range(bridge.index - span, bridge.index + span):
				var point: Vector3 = layout.ring[i].lerp(layout.ring[i + 1], 0.5)
				var across: Vector3 = layout.lateral(layout.ring, i, true).slerp(layout.lateral(layout.ring, i + 1, true), 0.5)
				for side in [-1.0, 1.0]:
					var outward: Vector3 = across * side
					for height in [0.10, 0.67, 0.96]:
						var start: Vector3 = point + Vector3.UP * height
						var hit := space.intersect_ray(PhysicsRayQueryParameters3D.create(start, start + outward * (layout.widths[i] + 0.5)))
						# The divided highway has a low median on its bridges.
						if career and layout.widths[i] > 7.0 and height < 0.3:
							continue
						if career:
							check(not hit.is_empty() and absf(start.distance_to(hit.position) - layout.widths[i] + 0.10) < 0.03, "Barrier gap or reduced clearance: %d side %d height %.2f" % [i, side, height])
						elif height != 0.67:
							check(hit.is_empty(), "Changed a comparison rail at %d." % i)
					if improved:
						var lane := point + outward * 2.70
						var road := space.intersect_ray(PhysicsRayQueryParameters3D.create(lane + Vector3.UP, lane - Vector3.UP))
						check(not road.is_empty() and road.collider.get_parent().name == &"NetworkRoad" and road.collider.get_parent().get_meta(&"grip") == 1.0, "Deck blocked at %d." % i)
		world.free()
	if not failed:
		print("Kumarakodi passed: textured approaches, continuous barriers, clear lanes, comparison bridges unchanged.")
	quit(int(failed))


func check(ok: bool, message: String) -> void:
	if not ok:
		printerr(message)
		failed = true
