extends SceneTree

const PATH := "user://ptkr-hud-check.cfg"
const Start := preload("res://tests/support/start.gd")
var failed := false


func _initialize() -> void:
	call_deferred("run")


func run() -> void:
	var career := Start.career(self, PATH)
	var world = career.world
	var hud = career.hud
	await process_frame
	await process_frame
	check(not world.get_node("HUD/Status").visible and not world.get_node("HUD/TripStatus").visible, "Developer text must start hidden.")
	press(KEY_F3)
	check(world.get_node("HUD/Status").visible, "F3 should show the developer readout.")
	press(KEY_F3)
	check(hud.heading.text == "Register your taxi" and hud.map.route.size() > 3, "Registration needs guidance on the map.")
	check(not world.get_node("HUD/Attribution").visible, "The map credit belongs on the map and credits pages.")
	check(career.touch == null, "Touch keys are for phones.")
	career.register_car()
	var fares = world.get_node("TaxiFares")
	fares.set_physics_process(false)
	await process_frame
	await process_frame
	check(not hud.card.visible, "No card while nobody is close.")
	var layout = world.layout
	var car: RigidBody3D = world.get_node("Car")
	car.freeze = true
	approach(fares, car, 0)
	await process_frame
	await process_frame
	check(hud.card.visible and hud.offer_price.text == hud.rupees(fares.jobs[fares.offer].fare) and "Thottappally Coast" in hud.offer_route.text and "WAVING" in hud.offer_head.text, "Someone close by needs a card with route and price.")
	press(KEY_X)
	await process_frame
	await process_frame
	check(not hud.card.visible and fares.jobs[0].from != 0, "Declining must clear the card.")
	approach(fares, car, 0)
	button(JOY_BUTTON_B)
	approach(fares, car, 0)
	button(JOY_BUTTON_A)
	await process_frame
	check(fares.accepted and not hud.card.visible and "Pick up" in hud.heading.text, "Gamepad must decline and accept.")
	var before: int = career.profile.balance
	board(fares)
	check(fares.trip.stage == 1 and hud.speech_box.visible, "A passenger must board and speak.")
	fares.advance(fares.trip.dropoff_bay.origin, 0.0, 1.0)
	var due: int = before + fares.jobs[fares.offer].fare + fares.tip
	check(career.profile.balance == due and hud.wallet.text == hud.rupees(due), "The wallet must show the paid fare.")
	fares.advance(fares.trip.dropoff_bay.origin, 0.0, 6.0)
	await process_frame
	check(not fares.accepted and not hud.trip.visible, "After a ride the screen must clear.")
	# Routes follow roads, and shortcuts count.
	hud.map.car = Node3D.new()
	root.add_child(hud.map.car)
	hud.map.car.position = layout.ring[900]
	hud.map.set_target(layout.ring[1870], true)
	hud.map._process(1.0)
	check(hud.map.route_length() < 1500.0, "The route should use the Kanakaalipalam connector.")
	# The big map pauses the game and lists only what the driver could know.
	fares.call_from_regular()
	career.profile.rides = 12
	fares.call_from_regular()
	press(KEY_M)
	check(paused and hud.chart.visible and hud.chart.rows.size() >= 1 and hud.chart.rows.size() < fares.jobs.size(), "The map must list calls, not every passenger.")
	press(KEY_ESCAPE)
	check(not paused and not hud.chart.visible and not hud.pause.visible, "Escape must close the map only.")
	hud.map.opened.emit()
	check(hud.chart.visible, "Clicking the small map must open the big one.")
	hud.chart.rows[-1].pressed.emit()
	check(fares.accepted and not paused, "Choosing a request must accept it and return to the road.")
	press(KEY_M)
	check(hud.chart.cancel.visible and hud.chart.rows.is_empty(), "The map must show the current trip.")
	hud.chart.cancel_trip()
	check(not fares.accepted, "Cancelling must end the trip.")
	press(KEY_ESCAPE)
	# The phone pauses too, and each page opens.
	press(KEY_TAB)
	check(paused and career.phone.visible, "Tab must open the phone.")
	for page in ["Bank", "People", "Work"]:
		career.phone.turn_to(page)
		check(career.phone.body.get_child_count() > 1, "The %s page is empty." % page)
	press(KEY_ESCAPE)
	check(not paused and not career.phone.visible, "Escape must put the phone away.")
	press(KEY_ESCAPE)
	check(paused and hud.pause.visible, "Escape must pause.")
	press(KEY_P)
	check(not career.phone.visible, "Driving keys must not work while paused.")
	press(KEY_ESCAPE)
	check(not paused and not hud.pause.visible, "Escape must resume.")
	button(JOY_BUTTON_START)
	check(paused, "Start must pause.")
	button(JOY_BUTTON_START)
	check(hud.rupees(125000) == "₹1,25,000" and hud.rupees(1250) == "₹1,250" and hud.rupees(0) == "₹0", "Wrong rupee grouping.")
	career.free()
	Start.clean(PATH)
	if not failed:
		print("Driving HUD passed: request card, routes, wallet, pause and hidden developer text.")
	quit(int(failed))


# Puts the taxi beside whoever is first in the list.
func approach(fares: Node3D, car: RigidBody3D, index: int) -> void:
	car.position = fares.bays[fares.jobs[index].from].origin + Vector3.UP * 0.2
	fares.look_around()


func board(fares: Node) -> void:
	for delta: float in [0.75, 5.0]:
		fares.advance(fares.trip.pickup_bay.origin, 0.0, delta)


func press(code: Key) -> void:
	for down in [true, false]:
		var event := InputEventKey.new()
		event.physical_keycode = code
		event.keycode = code
		event.pressed = down
		root.push_input(event)


func button(index: JoyButton) -> void:
	for down in [true, false]:
		var event := InputEventJoypadButton.new()
		event.button_index = index
		event.pressed = down
		root.push_input(event)


func check(ok: bool, message: String) -> void:
	if not ok:
		failed = true
		printerr(message)
