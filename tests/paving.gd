extends SceneTree

# Paved places must carry the car themselves. A surface built facing down looks
# right but lets the car sink to the ground below, so this checks what is
# touched, then drives the test yard and every forecourt.
var failed := false
var world: Node3D
var car: RigidBody3D
var places: Node3D


func _initialize() -> void:
	call_deferred("run")


func run() -> void:
	world = load("res://scenes/world/north_alappuzha.tscn").instantiate()
	world.get_node("Audio").free()
	world.car_choice = {"id": "ace", "registered": true}
	world.career_mode = true
	root.add_child(world)
	world.get_node("TaxiFares").set_physics_process(false)
	car = world.get_node("Car")
	places = world.get_node("Places")
	await physics_frame
	await physics_frame
	# No solid floor in the world may face down.
	for shape: CollisionShape3D in world.find_children("*", "CollisionShape3D", true, false):
		var holder := shape.get_parent().get_parent()
		if not shape.shape is ConcavePolygonShape3D or not holder.has_meta(&"grip") or places.is_ancestor_of(holder):
			continue
		var faces: PackedVector3Array = shape.shape.get_faces()
		var up := 0.0
		var down := 0.0
		for i in range(0, faces.size(), 3):
			var normal := (faces[i + 2] - faces[i]).cross(faces[i + 1] - faces[i]) * 0.5
			up += maxf(normal.y, 0.0)
			down += maxf(-normal.y, 0.0)
		check(up + down < 1.0 or down < up * 0.01, "%s has %.0f m² facing down." % [holder.name, down])
	var space := world.get_world_3d().direct_space_state
	var frame: Transform3D = world.layout.sites[0].frame
	for spot: Array in [[Vector3(-8, 3, -12), "SitePaving", 0.05], [Vector3(-4, 3, -60), "YardAsphalt", 0.05], [Vector3(14, 3, -66), "YardAsphalt", 1.35], [Vector3(10, 3, -100), "YardDirt", 0.05]]:
		var hit := space.intersect_ray(PhysicsRayQueryParameters3D.create(frame * spot[0], frame * spot[0] - Vector3.UP * 5.0))
		check(not hit.is_empty() and hit.collider.get_parent().name == spot[1] and absf((frame.affine_inverse() * hit.position).y - spot[2]) < 0.03, "The car would not stand on %s." % spot[1])
	await drive_yard(frame)
	# In from the road and into the petrol bay, without hitting anything.
	for bay: Transform3D in places.pumps:
		var body := BoxShape3D.new()
		body.size = Vector3(2.1, 1.0, 4.4)
		var query := PhysicsShapeQueryParameters3D.new()
		query.shape = body
		query.transform = bay * Transform3D(Basis.IDENTITY, Vector3.UP * 0.85)
		query.exclude = [car.get_rid()]
		check(space.intersect_shape(query).is_empty(), "Something stands in the petrol bay at %s." % bay.origin)
	for site: Dictionary in world.layout.sites:
		if site.id in ["dealer", "restaurant"] or str(site.id).begins_with("petrol"):
			await pull_in(site)
	world.free()
	if not failed:
		print("Paving passed: every floor faces up, the ramp and cones work, and forecourts are smooth to drive onto.")
	quit(int(failed))


