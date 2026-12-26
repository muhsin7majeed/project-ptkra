extends SceneTree

# Prints top speed, 0 to 60 km/h and stopping distance for every car, on a flat
# plain. Copy the figures into cars.gd after changing a car or the drive script:
# godot --headless --fixed-fps 60 --path . -s tools/measure_cars.gd
const Cars := preload("res://scenes/career/cars.gd")
const Builder := preload("res://scenes/vehicle/car_builder.gd")


func _initialize() -> void:
	call_deferred("run")


func run() -> void:
	var ground := Node3D.new()
	ground.set_meta(&"grip", 1.0)
	var body := StaticBody3D.new()
	var shape := CollisionShape3D.new()
	shape.shape = WorldBoundaryShape3D.new()
	body.add_child(shape)
	ground.add_child(body)
	root.add_child(ground)
	for id: String in Cars.LIST:
		var car := Builder.build({"id": id})
		car.position.y = 0.2
		root.add_child(car)
		for i in 60:
			await physics_frame
		Input.action_press(&"drive_accelerate")
		var sprint := 0.0
		var frames := 0
		var braked := -1.0
		while frames < 60 * 50:
			await physics_frame
			frames += 1
			var speed := car.linear_velocity.length() * 3.6
			if sprint == 0.0 and speed >= 60.0:
				sprint = frames / 60.0
			if car.position.z > 900.0:
				car.position.z = -900.0
		var top := car.linear_velocity.length() * 3.6
		Input.action_release(&"drive_accelerate")
		car.linear_velocity = car.basis.z * 60.0 / 3.6
		car.position.z = 0.0
		await physics_frame
		var from := car.position.z
		Input.action_press(&"drive_brake")
		while car.linear_velocity.z > 0.3:
			await physics_frame
		braked = car.position.z - from
		Input.action_release(&"drive_brake")
		print("%-8s top %.0f  sprint %.1f  stop %.1f" % [id, top, sprint, braked])
		car.free()
	quit()
