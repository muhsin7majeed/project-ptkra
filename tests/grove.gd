extends SceneTree

const Grove := preload("res://scenes/world/grove.gd")
var failed := false


func _initialize() -> void:
	call_deferred("run")


func run() -> void:
	var saved: Resource = load(Grove.SAVED)
	check(saved != null and saved.stamp == Grove.stamp(), "Plant positions are out of date. Run tools/bake_grove.gd.")
	var world := preload("res://scenes/world/north_alappuzha.tscn").instantiate()
	world.get_node("Audio").free()
	world.career_mode = true
	root.add_child(world)
	var car: RigidBody3D = world.get_node("Car")
	car.freeze = true
	var grove: Node3D = world.get_node("Grove")
	var layout = world.layout
	await process_frame
	await process_frame
	check(grove.chunks.size() > 8 and grove.homes_out.size() > 3, "The start must have its close detail straight away.")
	# Nothing stands on a road or in a river, anywhere on the map.
	var plants := 0
	for cell: Vector2i in grove.data.near:
		for kind: String in grove.data.near[cell]:
			var rows: PackedFloat32Array = grove.data.near[cell][kind]
			for i in range(0, rows.size(), 12):
				var site := Vector3(rows[i + 3], 0, rows[i + 11])
				plants += 1
				check(layout.lane_gap(site) > layout.LANE_HALF_WIDTH + 0.5, "A %s grows on a lane at %s." % [kind, site])
				if plants % 9 == 0:
					var near: int = layout.nearest_index(site)
					check(Vector2(site.x - layout.ring[near].x, site.z - layout.ring[near].z).length() > layout.widths[near], "A %s grows on the main road at %s." % [kind, site])
					check(not layout.in_deep_water(Vector2(site.x, site.z)), "A %s grows in the river at %s." % [kind, site])
	check(plants > 60000, "Only %d plants on the whole map." % plants)
	for pose: Transform3D in grove.data.homes:
		check(layout.lane_gap(pose.origin) > layout.LANE_HALF_WIDTH + 3.0, "A home blocks a lane at %s." % pose.origin)
	# At the fastest car's top speed, detail is always ready before it can be seen.
	var i := 1300.0
	car.global_position = layout.ring[1300]
	await process_frame
	await process_frame
	var most := 0
	for frame in 420:
		i += 148.0 / 3.6 / 60.0 / layout.spacing
		car.global_position = layout.ring[int(i)]
		await process_frame
		most = maxi(most, grove.chunks.size())
		var here := Vector2(car.global_position.x, car.global_position.z)
		for cell: Vector2i in grove.data.near:
			var middle: Vector2 = (Vector2(cell) + Vector2(0.5, 0.5)) * Grove.CELL
			if middle.distance_to(here) < 72.0:
				check(grove.chunks.has(cell), "Close detail is late at top speed near %s." % middle)
	check(most < 60, "Too much close detail is kept: %d areas." % most)
	world.free()
	if not failed:
		print("Grove passed: %d plants and %d homes, clear roads, and detail ready at top speed." % [plants, saved.homes.size()])
	quit(int(failed))


func check(ok: bool, message: String) -> void:
	if not ok:
		failed = true
		printerr(message)
