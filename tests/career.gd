extends SceneTree

# The opening, step by step, then days, petrol, a second car and coming back.
const PATH := "user://ptkr-career-check.cfg"
const Start := preload("res://tests/support/start.gd")
const Cars := preload("res://scenes/career/cars.gd")
var failed := false


func _initialize() -> void:
	call_deferred("run")


func run() -> void:
	Start.clean(PATH)
	var career = load("res://scenes/career/career.tscn").instantiate()
	career.save_path = PATH
	root.add_child(career)
	career.start_drive()
	check(career.intro != null and not career.hud.visible and not career.world.get_node("Car").visible, "A new career opens with the flight, not a car.")
	career.intro.finish()
	check(career.licence != null and career.licence.sign.disabled, "The licence needs a name.")
	career.licence.submit()
	check(career.profile.driver.is_empty(), "A blank licence must not be signed.")
	# Typing a name must not open the map or anything else behind the page.
	career.licence.name_box.grab_focus()
	var view: int = career.world.get_node("Camera").view
	for key in [KEY_M, KEY_C, KEY_P, KEY_TAB, KEY_N, KEY_G, KEY_F4]:
		for down in [true, false]:
			var press := InputEventKey.new()
			press.physical_keycode = key
			press.keycode = key
			press.unicode = key if key < 128 and down else 0
			press.pressed = down
			Input.parse_input_event(press)
			Input.flush_buffered_events()
		if key == KEY_TAB:
			career.licence.name_box.grab_focus()
	check("MCP" in career.licence.name_box.text.to_upper(), "The name must take every letter: %s." % career.licence.name_box.text)
	check(not career.hud.chart.visible and not career.phone.visible and not career.hud.pause.visible and not career.desk.visible and career.world.get_node("Camera").view == view and career.radio.station == "calm" and not career.world.get_node("Car").find_children("*", "AudioStreamPlayer3D", true, false).any(func(voice: Node) -> bool: return voice.has_method("press") and voice.playing), "Nothing behind the licence may answer the keyboard.")
	career.licence.name_box.text = "  Asha Nair "
	career.licence.refresh()
	career.licence.choose(4)
	check(career.licence.photo.texture == career.licence.Style.portrait("driver_05") and not career.licence.sign.disabled, "The licence must show the chosen face.")
	career.licence.submit()
	check(career.profile.driver == "Asha Nair" and career.showroom.visible and FileAccess.file_exists(PATH), "Signing must save and lead to the showroom.")
	career.leave_showroom()
	check(career.showroom.visible, "Nobody leaves the first visit without a car.")
	# Dearer cars can be looked at and tested, not bought.
	career.showroom.browse(4)
	check(career.showroom.choice().id == "carter" and career.showroom.main.disabled, "The Carter must be out of reach at first.")
	career.start_test(career.showroom.choice())
	var car: RigidBody3D = career.world.get_node("Car")
	check(not career.showroom.visible and career.hud.testing != "" and car.mass == Cars.LIST.carter.mass and career.profile.cars.is_empty(), "A test drive must use the chosen car and cost nothing.")
	for i in 6:
		await physics_frame
	check(career.world.get_node("Places").in_yard(car.global_position), "Test drives start in the yard.")
	for i in 40:
		await physics_frame
	check(car.grounded_wheels == 4 and car.fuel == INF, "The test car must stand ready.")
	career.hud.pause.toggle()
	check(career.hud.pause.end_test.visible and not career.hud.pause.garage.visible, "The pause menu must offer the way back.")
	career.hud.pause.end_test.pressed.emit()
	check(career.showroom.visible and career.testing.is_empty(), "Ending the test leads back inside.")
	career.showroom.browse(-4)
	check(not career.showroom.main.disabled, "The Ace must be affordable.")
	# Three pages: car, colour, payment. Choices keep the pad where it was.
	career.showroom.forward()
	career.showroom.set_paint("blue")
	check(career.showroom.page == 1 and career.showroom.choice().colour == "blue", "The second page must choose the colour.")
	var sport: Button = career.showroom.body.get_children().filter(func(node: Node) -> bool: return node is Button)[2]
	sport.grab_focus()
	sport.pressed.emit()
	var held: Control = root.gui_get_focus_owner()
	check(career.showroom.version == 2 and held is Button and career.showroom.body.is_ancestor_of(held), "Choosing a version must keep the focus there.")
	career.showroom.set_version(0)
	career.showroom.forward()
	career.showroom.set_offer(2)
	check(career.showroom.page == 2 and career.showroom.offer == 2 and career.showroom.offer_rows.size() == 3, "The third page must offer three loans.")
	career.showroom.set_offer(1)
	career.showroom.back()
	career.showroom.back()
	check(career.showroom.page == 0 and career.showroom.visible, "Back must go one page at a time.")
	career.showroom.act()
	var me = career.profile
	check(me.cars.size() == 1 and me.car().colour == "blue" and me.balance == 15000 and me.owes() > 450000, "The loan or the car is wrong.")
	check(career.world.needs_registration and not career.world.has_node("TaxiFares") and not car.get_node("Plates").sign.visible, "A new car has no papers and no taxi sign.")
	# Registration.
	var bay: Transform3D = career.world.registration_bay
	career.world.advance_registration(bay.origin, 5.0, 1.0)
	check(not career.world.has_node("TaxiFares"), "Driving past the office must not register the car.")
	career.world.advance_registration(bay.origin, 0.0, 1.0)
	check(me.car().registered and career.world.has_node("TaxiFares") and car.get_node("Plates").sign.visible and "KL 04" in car.get_node("Plates").letters[0].text, "Registration must bring plates, a sign and work.")
	# A paid ride reaches the profile.
	var fares = career.world.get_node("TaxiFares")
	fares.set_physics_process(false)
	var before: int = me.balance
	fares.accept_offer(0)
	for delta: float in [0.75, 5.0]:
		fares.advance(fares.trip.pickup_bay.origin, 0.0, delta)
	fares.advance(fares.trip.dropoff_bay.origin, 0.0, 1.0)
	check(me.rides == 1 and me.balance == before + fares.jobs[fares.offer].fare + fares.tip, "The fare must be paid once.")
	fares.advance(fares.trip.dropoff_bay.origin, 0.0, 6.0)
	check(me.rides == 1, "A fare must not be paid twice.")
	# Petrol is used, runs out gently, and can be bought.
	car.fuel = 0.0
	career.set_down(career.world.get_node("Places").pumps[1])
	for i in 60:
		await physics_frame
	check(career.hud.action.has("do") and "Fill up" in career.hud.action.text, "A pump must offer petrol.")
	var purse: int = me.balance
	check(career.hud.act() and car.fuel > 20.0 and me.balance < purse and me.today.fuel > 0, "Filling up must cost money.")
	# The bank collects at six.
	me.balance = 90000
	me.seconds = 5.99 * 3600.0
	var owed: int = me.owes()
	career.advance_time(10.0)
	check(career.report.visible and me.owes() == owed - me.loans[0].payment, "The morning report must follow the payment.")
	# A second car, bought from the road.
	me.score = 760
	me.balance = 200000
	career.set_down(career.world.get_node("Places").showroom_bay)
	for i in 60:
		await physics_frame
	check("showroom" in career.hud.action.get("text", ""), "The bay must lead into the showroom.")
	career.hud.act()
	check(career.showroom.visible and career.showroom.selling, "The showroom must open.")
	career.showroom.browse(1)
	career.showroom.act()
	check(me.cars.size() == 2 and me.active == 1 and me.car().id == "kiri" and career.world.needs_registration and not career.world.has_node("TaxiFares"), "A second car needs its own papers.")
	var spot := car.position
	career.free()
	# Coming back.
	career = load("res://scenes/career/career.tscn").instantiate()
	career.save_path = PATH
	root.add_child(career)
	check(career.title.drive.text == "Continue" and career.title.garage.visible, "A saved career must offer Continue and the garage.")
	career.open_garage_menu()
	career.showroom.browse(-1)
	check(career.showroom.choice().id == "ace" and not career.showroom.selling, "The garage lists the player's own cars.")
	career.showroom.act()
	me = career.profile
	check(career.world != null and me.active == 0 and career.world.has_node("TaxiFares"), "Choosing a registered car must go straight to work.")
	check(career.world.get_node("Car").position.distance_to(spot) < 8.0, "The drive must resume where it stopped.")
	check(me.driver == "Asha Nair" and me.rides == 1, "The career must be remembered.")
	career.free()
	Start.clean(PATH)
	if not failed:
		print("Career passed: licence, test drive, loan, registration, petrol, payday, a second car and coming back.")
	quit(int(failed))


func check(ok: bool, message: String) -> void:
	if not ok:
		failed = true
		printerr(message)
