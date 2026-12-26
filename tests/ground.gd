extends SceneTree

# Solid ground everywhere, nothing planted on a road, trees and poles that stop
# a car, and a safe place to set a lost car down.
var failed := false


func _initialize() -> void:
	call_deferred("run")


func run() -> void:
	var world := preload("res://scenes/world/north_alappuzha.tscn").instantiate()
	world.get_node("Audio").free()
	world.vehicle_scene = preload("res://scenes/vehicle/hatchback.tscn")
	world.career_mode = true
	root.add_child(world)
	var car: RigidBody3D = world.get_node("Car")
	car.freeze = true
	await physics_frame
	await physics_frame
	var layout = world.layout
	var space: PhysicsDirectSpaceState3D = world.get_world_3d().direct_space_state
	var bounds := Rect2(layout.boundary[0], Vector2.ZERO)
	for corner: Vector2 in layout.boundary:
		bounds = bounds.expand(corner)
	var checked := 0
	for x in range(int(bounds.position.x), int(bounds.end.x), 9):
		for z in range(int(bounds.position.y), int(bounds.end.y), 9):
			if Geometry2D.is_point_in_polygon(Vector2(x, z), layout.boundary):
				checked += 1
				check(not space.intersect_ray(PhysicsRayQueryParameters3D.create(Vector3(x, 30, z), Vector3(x, -3, z))).is_empty(), "No ground at %d, %d." % [x, z])
	check(checked > 15000, "Only %d places were checked." % checked)
	# Trees are planted from saved positions; look under each one.
	var grove: Node3D = world.get_node("Grove")
	var trees := 0
	var target := Vector3.INF
	for cell: Vector2i in grove.data.near.keys():
		for kind: String in grove.data.near[cell]:
			var rows: PackedFloat32Array = grove.data.near[cell][kind]
			for i in range(0, rows.size(), 12):
				var foot := Vector3(rows[i + 3], rows[i + 7], rows[i + 11])
				trees += 1
				var below: Dictionary = space.intersect_ray(PhysicsRayQueryParameters3D.create(foot + Vector3.UP * 1.5, foot + Vector3.DOWN))
				if not below.is_empty():
					check(not str(below.collider.get_parent().name) in ["NetworkRoad", "LaneRoads", "DirtLanes", "CoastalPocketRoad", "GravelSpur"], "A %s grows on a road at %s." % [kind, foot])
				if target == Vector3.INF and kind == "shade" and foot.distance_to(layout.ring[1000]) < 40.0 and clear_run(foot, grove, layout):
					target = foot
	check(target != Vector3.INF, "No tree to drive into.")
	# Roads that leave the loop keep their own space clear of older planting.
	for group: MultiMeshInstance3D in world.find_children("PickupPalms*", "MultiMeshInstance3D", false, false) + world.find_children("CoastalShrubs*", "MultiMeshInstance3D", false, false):
		for i in group.multimesh.instance_count:
			check(DisplayServer.get_name() == "headless" or not world.on_exit(group.multimesh.get_instance_transform(i).origin, 0.0), "A palm stands on a road out.")
	if target != Vector3.INF:
		await hit(car, target, "tree")
	await hit(car, world.get_node("Roadside").pole_feet[60], "pole")
	# A car that sinks or falls comes back on the nearest road, not at the start.
	for spot: Vector3 in [Vector3(1500, -3, 600), Vector3(-200, -3, 180), Vector3(1880, -3, 300)]:
		car.global_transform = Transform3D(Basis.IDENTITY, spot)
		await physics_frame
		await physics_frame
		await physics_frame
		var here := car.global_position
		check(here.y > 0.0 and Vector2(here.x - spot.x, here.z - spot.z).length() < 160.0, "A lost car was set down at %s, far from %s." % [here, spot])
	world.free()
	if not failed:
		print("Ground passed: %d places are solid, %d plants keep off the roads, trees and poles stop the car, and lost cars return to a nearby road." % [checked, trees])
	quit(int(failed))


# A straight 9 m approach from the west without other trunks or lanes.
func clear_run(foot: Vector3, grove: Node3D, layout: RefCounted) -> bool:
	for step in range(3, 10):
		var at := foot - Vector3(step, 0, 0)
		if layout.is_wet(Vector2(at.x, at.z)):
			return false
		for x in range(-1, 2):
			for z in range(-1, 2):
				var cell := Vector2i(floori(at.x / grove.CELL) + x, floori(at.z / grove.CELL) + z)
				for kind: String in grove.data.near.get(cell, {}):
					if not grove.Kit.KINDS[kind].has("trunk"):
						continue
					var rows: PackedFloat32Array = grove.data.near[cell][kind]
					for i in range(0, rows.size(), 12):
						if Vector2(rows[i + 3] - at.x, rows[i + 11] - at.z).length() < 1.9:
							return false
	return true


func hit(car: RigidBody3D, foot: Vector3, what: String) -> void:
	var start := foot - Vector3(7.0, -0.15, 0)
	car.freeze = false
	car.spawn = Transform3D(Basis(Vector3.UP, PI * 0.5), start)
	car.reset_pending = true
	await physics_frame
	await physics_frame
	for i in 10:
		await physics_frame
	car.linear_velocity = Vector3(13, 0, 0)
	for i in 60:
		await physics_frame
	check(car.global_position.x < foot.x + 0.6 or absf(car.global_position.z - foot.z) > 0.8, "The car drove through a %s: %s past %s." % [what, car.global_position, foot])


func check(ok: bool, message: String) -> void:
	if not ok:
		failed = true
		printerr(message)
