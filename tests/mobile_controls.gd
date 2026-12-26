extends SceneTree

const PATH := "user://ptkr-touch-check.cfg"
const Start := preload("res://tests/support/start.gd")
var failed := false


func _initialize() -> void:
	call_deferred("run")


func run() -> void:
	var career := Start.career(self, PATH)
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
		# A wheel under the left thumb: half a turn right steers right, and letting go centres it.
		pad.set_steering("wheel")
		check(pad.wheel.visible and not pad.get_node("drive_left").visible, "The wheel must take the place of the arrows.")
		var hub: Vector2 = pad.wheel.position + pad.wheel.size * 0.5
		touch(3, hub + Vector2(0, -90), true)
		var turn := InputEventScreenDrag.new()
		turn.index = 3
		turn.position = hub + Vector2(90, 0)
		root.push_input(turn, true)
		pad._process(0.016)
		check(Input.get_action_strength("drive_right") > 0.7 and not Input.is_action_pressed("drive_left"), "Turning the wheel right must steer right.")
		touch(3, turn.position, false)
		for i in 90:
			pad._process(0.016)
		check(not Input.is_action_pressed("drive_right") and pad.wheel_turn == 0.0, "The wheel must return to the middle.")
		# Tilt: level runs straight, and more lean steers more.
		pad.set_steering("tilt")
		check(pad.lean(Vector3(0.1, -9.0, -3.0), 1.0) == 0.0, "A steady hand must drive straight.")
		check(pad.lean(Vector3(3.0, -9.0, -2.0), 1.0) > 0.3 and pad.lean(Vector3(-3.0, -9.0, -2.0), 1.0) < -0.3, "Leaning must steer to that side.")
		check(pad.lean(Vector3(3.0, -9.0, -2.0), 2.0) > pad.lean(Vector3(3.0, -9.0, -2.0), 1.0) + 0.1, "Tilt strength must matter.")
		pad.set_steering("buttons")
		check(pad.get_node("drive_left").visible and not pad.wheel.visible, "Buttons must come back.")
		tap(pad, "drive_camera")
		check(camera.cockpit, "View must enter the cockpit.")
		tap(pad, "drive_headlights")
		check(world.get_node("Car/Lights/LeftBeam").visible, "Lights must toggle.")
		check(not pad.get_node("fare_switch").visible, "No offers before registration.")
		career.register_car()
		var fares = world.get_node("TaxiFares")
		fares.set_physics_process(false)
		world.get_node("Car").freeze = true
		world.get_node("Car").position = fares.bays[0].origin
		fares.look_around()
		await process_frame
		await process_frame
		check(pad.get_node("fare_accept").visible, "Touch needs an Accept button.")
		tap(pad, "fare_accept")
		pad.refresh()
		check(world.get_node("TaxiFares").accepted and not pad.get_node("fare_accept").visible, "Accept must take the fare once.")
		tap(pad, "fare_switch")
		pad.refresh()
		check(not fares.accepted, "Cancel must end the trip.")
		tap(pad, "game_pause")
		check(paused, "Pause must work by touch.")
		career.hud.pause.toggle()
		check(not paused and not pad.get_node("game_pause").button_pressed, "Pause button must not stick.")
		tap(pad, "open_phone")
		check(career.phone.visible and career.phone.page == "Bank", "The phone must open at the bank.")
		career.phone.toggle()
	career.free()
	Start.clean(PATH)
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
