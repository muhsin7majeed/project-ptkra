extends SceneTree


func _initialize() -> void:
	call_deferred("run")


func run() -> void:
	var packed := load("res://scenes/world/north_alappuzha.tscn") as PackedScene
	if packed == null:
		printerr("Northern loop scene is missing.")
		quit(1)
		return
	var world := packed.instantiate() as Node3D
	root.add_child(world)
	await physics_frame
	await physics_frame
	var layout: RefCounted = world.get("layout")
	if layout == null or layout.length < 4000.0 or layout.length > 6000.0:
		printerr("Northern loop should have 4–6 km of closed road.")
		quit(1)
		return
	for water_name in ["ArabianSea", "Pallanayaar"]:
		var water := world.get_node(water_name) as MeshInstance3D
		if water.mesh.get_surface_count() == 0:
			printerr("Mapped water has no renderable surface: %s." % water_name)
			quit(1)
			return
	var space := world.get_world_3d().direct_space_state
	var car := world.get_node("Car") as RigidBody3D
	var ring: PackedVector3Array = layout.ring
	var connector: PackedVector3Array = layout.connector
	for point: Vector3 in ring:
		if not has_surface(space, car, point, &"NetworkRoad"):
			printerr("Missing or uneven circuit collision near %s." % point)
			quit(1)
			return
	for point: Vector3 in connector:
		if not has_surface(space, car, point, &"NetworkRoad"):
			printerr("Missing connector collision near %s." % point)
			quit(1)
			return
	if not ring.has(connector[0]) or not ring.has(connector[-1]):
		printerr("Connector endpoints should both meet the circuit.")
		quit(1)
		return
	var bridge_point: Vector3 = ring[layout.bridges[0].index]
	if bridge_point.y < 3.0 or not Geometry2D.is_point_in_polygon(Vector2(bridge_point.x, bridge_point.z), layout.river):
		printerr("Kumarakodi deck should cross above the mapped river.")
		quit(1)
		return
	for i in 80:
		await physics_frame
	if car.get("grounded_wheels") != 4:
		printerr("Quickstep did not settle at the northern spawn.")
		quit(1)
		return
	print("North loop check passed (%.0f m, %d circuit samples, %d connector samples, bridge deck and spawn)." % [layout.length, ring.size(), connector.size()])
	quit()


func has_surface(space: PhysicsDirectSpaceState3D, car: RigidBody3D, point: Vector3, surface: StringName) -> bool:
	var query := PhysicsRayQueryParameters3D.create(point + Vector3.UP * 0.7, point - Vector3.UP * 0.7, 1, [car.get_rid()])
	var hit := space.intersect_ray(query)
	return not hit.is_empty() and hit.collider.get_parent().name == surface and absf(hit.position.y - point.y) < 0.1
