extends SceneTree

const PATH := "user://ptkr-touch-check.cfg"
var failed := false


func _initialize() -> void:
	call_deferred("run")


func run() -> void:
	if FileAccess.file_exists(PATH):
		printerr("Refusing to overwrite a previous touch check save.")
		quit(1)
		return
	var career = load("res://scenes/career/career.tscn").instantiate()
	career.save_path = PATH
	root.add_child(career)
	career.buy()
	var world = career.world
	check(not world.has_node("HUD/Touch"), "Desktop should keep its existing controls.")
	if not career.has_method("enable_touch"):
		check(false, "Career needs touch controls.")
	else:
		career.enable_touch()
		await process_frame
		var pad = world.get_node("HUD/Touch")
		var camera = world.get_node("Camera")
		var gas: Vector2 = pad.get_node("drive_accelerate").get_rect().get_center()
		var left: Vector2 = pad.get_node("drive_left").get_rect().get_center()
		touch(0, gas, true)
		touch(1, left, true)
		await physics_frame
		check(Input.is_action_pressed("drive_accelerate") and Input.is_action_pressed("drive_left"), "Must steer under throttle.")
		touch(1, left, false)
		check(not Input.is_action_pressed("drive_left") and Input.is_action_pressed("drive_accelerate"), "Releasing steering must not lift the pedal.")
		var center := root.get_visible_rect().get_center()
		touch(2, center, true)
		var drag := InputEventScreenDrag.new()
		drag.index = 2
		drag.relative = Vector2(100, 50)
		drag.position = center + drag.relative
		root.push_input(drag, true)
		check(camera.looking and camera.glance.length() > 0.1, "Swiping must look around while driving.")
		touch(2, drag.position, false)
		check(not camera.looking, "Release must allow recentering.")
		pad.notification(Node.NOTIFICATION_APPLICATION_FOCUS_OUT)
		Input.flush_buffered_events()
		check(not Input.is_action_pressed("drive_accelerate"), "Focus loss must release pedals.")
		tap(pad, "drive_camera")
		check(camera.cockpit, "View must enter the cockpit.")
		tap(pad, "drive_headlights")
		check(world.get_node("Car/Lights/LeftBeam").visible, "Lights must toggle.")
		check(not pad.get_node("fare_switch").visible, "No offers before registration.")
		career.register_car()
		await process_frame
		check(pad.get_node("fare_accept").visible, "Touch needs an Accept button.")
		tap(pad, "fare_accept")
		check(world.get_node("TaxiFares").accepted and not pad.get_node("fare_accept").visible, "Accept must take the fare once.")
		tap(pad, "fare_switch")
		check(world.get_node("TaxiFares").waiting_for_answer(), "Switch must select the next offer once.")
		tap(pad, "game_pause")
		check(paused, "Pause must work by touch.")
		career.hud.pause.toggle()
		check(not paused and not pad.get_node("game_pause").button_pressed, "Pause button must not stick.")
		career.credit_fare(100)
		tap(pad, "career_repay")
		check(career.save.debt == 500, "Repay must use available earnings.")
	career.free()
	DirAccess.remove_absolute(PATH)
	if not failed:
		print("Mobile controls passed.")
	quit(int(failed))


func tap(pad: Control, action: String) -> void:
	var point: Vector2 = pad.get_node(action).get_rect().get_center()
	touch(1, point, true)
	touch(1, point, false)


func touch(index: int, point: Vector2, down: bool) -> void:
	var event := InputEventScreenTouch.new()
	event.index = index
	event.position = point
	event.pressed = down
	root.push_input(event, true)
	Input.flush_buffered_events()


func check(ok: bool, message: String) -> void:
	if not ok:
		printerr(message)
		failed = true
