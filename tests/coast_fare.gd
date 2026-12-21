extends SceneTree

var failed := false


func _initialize() -> void:
	call_deferred("run")


func run() -> void:
	var coast := preload("res://scenes/world/coast_road.tscn").instantiate()
	root.add_child(coast)
	var job := coast.get_node_or_null("TaxiJob")
	if job == null:
		printerr("Coastal route has no taxi job.")
		quit(1)
		return
	job.set_physics_process(false)
	await physics_frame
	await physics_frame
	var pickup: Transform3D = job.pickup_bay
	var destination: Transform3D = job.dropoff_bay
	check(job.animation.has_animation(&"Idle") and job.animation.has_animation(&"Walk"), "The passenger must import with idle and walk clips.")
	var waiting_position: Vector3 = job.passenger.position

	for bay: Transform3D in [pickup, destination]:
		check_pad(coast, bay)
	var beach_z := destination.origin.z - 12.0
	var sand := Vector3(coast.shoreline(beach_z) + 1.5, 0.0, beach_z)
	check(hit_surface(coast, sand) == &"Beach", "Beach alongside the drop-off should support a car leaving the shoulder.")
	job.advance(destination.origin, 0.0, 2.0)
	job.advance(pickup.origin, 6.0, 2.0)
	job.advance(pickup * Vector3(-2.0, 0.0, 0.0), 0.0, 2.0)
	check(job.stage == 0 and job.balance == 0, "Wrong bay, fast pass, or roadside near-miss advanced the job.")
	job.advance(pickup.origin, 0.0, 0.25)
	job.advance(pickup.origin, 5.0, 0.25)
	job.advance(pickup.origin, 0.0, 0.25)
	check(job.stage == 0, "Pickup accepted an interrupted stop.")
	job.advance(pickup.origin, 0.0, 0.5)
	check(job.stage == 0 and job.balance == 0, "Stopping should start boarding instead of instantly picking up.")
	job.advance(pickup.origin, 0.0, 0.2)
	check(job.passenger.position.distance_to(waiting_position) > 0.2 and job.animation.current_animation == &"Walk", "Boarding should move and animate the passenger before hiding them.")
	job.advance(pickup.origin, 3.0, 2.0)
	check(job.stage == 0 and job.balance == 0 and job.pickup_marker.visible, "Leaving early should keep the passenger available.")
	check(job.passenger.position.is_equal_approx(waiting_position), "After an interrupted pickup, the passenger should return to their waiting spot.")
	job.advance(pickup.origin, 0.0, 0.75)
	job.advance(pickup.origin, 0.0, 5.0)
	check(job.stage == 1 and job.balance == 0, "A passenger who reaches the stopped car should board without payment yet.")
	check(not job.pickup_marker.visible and job.dropoff_marker.visible, "Pickup should switch guidance to the beach.")
	job.advance(pickup.origin, 0.0, 2.0)
	job.advance(destination.origin, 4.0, 2.0)
	job.advance(destination * Vector3(0.0, 0.0, 5.0), 0.0, 2.0)
	check(job.stage == 1 and job.balance == 0, "Drop-off paid before stopping in the correct bay.")
	job.advance(destination.origin, 0.0, 0.75)
	check(job.stage == 2 and job.balance == 120, "Drop-off should complete and pay the flat fare.")
	check(not job.dropoff_marker.visible and "Free drive" in job.status.text, "Completion should clear the marker and announce free driving.")
	var exit_position: Vector3 = job.passenger.position
	job.advance(destination.origin, 0.0, 0.2)
	check(job.passenger.visible and job.passenger.position.distance_to(exit_position) > 0.2, "The passenger should walk away after the fare pays.")
	job.advance(destination.origin, 0.0, 5.0)
	job.advance(pickup.origin, 0.0, 5.0)
	check(job.stage == 2 and job.balance == 120, "Completed trip paid again or restarted unexpectedly.")

	if not failed:
		print("Coast fare check passed (bay collision, boarding and abort, walk-away, no duplicate payment).")
	quit(int(failed))


func check_pad(coast: Node3D, bay: Transform3D) -> void:
	for local_point in [Vector3(0.0, 0.0, 0.0), Vector3(0.8, 0.0, 1.3), Vector3(-0.8, 0.0, -1.3)]:
		var world: Vector3 = bay * local_point
		check(hit_surface(coast, world) == &"TaxiPullOffs", "Missing pull-off surface near %s." % world)


func hit_surface(coast: Node3D, world: Vector3) -> StringName:
	var query := PhysicsRayQueryParameters3D.create(world + Vector3.UP, world - Vector3.UP)
	var hit := coast.get_world_3d().direct_space_state.intersect_ray(query)
	return &"" if hit.is_empty() else hit.collider.get_parent().name


func check(condition: bool, message: String) -> void:
	if not condition:
		failed = true
		printerr(message)
