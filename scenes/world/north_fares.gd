extends Node3D

signal fare_paid(amount: int)

const Fare := preload("res://scenes/world/coast_fare.gd")
const FareMap := preload("res://scenes/world/north_fare_map.gd")
const STOP_NAMES := ["Thottappally Coast", "Kumarakodi West", "Pallana East", "Thottappally NH66"]
const PRICES := [100, 180]
const ROUTES := ["Follow the coastal road toward Kumarakodi", "Via Kanakaalipalam or Karuvatta"]

var bays: Array[Transform3D]
var trip: Fare
var offer := 0
var balance := 0
var completion_time := 0.0
var notice := ""
var notice_time := 0.0
var pocket_destination := false
# Career fares wait for an answer. The standalone loop starts each pickup at once.
var ask_first := false
var accepted := true
var map: FareMap

@onready var car: RigidBody3D = get_node("../Car")
@onready var status: Label = get_node("../HUD/TripStatus")


func setup(stops: Array[Transform3D], ring: PackedVector3Array, connector: PackedVector3Array, pocket_roads: Array[PackedVector3Array], use_pocket: bool) -> void:
	bays = stops
	pocket_destination = use_pocket
	map = FareMap.new()
	status.get_parent().add_child(map)
	map.set_anchors_and_offsets_preset(Control.PRESET_TOP_RIGHT)
	map.offset_left = -248.0
	map.offset_top = 20.0
	map.configure(ring, connector, pocket_roads)
	ask_first = use_pocket
	map.visible = not ask_first
	start_offer()
	update_guidance(car.position)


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
		update_guidance(where)
		return
	var previous := trip.stage
	trip.advance(where, speed, delta)
	if trip.stage == Fare.Stage.COMPLETE:
		if previous != Fare.Stage.COMPLETE:
			balance += trip.balance
			fare_paid.emit(trip.balance)
			completion_time = 0.0
		else:
			completion_time += delta
			if completion_time >= 5.0:
				notice = "Last fare +₹%d" % PRICES[offer]
				notice_time = 5.0
				offer = 1 - offer
				start_offer()
	notice_time = maxf(0.0, notice_time - delta)
	update_guidance(where)


func waiting_for_answer() -> bool:
	return ask_first and not accepted


func accept_offer() -> void:
	accepted = true
	trip.show()
	update_guidance(car.position)


func place(pickup: bool) -> String:
	if pocket_destination and offer == 0 and not pickup:
		return "Thottappally Lane"
	return STOP_NAMES[2 * offer + int(not pickup)]


func switch_offer() -> void:
	notice = "Fare canceled · no payment" if trip.stage == Fare.Stage.DROPOFF else "Showing the other pickup"
	notice_time = 5.0
	offer = 1 - offer
	start_offer()
	update_guidance(car.position)


func start_offer() -> void:
	if is_instance_valid(trip):
		trip.hide()
		trip.queue_free()
	trip = Fare.new()
	# The trip normally sits beside Car; this controller advances it instead.
	get_parent().add_child(trip)
	trip.set_physics_process(false)
	trip.fare = PRICES[offer]
	trip.pickup_side = -1.0
	trip.dropoff_title = "DROP-OFF"
	trip.configure(bays[2 * offer], bays[2 * offer + 1])
	accepted = not ask_first
	trip.visible = accepted


func update_guidance(where: Vector3) -> void:
	var pickup := trip.stage == Fare.Stage.PICKUP
	var bay := trip.pickup_bay if pickup else trip.dropoff_bay
	map.update_positions(where, bay.origin, trip.stage != Fare.Stage.COMPLETE, pickup)
	var switch := status.get_node_or_null("../Touch/fare_switch") as Button
	if switch:
		switch.visible = trip.stage != Fare.Stage.COMPLETE
		switch.text = "Cancel" if accepted else "Decline"
		status.get_node("../Touch/fare_accept").visible = waiting_for_answer()
	if trip.stage == Fare.Stage.COMPLETE:
		status.text = "FARE PAID  +₹%d  ·  Session ₹%d\nFree to drive · next pickup shortly" % [PRICES[offer], balance]
		return
	var metres := roundi(Vector2(bay.origin.x - where.x, bay.origin.z - where.z).length())
	var stage_name := "PICKUP" if pickup else "DROP-OFF"
	var location := place(pickup)
	var action: String = "Stop in the marked bay" if metres < 28 else ("Stop to accept, or keep driving" if pickup else ROUTES[offer])
	if pocket_destination and offer == 0 and not pickup:
		if absf((bay.affine_inverse() * where).x) > 6.0 or metres > 18:
			action = "Follow the coast road, then turn into the signed lane"
	if trip.boarding:
		action = "Boarding · keep the car stopped"
	status.text = "%s  ₹%d  ·  Session ₹%d\n%s  ·  %d m away\n%s" % [stage_name, PRICES[offer], balance, location, metres, action]
	if not switch:
		status.text += "\nX / B  " + ("Skip pickup" if pickup else "Cancel fare")
	if notice_time > 0.0:
		status.text += "\n" + notice