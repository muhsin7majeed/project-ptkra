extends SceneTree

# Passengers at the roadside, their moods, regulars' stories and the ride app.
const People := preload("res://scenes/world/people.gd")
const Profile := preload("res://scenes/career/profile.gd")
var failed := false


func _initialize() -> void:
	call_deferred("run")


func run() -> void:
	var world := preload("res://scenes/world/north_alappuzha.tscn").instantiate()
	world.get_node("Audio").free()
	world.car_choice = {"id": "ace", "registered": true}
	world.career_mode = true
	world.profile = Profile.new("user://ptkr-jobs-never-saved.cfg")
	root.add_child(world)
	world.set_physics_process(false)
	var car: RigidBody3D = world.get_node("Car")
	car.freeze = true
	await physics_frame
	var fares: Node3D = world.get_node("TaxiFares")
	fares.set_physics_process(false)
	var me: RefCounted = world.profile
	me.driver = "Test"
	var layout = world.layout
	var space: PhysicsDirectSpaceState3D = world.get_world_3d().direct_space_state
	for i: int in fares.bays.size():
		var bay: Transform3D = fares.bays[i]
		for x: float in [-0.6, 0.6]:
			for z: float in [-1.9, 1.9]:
				var spot := bay * Vector3(x, 0, z)
				check(not space.intersect_ray(PhysicsRayQueryParameters3D.create(spot + Vector3.UP, spot + Vector3.DOWN * 0.6)).is_empty(), "No ground at stop %d." % i)
				check(not layout.on_site(spot, 0.0), "Stop %d is on a landmark's plot." % i)
	# Nothing on the card until the taxi is close to somebody.
	car.position = layout.ring[1650] + Vector3.UP
	fares.fill()
	fares.look_around()
	check(fares.jobs.filter(func(job: Dictionary) -> bool: return job.kind == "street").size() == fares.WAITING, "People should wait at the stops.")
	for job: Dictionary in fares.jobs:
		check(job.from != job.to and job.fare >= 150 and job.fare < 800, "Unfair request: %s for %d." % [job.metres, job.fare])
	if not fares.jobs.any(func(job: Dictionary) -> bool: return fares.gap_to(job) < fares.SEEN):
		check(not fares.waiting_for_answer(), "A card must not show with nobody near.")
	var seen := {}
	for round in 40:
		var job: Dictionary = fares.jobs[round % fares.jobs.size()]
		var bay: Transform3D = fares.bays[job.from]
		car.position = bay.origin + bay.basis.z * 30.0
		fares.look_around()
		check(fares.waiting_for_answer() and fares.jobs[fares.offer] == job and job.trip != null and job.trip.visible, "Someone close by must be standing there and offer a ride.")
		seen[job.mood] = true
		# Pulling up counts as yes.
		car.position = bay.origin
		fares.advance(bay.origin, 0.0, 0.3)
		check(fares.accepted, "Stopping beside a passenger must accept the ride.")
		ride(fares, 0.0 if round % 2 == 0 else 200.0)
		var ending: Dictionary = fares.jobs[fares.offer]
		if round % 2 == 0:
			check(fares.stars >= 4.7 and fares.tip > 0, "A quick clean ride deserves five stars: %.1f for a %s rider." % [fares.stars, ending.mood])
		elif ending.mood == "hurry":
			check(fares.stars < 4.0 and fares.tip == 0, "A late ride should annoy someone in a hurry: %.1f." % fares.stars)
		me.finish_ride(ending.fare, fares.tip, 4.9, 1.0)
		fares.advance(fares.bays[ending.to].origin, 0.0, 6.0)
		check(not fares.accepted, "The next search must begin by itself.")
	check(seen.size() == 4, "Only %d kinds of passenger in 40 rides." % seen.size())
	# Knocks cost stars.
	car.position = fares.bays[fares.jobs[0].from].origin
	fares.look_around()
	fares.accept_offer(0)
	fares.jobs[0].mood = "easy"
	var trip = fares.trip
	for delta: float in [0.75, 5.0]:
		fares.advance(trip.pickup_bay.origin, 0.0, delta)
	world.get_node("Crash").total += 2
	fares.advance(trip.dropoff_bay.origin, 0.0, 1.0)
	check(fares.stars < 3.6 and fares.tip == 0, "Two knocks should cost the tip: %.1f stars." % fares.stars)
	fares.advance(trip.dropoff_bay.origin, 0.0, 6.0)
	# Regulars ring, and each story runs to its end.
	me.people.clear()
	me.rides = 60
	var told := 0
	for turn in 200:
		world.weather.apply_time((1.0 if turn % 2 else 12.0) * 3600.0)
		car.position = layout.ring[1650] + Vector3.UP
		fares.call_from_regular()
		fares.look_around()
		var called: Array = fares.jobs.filter(func(job: Dictionary) -> bool: return job.kind == "call")
		if called.is_empty():
			continue
		check(fares.waiting_for_answer(), "A call must show its card anywhere.")
		fares.accept_offer(fares.jobs.find(called[0]))
		ride(fares, 0.0)
		told += 1
		fares.advance(fares.bays[called[0].to].origin, 0.0, 6.0)
	var steps := 0
	for person in People.REGULARS:
		steps += person.story.size()
		check(me.people.get(person.id, 0) == person.story.size(), "%s's story stopped at %d." % [person.name, me.people.get(person.id, 0)])
	check(told == steps, "%d story rides, expected %d." % [told, steps])
	# Calls ring off by themselves.
	me.people.clear()
	fares.call_from_regular()
	var ringing: int = fares.jobs.size()
	fares.until_call = 999.0
	fares.until_app = 999.0
	fares.advance(car.position, 5.0, fares.RING_SECONDS + 1.0)
	check(fares.jobs.size() == ringing - 1, "An unanswered call must end.")
	# The app needs a good name first.
	me.rating = 3.0
	check(not fares.has_app(), "The app must wait for a good rating.")
	me.rating = 4.8
	fares.call_from_app()
	check(fares.has_app() and fares.jobs.any(func(job: Dictionary) -> bool: return job.kind == "app"), "The app should bring a ride.")
	world.weather.apply_time(1.0 * 3600.0)
	var night: int = fares.price(2000.0)
	world.weather.apply_time(12.0 * 3600.0)
	check(night > fares.price(2000.0), "Nights should pay more.")
	var stops: int = fares.bays.size()
	world.free()
	if not failed:
		print("Jobs passed: %d stops, four moods, %d story rides, calls and the app." % [stops, told])
	quit(int(failed))


func ride(fares: Node3D, late: float) -> void:
	for delta: float in [0.75, 5.0]:
		fares.advance(fares.trip.pickup_bay.origin, 0.0, delta)
	check(fares.trip.stage == 1, "The passenger must board.")
	fares.ride.seconds = fares.jobs[fares.offer].metres / 12.0 + late
	fares.advance(fares.trip.dropoff_bay.origin, 0.0, 1.0)
	check(fares.trip.stage == 2, "The ride must end at the drop-off.")


func check(ok: bool, message: String) -> void:
	if not ok:
		failed = true
		printerr(message)
