extends Node3D

# Finding work. People wait at the stops and their card shows only when the taxi
# is close. Regulars ring once they have the driver's number. The ride app joins
# in later and brings requests from further away.
signal fare_paid(amount: int)
signal said(who: String, words: String)
signal rang(caller: String)

const Fare := preload("res://scenes/world/coast_fare.gd")
const Stops := preload("res://scenes/world/career_stops.gd")
const People := preload("res://scenes/world/people.gd")
const RIDER := {"model": preload("res://assets/characters/people/man_beard.glb"), "scale": 0.156, "idle": &"idle", "walk": &"walk"}
const WAITING := 8 # People standing at stops.
const SEEN := 48.0 # Metres at which the card appears.
const SHOWN := 230.0 # People further away aren't drawn.
const BASE := 150.0
const PER_KM := 120.0
const NIGHT := 1.2
const RAIN := 1.15
const SHORTEST := 350.0
const LONGEST := 3200.0
const RING_SECONDS := 28.0
const APP_RIDES := 25
const APP_RATING := 4.2
const APP_FEE := 0.1
const SHIRTS: Array[Color] = [Color.WHITE, Color("cfe0f2"), Color("f2d3c4"), Color("d5efcf"), Color("f0e6b4"), Color("d9cbea")]

var world: Node3D
var bays: Array[Transform3D]
var jobs: Array[Dictionary] = []
var offer := -1
var trip: Fare
var accepted := false
var balance := 0
var tip := 0
var stars := 5.0
var completion_time := 0.0
var rng := RandomNumberGenerator.new()
var profile: RefCounted # Empty in checks and before a career begins.
var comfort := 0.0
var until_call := 45.0
var until_app := 30.0
var ride := {} # How the present trip is going.
var refresh := 0.0

@onready var car: RigidBody3D = get_node("../Car")
@onready var status: Label = get_node("../HUD/TripStatus")


func open(owner_world: Node3D, owner_profile: RefCounted = null) -> void:
	world = owner_world
	profile = owner_profile
	bays = world.career_bays
	rng.randomize()
	# Everyone's first passenger waits beside the registration office.
	jobs = [make_job(0, 2, "easy")]
	fill()
	look_around()


func close() -> void:
	for job in jobs:
		drop(job)
	jobs.clear()


func make_job(from: int, to: int, mood: String, kind := "street") -> Dictionary:
	var metres := route(from, to)
	return {"from": from, "to": to, "metres": metres, "fare": price(metres), "mood": mood, "kind": kind, "trip": null, "left": INF, "who": "", "shirt": rng.randi() % SHIRTS.size()}


func route(from: int, to: int) -> float:
	var map: RefCounted = world.road_map()
	return map.length(map.path(flat(bays[from].origin), flat(bays[to].origin)))


static func flat(point: Vector3) -> Vector2:
	return Vector2(point.x, point.z)


# Night work and rain pay more. The quote doesn't change once it is made.
func price(metres: float) -> int:
	var amount := BASE + PER_KM * metres / 1000.0
	var weather = world.weather
	if weather.daylight < 0.25:
		amount *= NIGHT
	if weather.shower > 0.3:
		amount *= RAIN
	return roundi(amount / 5.0) * 5


func gap_to(job: Dictionary) -> float:
	return flat(bays[job.from].origin).distance_to(flat(car.position))


func has_app() -> bool:
	return profile != null and profile.rides >= APP_RIDES and profile.rating >= APP_RATING


# Keeps people at the stops: a few close by, none appearing in plain sight.
func fill() -> void:
	for attempt in 240:
		var standing := jobs.filter(func(job: Dictionary) -> bool: return job.kind == "street")
		if standing.size() >= WAITING:
			return
		var from := rng.randi() % bays.size()
		var to := rng.randi() % bays.size()
		if from == to or jobs.any(func(job: Dictionary) -> bool: return job.from == from):
			continue
		var away := flat(bays[from].origin).distance_to(flat(car.position))
		if away < SEEN * 2.2 or (away > 800.0 and attempt < 140 and standing.size() < WAITING / 2):
			continue
		var job := make_job(from, to, People.pick_mood(rng))
		if job.metres >= SHORTEST and job.metres <= LONGEST:
			jobs.append(job)


# Which people are drawn, and whose card is shown.
func look_around() -> void:
	if accepted:
		return
	var nearest := -1
	var closest := SEEN
	var ringing := -1
	for i in jobs.size():
		var job := jobs[i]
		var away := gap_to(job)
		if job.kind == "street":
			if away < SHOWN and job.trip == null:
				job.trip = stand(job)
			elif away > SHOWN + 40.0 and job.trip != null:
				drop(job)
			if away < closest:
				closest = away
				nearest = i
		elif ringing < 0:
			ringing = i
	var now := nearest if nearest >= 0 else ringing
	if now != offer:
		offer = now
		trip = jobs[now].trip if now >= 0 else null