func drive_yard(frame: Transform3D) -> void:
	# A circle on asphalt: all wheels down, no loose surface, no bounce.
	car.spawn = places.yard_start
	var result := await go(240, 8.0, 0.5)
	check(result.loose == 0, "The yard's asphalt counts as loose ground.")
	check(result.lifted == 0 and result.bounce < 1.5, "Turning in the yard bounces the car: %.1f m/s²." % result.bounce)
	# Over the slope, straight down the middle.
	car.spawn = frame * Transform3D(Basis(Vector3.UP, PI), Vector3(14, 0.2, -44.5))
	result = await go(420, 7.0, 0.0, 14.0)
	check(result.highest - result.lowest > 1.1, "The car never climbed the slope: %.2f m." % (result.highest - result.lowest))
	check((frame.affine_inverse() * car.global_position).z < -80.0, "The car did not get over the slope.")
	check(result.bounce < 9.0, "The slope throws the car: %.1f m/s²." % result.bounce)
	# Rough ground is loose, and shakes the car more than asphalt.
	car.spawn = frame * Transform3D(Basis(Vector3.UP, PI), Vector3(12, 0.2, -93.0))
	result = await go(110, 6.0, 0.0)
	check(result.loose > 0, "The rough patch feels like asphalt.")
	# R puts the car back in the yard, not on the road outside.
	Input.action_press(&"drive_reset")
	for i in 4:
		await physics_frame
	Input.action_release(&"drive_reset")
	check(places.in_yard(car.global_position) and car.global_position.distance_to(places.yard_start.origin) < 3.0, "R takes the car out of the test yard.")
	# Cones fall over and can be set up again.
	places.stand_cones()
	car.spawn = frame * Transform3D(Basis(Vector3.UP, PI), Vector3(-12, 0.2, -47.0))
	await go(280, 9.0, 0.0)
	var moved: int = places.cones.filter(func(cone: RigidBody3D) -> bool: return cone.transform.origin.distance_to(places.cone_homes[places.cones.find(cone)].origin) > 0.4).size()
	check(moved >= 1, "Cones must give way.")
	places.stand_cones()
	check(places.cones[0].transform.is_equal_approx(places.cone_homes[0]), "Cones must stand again for the next test.")


func pull_in(site: Dictionary) -> void:
	# From the edge of the road, straight onto the forecourt.
	car.spawn = site.frame * Transform3D(Basis(Vector3.UP, PI), Vector3(-9.0 if site.id == "dealer" else 9.0, 0.5, 3.0))
	var result := await go(200, 4.0, 0.0)
	check(result.bounce < 9.0, "Pulling into %s jolts the car: %.1f m/s²." % [site.id, result.bounce])
	var hit := world.get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(car.global_position + Vector3.UP, car.global_position + Vector3.DOWN, 1, [car.get_rid()]))
	check(not hit.is_empty() and hit.collider.get_parent().name == "SitePaving", "The car isn't on the paving at %s." % site.id)


# Drives from the spawn point. A fixed line keeps the car on one X of the yard.
func go(frames: int, speed: float, steer: float, line := INF) -> Dictionary:
	car.reset_pending = true
	for i in 45:
		await physics_frame
	var result := {"loose": 0, "lifted": 0, "bounce": 0.0, "highest": -INF, "lowest": INF}
	var before := car.linear_velocity.y
	var frame: Transform3D = world.layout.sites[0].frame
	for i in frames:
		var turn := steer
		if line != INF:
			# The car faces away from the road, so its left is the yard's -X.
			turn = clampf(((frame.affine_inverse() * car.global_position).x - line) * 0.3 - (frame.basis.inverse() * car.linear_velocity).x * -0.15, -0.5, 0.5)
		press(&"drive_left", maxf(turn, 0.0))
		press(&"drive_right", maxf(-turn, 0.0))
		press(&"drive_accelerate", clampf((speed - car.linear_velocity.length()) * 0.5, 0.0, 1.0))
		await physics_frame
		if i > 30:
			result.loose += car.loose_wheels
			result.lifted += 4 - car.grounded_wheels
			result.bounce = maxf(result.bounce, absf(car.linear_velocity.y - before) * 60.0)
		result.highest = maxf(result.highest, car.global_position.y)
		result.lowest = minf(result.lowest, car.global_position.y)
		before = car.linear_velocity.y
	for action: StringName in [&"drive_left", &"drive_right", &"drive_accelerate"]:
		Input.action_release(action)
	return result


func press(action: StringName, strength: float) -> void:
	if strength > 0.01:
		Input.action_press(action, strength)
	else:
		Input.action_release(action)


func check(ok: bool, message: String) -> void:
	if not ok:
		failed = true
		printerr(message)
