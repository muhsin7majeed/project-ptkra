extends SceneTree

const PATH := "user://ptkr-career-check.cfg"
var failed := false


func _initialize() -> void:
	call_deferred("run")


func run() -> void:
	if not ResourceLoader.exists("res://scenes/career/career.tscn"):
		printerr("There is no playable career opening.")
		quit(1)
		return
	if FileAccess.file_exists(PATH):
		printerr("The isolated test save already exists; refusing to overwrite it.")
		quit(1)
		return
	var scene := load("res://scenes/career/career.tscn") as PackedScene
	var opening := scene.instantiate()
	opening.save_path = PATH
	root.add_child(opening)
	opening.get_node("Menu/Options/Buy").pressed.emit()
	check(opening.world != null, "Buying Kiri must start the drive.")
	await physics_frame
	check(FileAccess.file_exists(PATH) and opening.save.debt == 600 and opening.save.balance == 0, "Purchase must save Kiri and the loan before driving.")
	check(not opening.world.has_node("TaxiFares"), "Unregistered cars cannot take fares.")
	if opening.get("clock") == null:
		printerr("Career needs a visible clock.")
		opening.free()
		DirAccess.remove_absolute(PATH)
		quit(1)
		return
	check(opening.clock.text == "17:00", "New careers start at 17:00.")
	opening.set_process(false)
	opening.advance_time(60.0)
	check(opening.clock.text == "17:12", "One minute of play should advance 12 minutes.")
	var snapshot := ConfigFile.new()
	snapshot.load(PATH)
	check(int(snapshot.get_value("career", "seconds", 0)) / 60 == 1032, "Free driving needs clock checkpoints.")
	opening.advance_time(2045.0)
	check(opening.clock.text == "00:01", "Clock must wrap at midnight.")
	opening.advance_time(5.0)
	opening.queue_free()
	await process_frame
	opening = scene.instantiate()
	opening.save_path = PATH
	root.add_child(opening)
	opening.get_node("Menu/Options/Continue").pressed.emit()
	check(opening.clock.text == "00:02", "Continue must include time since the last checkpoint.")
	var world = opening.world
	check(world.get_node("Car/Kiri86") != null and not world.has_node("TaxiFares"), "Continuing before registration must restore Kiri and the registration drive.")
	var bay: Transform3D = world.registration_bay
	world.advance_registration(bay.origin, 5.0, 1.0)
	check(not world.has_node("TaxiFares"), "Passing registration at speed must not unlock fares.")
	world.advance_registration(bay.origin, 0.0, 1.0)
	var fares = world.get_node_or_null("TaxiFares")
	check(fares != null and opening.save.registered, "Stopping in the registration bay must unlock paid jobs.")
	world.advance_registration(bay.origin, 0.0, 1.0)
	check(opening.save.debt == 600 and opening.save.balance == 0, "Revisiting registration must not change the loan or balance.")
	var pay := InputEventKey.new()
	pay.physical_keycode = KEY_P
	pay.pressed = true
	root.push_input(pay)
	check(opening.save.debt == 600, "Repayment without earnings must not change the loan.")
	var due: int = fares.trip.fare
	complete(fares)
	fares.advance(fares.trip.dropoff_bay.origin, 0.0, 1.0)
	due += fares.tip
	check(due >= 60 and opening.save.balance == due, "A completed trip must be saved and paid only once.")
	root.push_input(pay)
	check(opening.save.debt == 600 - due and opening.save.balance == 0, "Repayment uses only available earnings.")
	fares.switch_offer()
	board(fares)
	check(fares.trip.stage == 1, "Start another trip before simulating quit.")
	opening.queue_free()
	await process_frame
	opening = scene.instantiate()
	opening.save_path = PATH
	root.add_child(opening)
	opening.get_node("Menu/Options/Continue").pressed.emit()
	fares = opening.world.get_node("TaxiFares")
	check(fares.trip.stage == 0 and opening.save.balance == 0 and opening.save.debt == 600 - due, "Continuing abandons the unfinished fare and restores the loan and balance.")
	var earned := 0
	while earned <= 600 - due:
		complete(fares)
		earned += fares.trip.fare + fares.tip
		fares.advance(fares.trip.dropoff_bay.origin, 0.0, 6.0)
	var left := earned - (600 - due)
	root.push_input(pay)
	check(opening.save.debt == 0 and opening.save.balance == left, "Repayment must stop at the outstanding debt and leave earnings intact.")
	opening.free()
	snapshot.load(PATH)
	snapshot.erase_section_key("career", "seconds")
	snapshot.save(PATH)
	var legacy := preload("res://scenes/career/career_save.gd").new(PATH)
	check(legacy.restore() == OK and legacy.seconds == 61200.0 and legacy.registered and legacy.balance == left and legacy.debt == 0, "Legacy progress must survive clock migration.")
	for bad in [-1.0, 86400.0, "noon"]:
		snapshot.set_value("career", "seconds", bad)
		snapshot.save(PATH)
		check(legacy.restore() == ERR_FILE_CORRUPT, "Invalid clock accepted.")
	DirAccess.remove_absolute(PATH)
	if not failed:
		print("Career check passed (purchase, registration gate, save and continue, payment once, abandoned fare, capped repayment).")
	quit(int(failed))


func board(fares: Node) -> void:
	fares.accept_offer()
	fares.advance(fares.trip.pickup_bay.origin, 0.0, 0.75)
	fares.advance(fares.trip.pickup_bay.origin, 0.0, 5.0)


func complete(fares: Node) -> void:
	board(fares)
	fares.advance(fares.trip.dropoff_bay.origin, 0.0, 1.0)


func check(condition: bool, message: String) -> void:
	if not condition:
		failed = true
		printerr(message)