func stand(job: Dictionary) -> Fare:
	var fare := Fare.new()
	# The trip normally sits beside Car; this controller advances it instead.
	get_parent().add_child(fare)
	fare.set_physics_process(false)
	fare.fare = job.fare
	fare.look = RIDER
	fare.pickup_side = -1.0
	fare.dropoff_title = "DROP-OFF"
	fare.configure(bays[job.from], bays[job.to])
	for mesh: MeshInstance3D in fare.passenger.find_children("*", "MeshInstance3D", true, false):
		mesh.visibility_range_end = SHOWN
		if job.shirt > 0:
			var cloth := mesh.get_active_material(0).duplicate() as BaseMaterial3D
			cloth.albedo_color = SHIRTS[job.shirt]
			mesh.material_override = cloth
	return fare


func drop(job: Dictionary) -> void:
	if is_instance_valid(job.trip):
		job.trip.queue_free()
	job.trip = null


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed(&"fare_accept") and waiting_for_answer():
		accept_offer()
		get_viewport().set_input_as_handled()
	elif event.is_action_pressed(&"fare_switch") and (accepted or waiting_for_answer()):
		switch_offer()
		get_viewport().set_input_as_handled()


func _physics_process(delta: float) -> void:
	advance(car.position, car.linear_velocity.length(), delta)


func advance(where: Vector3, speed: float, delta: float) -> void:
	if not accepted:
		wait_for_work(where, speed, delta)
		update_status(where)
		return
	var previous := trip.stage
	trip.advance(where, speed, delta)
	if trip.stage == Fare.Stage.DROPOFF:
		if previous == Fare.Stage.PICKUP:
			begin_ride()
		watch_ride(speed, delta)
	if trip.stage == Fare.Stage.COMPLETE:
		if previous != Fare.Stage.COMPLETE:
			end_ride()
		else:
			completion_time += delta
			if completion_time >= 5.0:
				finish_job()
	update_status(where)


func wait_for_work(where: Vector3, speed: float, delta: float) -> void:
	refresh -= delta
	if refresh <= 0.0:
		refresh = 0.25
		look_around()
	# Pulling up beside someone is an answer too.
	if offer >= 0 and jobs[offer].kind == "street" and speed < Fare.STOP_SPEED:
		var local := bays[jobs[offer].from].affine_inverse() * where
		if absf(local.x) < 1.6 and absf(local.z) < Fare.BAY_HALF_LENGTH + 1.0:
			accept_offer()
			return
	for job: Dictionary in jobs.duplicate():
		if job.kind != "street":
			job.left -= delta
			if job.left <= 0.0:
				remove(job)
	if profile == null or jobs.any(func(job: Dictionary) -> bool: return job.kind != "street"):
		return
	until_call -= delta
	until_app -= delta
	if until_call <= 0.0:
		until_call = rng.randf_range(100.0, 190.0)
		call_from_regular()
	elif until_app <= 0.0:
		until_app = rng.randf_range(30.0, 65.0)
		if has_app():
			call_from_app()


# The next step of someone's story, if anyone is due.
func call_from_regular() -> void:
	var due: Array[Dictionary] = []
	for person in People.REGULARS:
		var done: int = profile.people.get(person.id, 0)
		if profile.rides >= person.after + done * 5 and done < person.story.size() and (not person.get("night", false) or world.weather.daylight < 0.4):
			due.append(person)
	if due.is_empty():
		return
	var person: Dictionary = due[rng.randi() % due.size()]
	var job := make_job(person.from, person.to, person.mood, "call")
	job.who = person.id
	job.left = RING_SECONDS
	job.fare = roundi(job.fare * 1.1 / 5.0) * 5
	jobs.append(job)
	rang.emit(person.name)


func call_from_app() -> void:
	for attempt in 40:
		var from := rng.randi() % bays.size()
		var to := rng.randi() % bays.size()
		if from == to or flat(bays[from].origin).distance_to(flat(car.position)) > 1100.0:
			continue
		var job := make_job(from, to, People.pick_mood(rng), "app")
		if job.metres < 900.0 or job.metres > LONGEST:
			continue
		job.left = RING_SECONDS
		job.fare = roundi(job.fare * (1.0 - APP_FEE) / 5.0) * 5
		jobs.append(job)
		rang.emit("Vazhi")
		return


func remove(job: Dictionary) -> void:
	drop(job)
	jobs.erase(job)
	offer = -1
	trip = null
	look_around()


func crashes() -> int:
	var crash := world.get_node_or_null("Crash")
	return crash.total if crash else 0


func jolts() -> float:
	var crash := world.get_node_or_null("Crash")
	return crash.jolts if crash else 0.0


