extends SceneTree

var failed := false


func _initialize() -> void:
	call_deferred("run")


func run() -> void:
	var world := preload("res://scenes/world/north_alappuzha.tscn").instantiate()
	world.career_mode = true
	root.add_child(world)
	await physics_frame
	await physics_frame
	var layout = world.layout
	if not world.has_node("CoastalPocketRoad") or not world.has_node("GravelSpur"):
		printerr("The northern district needs a coastal pocket loop and a gravel spur.")
		quit(1)
		return
	var coast: PackedVector3Array = layout.coastal_pocket
	var spur: PackedVector3Array = layout.gravel_spur
	check(layout.ring.has(coast[0]) and layout.ring.has(coast[-1]), "The coastal branch must rejoin the ring at both real junctions.")
	check(layout.connector.has(spur[0]) and not layout.connector.has(spur[-1]), "The gravel spur must start on the connector and end separately.")
	for road in [coast, spur]:
		for point: Vector3 in road:
			var hit := ground_at(world, point)
			check(hit in [&"NetworkRoad", &"CoastalPocketRoad", &"GravelSpur"], "Road or junction has no supporting surface near %s." % point)
	for i in 8:
		var offset := Vector3(5.0, 0.0, 0.0).rotated(Vector3.UP, i * TAU / 8.0)
		check(ground_at(world, spur[-1] + offset) == &"GravelSpur", "The spur needs room to turn on gravel.")
	var drop: Transform3D = world.get_node("TaxiFares").trip.dropoff_bay
	for x: float in [-0.8, 0.8]:
		for z: float in [-2.0, 2.0]:
			check(ground_at(world, drop * Vector3(x, 0.0, z)) == &"CoastalPocketRoad", "The career drop-off must park on the side road.")
	check(world.get_node("GravelSpur").get_meta(&"grip") < 0.8, "The gravel spur must have loose grip.")
	check(world.get_node("TaxiFares").map.branches.size() == 2, "The route map must show both branches.")
	if not failed:
		print("Pocket roads check passed (junctions, road support, gravel turnaround, coastal fare bay and map).")
	quit(int(failed))


func ground_at(world: Node3D, point: Vector3) -> StringName:
	var ray := PhysicsRayQueryParameters3D.create(point + Vector3.UP * 0.65, point - Vector3.UP * 0.65)
	ray.exclude = [world.get_node("Car").get_rid()]
	var hit := world.get_world_3d().direct_space_state.intersect_ray(ray)
	if hit.is_empty() or absf(hit.position.y - point.y) > 0.09:
		return &""
	return hit.collider.get_parent().name


func check(condition: bool, message: String) -> void:
	if not condition:
		failed = true
		printerr(message)
