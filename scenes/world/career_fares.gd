extends Node3D

# Career fares: a short list of requests between the named stops. The player
# takes whichever they like, or just drives.
signal fare_paid(amount: int)

const Fare := preload("res://scenes/world/coast_fare.gd")
const Stops := preload("res://scenes/world/career_stops.gd")
const RIDER := {"model": preload("res://assets/characters/people/man_beard.glb"), "scale": 0.156, "idle": &"idle", "walk": &"walk"}
const OPEN_JOBS := 4
const BASE := 50.0
const PER_KM := 40.0
const NIGHT := 1.2
const RAIN := 1.15
const TIP := 0.15
const SHORTEST := 350.0
const LONGEST := 3200.0

var world: Node3D
var bays: Array[Transform3D]
var jobs: Array[Dictionary] = []
var offer := 0
var trip: Fare
var accepted := false
var balance := 0
var tip := 0
var bumps_before := 0
var completion_time := 0.0
var rng := RandomNumberGenerator.new()

@onready var car: RigidBody3D = get_node("../Car")
@onready var status: Label = get_node("../HUD/TripStatus")


func open(owner_world: Node3D) -> void:
	world = owner_world
	bays = world.career_bays
	rng.randomize()
	# Everyone starts with the same short trip, close to registration.
	jobs = [make_job(0, 1)]
	fill()
	start_offer()


func make_job(from: int, to: int) -> Dictionary:
	var metres := route(from, to)
	return {"from": from, "to": to, "metres": metres, "fare": price(metres)}


func route(from: int, to: int) -> float:
	var map: RefCounted = world.road_map()
	return map.length(map.path(flat(bays[from].origin), flat(bays[to].origin)))


static func flat(point: Vector3) -> Vector2:
	return Vector2(point.x, point.z)


# Night work and rain pay more. The quote doesn't change once it is listed.
func price(metres: float) -> int:
	var amount := BASE + PER_KM * metres / 1000.0
	var weather = world.weather
	if weather.daylight < 0.25:
		amount *= NIGHT
	if weather.shower > 0.3:
		amount *= RAIN
	return roundi(amount / 5.0) * 5


func fill() -> void:
	for attempt in 200:
		if jobs.size() >= OPEN_JOBS:
			return
		var from := rng.randi() % bays.size()
		var to := rng.randi() % bays.size()
		if from == to or jobs.any(func(job: Dictionary) -> bool: return job.from == from or job.to == to):
			continue
		# Keep at least half of the requests close by.
		var away := flat(bays[from].origin).distance_to(flat(car.position))
		if away > 700.0 and attempt < 120 and jobs.size() < OPEN_JOBS / 2 + 1:
			continue
		var job := make_job(from, to)
		if job.metres >= SHORTEST and job.metres <= LONGEST:
			jobs.append(job)


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed(&"fare_accept") and waiting_for_answer():
		accept_offer()
		get_viewport().set_input_as_handled()
	elif event.is_action_pressed(&"fare_switch"):
		switch_offer()
		get_viewport().set_input_as_handled()


func _physics_process(delta: float) -> void:
	advance(car.position, car.linear_velocity.length(), delta)


func advance(where: Vector3, speed: float, delta: float) -> void:
	if waiting_for_answer():
		update_status(where)
		return
	var previous := trip.stage
	trip.advance(where, speed, delta)
	if trip.stage == Fare.Stage.DROPOFF and previous == Fare.Stage.PICKUP:
		bumps_before = crashes()
	if trip.stage == Fare.Stage.COMPLETE:
		if previous != Fare.Stage.COMPLETE:
			tip = roundi(trip.fare * TIP / 5.0) * 5 if crashes() == bumps_before else 0
			balance += trip.fare + tip
			fare_paid.emit(trip.fare + tip)
			completion_time = 0.0
		else:
			completion_time += delta
			if completion_time >= 5.0:
				replace_job()
	update_status(where)


func crashes() -> int:
	var crash := world.get_node_or_null("Crash")
	return crash.total if crash else 0


func waiting_for_answer() -> bool:
	return not accepted


func accept_offer(index := offer) -> void:
	if index != offer:
		offer = index
		start_offer()
	accepted = true
	trip.show()
	update_status(car.position)


# Declines the request on the card, cancels the trip without payment, or skips
# the wait after a finished one.
func switch_offer() -> void:
	if accepted:
		replace_job()
	else:
		# Pass over it: it moves to the back of the list and a new one arrives.
		jobs.remove_at(offer)
		fill()
		offer = 0
		start_offer()
	update_status(car.position)


func replace_job() -> void:
	jobs.remove_at(offer)
	fill()
	# Put the closest passenger on the card.
	offer = 0
	for i in jobs.size():
		if flat(bays[jobs[i].from].origin).distance_to(flat(car.position)) < flat(bays[jobs[offer].from].origin).distance_to(flat(car.position)):
			offer = i
	start_offer()


func place(pickup: bool) -> String:
	return Stops.LIST[jobs[offer].from if pickup else jobs[offer].to].name


func start_offer() -> void:
	if is_instance_valid(trip):
		trip.hide()
		trip.queue_free()
	tip = 0
	trip = Fare.new()
	# The trip normally sits beside Car; this controller advances it instead.
	get_parent().add_child(trip)
	trip.set_physics_process(false)
	trip.fare = jobs[offer].fare
	trip.look = RIDER
	trip.pickup_side = -1.0
	trip.dropoff_title = "DROP-OFF"
	trip.configure(bays[jobs[offer].from], bays[jobs[offer].to])
	accepted = false
	trip.hide()


# Text for the developer readout, and which touch buttons show.
func update_status(where: Vector3) -> void:
	var switch := status.get_node_or_null("../Touch/fare_switch") as Button
	if switch:
		switch.visible = trip.stage != Fare.Stage.COMPLETE
		switch.text = "Cancel" if accepted else "Decline"
		status.get_node("../Touch/fare_accept").visible = waiting_for_answer()
	var pickup := trip.stage == Fare.Stage.PICKUP
	var bay := trip.pickup_bay if pickup else trip.dropoff_bay
	status.text = "%s ₹%d · session ₹%d\n%s · %d m" % ["Pickup" if pickup else "Drop-off", trip.fare, balance, place(pickup), flat(bay.origin).distance_to(flat(where))]