func waiting_for_answer() -> bool:
	return not accepted and offer >= 0


func accept_offer(index := offer) -> void:
	if index < 0 or index >= jobs.size():
		return
	offer = index
	var job := jobs[offer]
	if job.trip == null:
		job.trip = stand(job)
	# Everyone else sits this one out, so only one marked bay is in play.
	for other in jobs:
		if other != job:
			drop(other)
	trip = job.trip
	accepted = true
	update_status(car.position)


# Declines the card, or cancels the trip without payment, or skips the wait
# after a finished one.
func switch_offer() -> void:
	if accepted:
		finish_job()
	elif offer >= 0:
		remove(jobs[offer])
		fill()
	update_status(car.position)


func finish_job() -> void:
	accepted = false
	if offer >= 0:
		remove(jobs[offer])
	tip = 0
	fill()
	look_around()


func begin_ride() -> void:
	var job := jobs[offer]
	ride = {"bumps": crashes(), "before": jolts(), "jolts": 0.0, "seconds": 0.0, "fast": 0.0}
	var words: String = People.MOODS[job.mood].start[rng.randi() % People.MOODS[job.mood].start.size()]
	if job.who:
		words = People.regular(job.who).story[mini(profile.people.get(job.who, 0), 3)][0]
	said.emit(People.regular(job.who).name if job.who else "Passenger", words)


func watch_ride(speed: float, delta: float) -> void:
	ride.seconds += delta
	ride.jolts = jolts() - ride.before
	if speed > People.GENTLE_SPEED:
		ride.fast += delta


# Stars come from knocks, potholes and what this passenger cares about.
func judge(job: Dictionary) -> float:
	var knocks: int = crashes() - ride.bumps
	var result: float = 5.0 - knocks * 0.8 - minf(1.2, ride.jolts * 0.1 * (2.2 if job.mood == "careful" else 1.0) * (1.0 - comfort * 3.0))
	match job.mood:
		"hurry":
			var pace: float = job.metres / maxf(1.0, ride.seconds)
			result -= 1.8 * clampf((People.HURRY_PACE - pace) / 3.5, 0.0, 1.0)
		"visitor", "careful":
			result -= clampf(ride.fast / maxf(12.0, ride.seconds) * 2.0, 0.0, 1.2)
	return clampf(result, 1.0, 5.0)


func end_ride() -> void:
	var job := jobs[offer]
	stars = judge(job)
	# Tips begin at four stars. A comfortable car adds to them.
	tip = roundi(job.fare * (stars - 3.9) * (0.14 + comfort) / 5.0) * 5 if stars > 4.0 else 0
	balance += job.fare + tip
	completion_time = 0.0
	var pleased := stars >= 4.0
	var words: String = (People.MOODS[job.mood].good if pleased else People.MOODS[job.mood].bad).pick_random()
	if job.who:
		var person := People.regular(job.who)
		var done: int = profile.people.get(job.who, 0)
		words = person.story[mini(done, 3)][1]
		profile.people[job.who] = done + 1
	fare_paid.emit(job.fare + tip)
	said.emit(People.regular(job.who).name if job.who else "Passenger", words)


func place(pickup: bool) -> String:
	return Stops.LIST[jobs[offer].from if pickup else jobs[offer].to].name


# What the card says about the present offer.
func card() -> Dictionary:
	var job := jobs[offer]
	var heading := "SOMEONE IS WAVING"
	if job.kind == "call":
		var person := People.regular(job.who)
		heading = "%s IS CALLING  ·  %s" % [person.name.to_upper(), person.about]
	elif job.kind == "app":
		heading = "VAZHI  ·  NEW RIDE NEARBY"
	return {"heading": heading, "left": job.left, "hint": {"easy": "In no hurry", "hurry": "In a hurry", "careful": "Wants a gentle ride", "visitor": "Seeing the sights"}[job.mood]}


# Text for the developer readout, and which touch buttons show.
func update_status(where: Vector3) -> void:
	var switch := status.get_node_or_null("../Touch/fare_switch") as Button
	if switch:
		switch.visible = waiting_for_answer() or (accepted and trip.stage != Fare.Stage.COMPLETE)
		switch.text = "Cancel" if accepted else "Decline"
		status.get_node("../Touch/fare_accept").visible = waiting_for_answer()
	if offer < 0:
		status.text = "No request · session ₹%d" % balance
		return
	var pickup := trip == null or trip.stage == Fare.Stage.PICKUP
	var bay := bays[jobs[offer].from if pickup else jobs[offer].to]
	status.text = "%s ₹%d · session ₹%d\n%s · %d m" % ["Pickup" if pickup else "Drop-off", jobs[offer].fare, balance, place(pickup), flat(bay.origin).distance_to(flat(where))]
