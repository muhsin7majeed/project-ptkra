extends Node

# Drives a camera round set stretches and prints frame times. It never reads or
# writes a career save. Results go to the log, so it also works on a phone:
# adb shell am start -n org.ptkr.preview/com.godot.game.GodotApp \
#   --esa command_line_params res://scenes/test/benchmark.tscn
const FRAMES := 420


func _ready() -> void:
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
	DisplayServer.screen_set_keep_on(true)
	var began := Time.get_ticks_msec()
	var world := preload("res://scenes/world/north_alappuzha.tscn").instantiate()
	world.career_mode = true
	world.vehicle_scene = preload("res://scenes/vehicle/kiri86.tscn")
	add_child(world)
	world.get_node("HUD").hide()
	say("load %d ms, screen %s" % [Time.get_ticks_msec() - began, get_viewport().get_visible_rect().size])
	var car: RigidBody3D = world.get_node("Car")
	car.freeze = true
	var traffic: Node3D = preload("res://scenes/traffic/traffic.gd").new()
	world.add_child(traffic)
	traffic.setup(world)
	for i in 30:
		await get_tree().process_frame
	var layout = world.layout
	var routes := {"lanes": [], "kumarakodi road": [], "pallana": [], "coast": [], "nh66": []}
	for lane: Dictionary in layout.lanes:
		if lane.points.size() > 30:
			for i in range(0, lane.points.size() - 7):
				routes.lanes.append([lane.points[i], lane.points[i + 6]])
	for span: Array in [["pallana", 335, 400], ["kumarakodi road", 400, 520], ["coast", 60, 300], ["nh66", 1240, 1560]]:
		for i in range(span[1], span[2]):
			routes[span[0]].append([layout.ring[i], layout.ring[i + 6]])
	var camera := Camera3D.new()
	camera.fov = 62.0
	camera.far = 1200.0
	camera.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	add_child(camera)
	camera.make_current()
	for setup: Array in [["day", 17.0, {}], ["night", 19.4, {}], ["day, no shadows", 17.0, {"shadows": false}], ["day, 75% resolution", 17.0, {"scale": 0.75}]]:
		world.weather.apply_time(setup[1] * 3600.0)
		world.get_node("Sun").shadow_enabled = setup[2].get("shadows", true)
		get_viewport().scaling_3d_scale = setup[2].get("scale", 1.0)
		for route: String in routes:
			if not setup[2].is_empty() and route != "lanes":
				continue
			var spots: Array = routes[route]
			var times := PackedFloat32Array()
			var last := 0
			for frame in FRAMES:
				var spot: Array = spots[int(float(frame) / FRAMES * spots.size())]
				car.position = spot[0]
				camera.look_at_from_position(spot[0] + Vector3.UP * 1.9, spot[1] + Vector3.UP * 1.2)
				await get_tree().process_frame
				var now := Time.get_ticks_usec()
				if frame > 15:
					times.append((now - last) * 0.001)
				last = now
			times.sort()
			say("%s, %s: median %.1f ms, 95%% under %.1f ms, worst %.1f ms, %dk triangles, %d draws" % [setup[0], route, times[times.size() / 2], times[int(times.size() * 0.95)], times[-1], RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME) / 1000, RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME)])
	say("done")
	get_tree().quit()


func say(text: String) -> void:
	print("BENCHMARK ", text)
