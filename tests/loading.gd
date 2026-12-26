extends SceneTree

# The game builds its world over many frames behind a loading screen.
const PATH := "user://ptkr-loading-check.cfg"
var failed := false


func _initialize() -> void:
	call_deferred("run")


func run() -> void:
	if FileAccess.file_exists(PATH):
		DirAccess.remove_absolute(PATH)
	var career = load("res://scenes/career/career.tscn").instantiate()
	career.save_path = PATH
	career.staged = true
	root.add_child(career)
	career.profile.driver = "Test"
	career.profile.buy("ace", 0, "yellow", 60000, preload("res://scenes/career/bank.gd").offers(520000, 60000, 600)[1], RandomNumberGenerator.new())
	career.start_drive()
	check(career.loading != null, "Driving off must show the loading screen.")
	var frames := 0
	var last := 0.0
	var steps := {}
	while career.loading != null and frames < 600:
		await process_frame
		frames += 1
		if career.loading != null:
			check(career.loading.bar.value >= last, "The loading bar went backwards.")
			last = career.loading.bar.value
			steps[career.loading.step.text] = true
	check(career.loading == null and steps.size() >= 7, "Loading stopped at %.2f after %d steps." % [last, steps.size()])
	check(career.world.visible and career.world.can_process() and career.hud != null, "The world must be running once the screen clears.")
	check(career.world.get_node("Camera").current, "The driving camera must have the view.")
	var car: RigidBody3D = career.world.get_node("Car")
	for i in 40:
		await physics_frame
	check(car.grounded_wheels == 4, "The car must stand on the road after loading.")
	Input.action_press(&"drive_accelerate")
	for i in 60:
		await physics_frame
	Input.action_release(&"drive_accelerate")
	check(car.linear_velocity.length() > 2.0, "The car must drive after loading.")
	career.hud.pause.toggle()
	career.hud.pause.garage_requested.emit()
	await process_frame
	career.showroom.act()
	while career.loading != null and frames < 1200:
		await process_frame
		frames += 1
	await process_frame
	check(career.world != null and career.hud != null and career.loading == null, "A second drive must load too.")
	career.free()
	DirAccess.remove_absolute(PATH)
	if not failed:
		print("Loading passed: %d steps, a rising bar, and a car ready to drive, twice." % steps.size())
	quit(int(failed))


func check(ok: bool, message: String) -> void:
	if not ok:
		failed = true
		printerr(message)
