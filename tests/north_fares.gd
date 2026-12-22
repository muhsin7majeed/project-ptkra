extends SceneTree

var failed := false


func _initialize() -> void:
	call_deferred("run")


func run() -> void:
	var world := preload("res://scenes/world/north_alappuzha.tscn").instantiate()
	root.add_child(world)
	var fares := world.get_node_or_null("TaxiFares")
	if fares == null:
		printerr("Alappuzha has no repeatable fares.")
		quit(1)
		return
	fares.set_physics_process(false)
	await physics_frame
	await physics_frame
	for stop: Transform3D in fares.bays:
		for offset: Vector3 in [Vector3.ZERO, Vector3(0.83, 0, 1.2), Vector3(-0.83, 0, -1.2)]:
			var point := stop * offset
			var query := PhysicsRayQueryParameters3D.create(point + Vector3.UP, point - Vector3.UP)
			query.exclude = [world.get_node("Car").get_rid()]
			var hit: Dictionary = world.get_world_3d().direct_space_state.intersect_ray(query)
			check(not hit.is_empty() and hit.collider.get_parent().name == &"NetworkRoad", "Missing asphalt at bay %s." % point)
	var first = fares.trip
	check(fares.balance == 0 and first.stage == 0 and fares.offer == 0, "A new session should offer the first pickup, with no earnings.")
	fares.advance(first.dropoff_bay.origin, 0.0, 1.0)
	check(first.stage == 0 and fares.balance == 0, "The destination must not pay before pickup.")
	board(fares)
	check(first.stage == 1 and fares.balance == 0, "Boarding must advance the fare without paying.")
	fares.advance(first.dropoff_bay.origin, 5.0, 1.0)
	check(fares.balance == 0, "Passing a drop-off at speed must not pay.")
	fares.advance(first.dropoff_bay.origin, 0.0, 1.0)
	fares.advance(first.dropoff_bay.origin, 0.0, 1.0)
	check(first.stage == 2 and fares.balance == 100 and first.passenger.visible, "The first drop-off must pay once and show the departing passenger.")
	fares.advance(first.dropoff_bay.origin, 0.0, 5.0)
	check(fares.offer == 1 and fares.trip.stage == 0 and fares.balance == 100, "After drop-off, offer the next job without reloading or paying again.")
	board(fares)
	check(fares.trip.stage == 1, "The next passenger must board without restarting.")
	var cancel := InputEventKey.new()
	cancel.physical_keycode = KEY_X
	cancel.pressed = true
	root.push_input(cancel)
	check(fares.offer == 0 and fares.trip.stage == 0 and fares.balance == 100, "Canceling by keyboard must clear an active fare without paying it.")
	fares.switch_offer()
	board(fares)
	fares.advance(fares.trip.dropoff_bay.origin, 0.0, 1.0)
	check(fares.balance == 280 and fares.trip.stage == 2, "A canceled fare can be picked up again, and its payment adds to the session total.")
	if not failed:
		print("North fares check passed (four bays, boarding, payment once, next fare, keyboard cancellation, retry, session earnings).")
	quit(int(failed))


func board(fares: Node) -> void:
	for delta: float in [0.75, 5.0]:
		fares.advance(fares.trip.pickup_bay.origin, 0.0, delta)


func check(condition: bool, message: String) -> void:
	if not condition:
		failed = true
		printerr(message)
