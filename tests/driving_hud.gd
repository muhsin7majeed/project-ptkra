extends SceneTree

const PATH := "user://ptkr-hud-check.cfg"
var failed := false


func _initialize() -> void:
	call_deferred("run")


func run() -> void:
	if FileAccess.file_exists(PATH):
		printerr("Refusing to overwrite a previous HUD check save.")
		quit(1)
		return
	var career = load("res://scenes/career/career.tscn").instantiate()
	career.save_path = PATH
	root.add_child(career)
	career.buy()
	var world = career.world
	var hud = career.hud
	await process_frame
	await process_frame
	check(not world.get_node("HUD/Status").visible and not world.get_node("HUD/TripStatus").visible, "Developer text must start hidden.")
	press(KEY_F3)
	check(world.get_node("HUD/Status").visible, "F3 should show the developer readout.")
	press(KEY_F3)
	check(hud.heading.text == "Register your taxi" and hud.map.route.size() > 3, "Registration needs guidance on the map.")
	check(world.get_node("HUD/Attribution").visible, "Map attribution must stay on screen.")
	career.register_car()
	var fares = world.get_node("TaxiFares")
	fares.set_physics_process(false)
	await process_frame
	await process_frame
	check(hud.card.visible and hud.offer_price.text == hud.rupees(fares.jobs[0].fare) and "Thottappally Lane" in hud.offer_route.text, "The first request needs a card with route and price.")
	board(fares)
	check(fares.trip.stage == 0 and not fares.trip.boarding, "Nobody boards before the fare is accepted.")
	press(KEY_X)
	await process_frame
	check(fares.jobs.size() == 4 and hud.card.visible and fares.jobs[0].from != 0, "Declining must bring the other request.")
	button(JOY_BUTTON_B)
	button(JOY_BUTTON_A)
	await process_frame
	check(fares.accepted and not hud.card.visible and "Pick up" in hud.heading.text, "Gamepad must decline and accept.")
	board(fares)
	check(fares.trip.stage == 1, "An accepted passenger must board.")
	var due: int = fares.trip.fare
	fares.advance(fares.trip.dropoff_bay.origin, 0.0, 1.0)
	due += fares.tip
	check(career.save.balance == due and hud.wallet.text == hud.rupees(due), "The wallet must show the paid fare.")
	fares.advance(fares.trip.dropoff_bay.origin, 0.0, 5.0)
	await process_frame
	check(fares.waiting_for_answer() and hud.card.visible, "The next fare must ask again.")
	press(KEY_E)
	check(fares.accepted, "Keyboard must accept.")
	# Routes follow roads, and shortcuts count.
	var layout = world.layout
	hud.map.car = Node3D.new()
	root.add_child(hud.map.car)
	hud.map.car.position = layout.ring[900]
	hud.map.set_target(layout.ring[1870], true)
	hud.map._process(1.0)
	check(hud.map.route_length() < 1500.0, "The route should use the Kanakaalipalam connector.")
	# The big map pauses the game and lists every open request.
	press(KEY_X)
	press(KEY_M)
	check(paused and hud.chart.visible and hud.chart.rows.size() == 4 and hud.chart.trip_line.size() > 3, "The map must list the requests and draw a route.")
	press(KEY_ESCAPE)
	check(not paused and not hud.chart.visible and not hud.pause.visible, "Escape must close the map only.")
	hud.map.opened.emit()
	check(hud.chart.visible, "Clicking the small map must open the big one.")
	hud.chart.rows[2].pressed.emit()
	check(fares.accepted and fares.offer == 2 and not paused, "Choosing a request must accept it and return to the road.")
	press(KEY_M)
	check(hud.chart.cancel.visible and hud.chart.rows.is_empty(), "The map must show the current trip.")
	hud.chart.cancel_trip()
	check(not fares.accepted and hud.chart.rows.size() == 4, "Cancelling must bring the list back.")
	press(KEY_M)
	press(KEY_ESCAPE)
	check(paused and hud.pause.visible, "Escape must pause.")
	press(KEY_P)
	check(career.save.debt == 600, "Driving keys must not work while paused.")
	press(KEY_ESCAPE)
	check(not paused and not hud.pause.visible, "Escape must resume.")
	button(JOY_BUTTON_START)
	check(paused, "Start must pause.")
	button(JOY_BUTTON_START)
	check(hud.rupees(125000) == "₹1,25,000" and hud.rupees(1250) == "₹1,250" and hud.rupees(0) == "₹0", "Wrong rupee grouping.")
	career.free()
	DirAccess.remove_absolute(PATH)
	if not failed:
		print("Driving HUD passed: request card, routes, wallet, pause and hidden developer text.")
	quit(int(failed))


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
