extends SceneTree

const PATH := "user://ptkr-garage-check.cfg"
const Cars := preload("res://scenes/career/cars.gd")
var failed := false


func _initialize() -> void:
	call_deferred("run")


func run() -> void:
	if FileAccess.file_exists(PATH):
		printerr("Refusing to overwrite a previous garage check save.")
		quit(1)
		return
	check(Cars.LIST.size() >= 3, "New players need at least three cars.")
	for id: String in Cars.LIST:
		await check_car(id)
	var career := open()
	career.garage.browse(1)
	check(career.garage.selected == "hatchback" and "900" in career.buy_button.text and career.buy_button.visible, "Browsing must offer the next car.")
	career.buy()
	check(career.save.car == "hatchback" and career.save.debt == 900 and career.save.owned == ["hatchback"], "The first car must come with its own loan.")
	check(career.world.get_node("Car").mass == 880.0, "The drive must use the chosen car.")
	career.register_car()
	career.credit_fare(1600)
	career.hud.pause.toggle()
	career.hud.pause.garage_requested.emit()
	check(not paused and career.world == null and career.get_node("Menu").visible, "Pause must lead back to the garage.")
	await process_frame
	check(career.save.balance == 1600 and career.garage.selected == "hatchback" and career.continue_button.visible, "The garage must keep earnings and show the current car.")
	career.garage.show_car("suv")
	check(career.buy_button.disabled, "Cars beyond the wallet must stay locked.")
	career.buy()
	check(career.world == null and career.save.balance == 1600 and career.save.owned.size() == 1, "A locked car must not be sold.")
	career.garage.show_car("sedan")
	career.buy()
	check(career.save.balance == 100 and career.save.debt == 900 and career.save.registered and career.save.owned == ["hatchback", "sedan"], "A second car is paid from the wallet and keeps the registration.")
	check(career.world.has_node("TaxiFares"), "Fares stay unlocked in a new car.")
	career.free()
	career = open()
	check(career.garage.selected == "sedan" and career.continue_button.text == "Drive Heron", "Continue must remember the last car.")
	career.garage.show_car("hatchback")
	career.start_drive()
	check(career.save.car == "hatchback" and career.save.balance == 100, "Owned cars can be swapped for free.")
	career.free()
	# Saves written before the garage name Kiri and list nothing else.
	var file := ConfigFile.new()
	file.load(PATH)
	file.set_value("career", "car", "kiri86")
	file.erase_section_key("career", "owned")
	file.save(PATH)
	var old := preload("res://scenes/career/career_save.gd").new(PATH)
	check(old.restore() == OK and old.car == "kiri86" and old.owned == ["kiri86"] and old.balance == 100, "Existing saves must keep Kiri.")
	for bad: Array in [["car", "tractor"], ["owned", ["tractor"]], ["owned", "kiri86"], ["owned", []]]:
		file.set_value("career", "car", "kiri86")
		file.set_value("career", "owned", ["kiri86"])
		file.set_value("career", bad[0], bad[1])
		file.save(PATH)
		check(old.restore() == ERR_FILE_CORRUPT, "Unknown cars must be rejected: %s." % [bad])
	DirAccess.remove_absolute(PATH)
	if not failed:
		print("Garage passed: four cars, loans, purchases, swaps, old saves and working cockpits.")
	quit(int(failed))


func open() -> Control:
	var career = load("res://scenes/career/career.tscn").instantiate()
	career.save_path = PATH
	root.add_child(career)
	return career


func check_car(id: String) -> void:
	var ground := Node3D.new()
	ground.set_meta(&"grip", 1.0)
	var body := StaticBody3D.new()
	var shape := CollisionShape3D.new()
	shape.shape = WorldBoundaryShape3D.new()
	body.add_child(shape)
	ground.add_child(body)
	root.add_child(ground)
	var car = load(Cars.LIST[id].scene).instantiate()
	car.position.y = 0.2
	root.add_child(car)
	for i in 80:
		await physics_frame
	check(car.grounded_wheels == 4 and car.basis.y.y > 0.999, "%s does not sit on four wheels." % id)
	var eye: Marker3D = car.get_node("DriverEye")
	check(eye.position.x < -0.25, "%s needs a right-hand seat." % id)
	check(eye.wheel.global_position.x < -0.25, "%s has its wheel on the wrong side." % id)
	var gauges: Node3D = car.find_child("Gauges", true, false)
	check(gauges != null, "%s has no gauges." % id)
	var rest: Basis = eye.wheel.basis
	var idle: float = gauges.speed_needle.rotation.z
	Input.action_press(&"drive_accelerate")
	Input.action_press(&"drive_left")
	for i in 100:
		await physics_frame
	await process_frame
	check(car.linear_velocity.length() > 3.0 and car.position.x > 0.05, "%s does not drive and steer left." % id)
	check(not eye.wheel.basis.is_equal_approx(rest), "%s has a fixed steering wheel." % id)
	check(gauges.speed_needle.rotation.z > idle + 0.05, "%s has a dead speedometer." % id)
	Input.action_release(&"drive_accelerate")
	Input.action_release(&"drive_left")
	eye.set_rain(1.0)
	eye.set_cockpit(true)
	check(eye.rain_pane.visible, "%s shows no rain from the seat." % id)
	check(eye.mirror.active, "%s has no working mirror." % id)
	eye.set_cockpit(false)
	check(not eye.mirror.active, "%s keeps rendering its mirror outside." % id)
	check(not eye.rain_pane.visible, "%s keeps the rain pane outside." % id)
	var press := InputEventAction.new()
	press.action = &"drive_headlights"
	press.pressed = true
	root.push_input(press)
	check(car.get_node("Lights/LeftBeam").visible, "%s has no headlights." % id)
	car.free()
	ground.free()


func check(ok: bool, message: String) -> void:
	if not ok:
		failed = true
		printerr(message)
