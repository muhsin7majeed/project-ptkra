extends SceneTree

# What the player feels: soft steering, a handbrake that slides the tail and
# leaves marks, and one wheel dropping into a hole on its own.
const Drive := preload("res://scenes/vehicle/quickstep_drive.gd")
const Builder := preload("res://scenes/vehicle/car_builder.gd")
var failed := false


func _initialize() -> void:
	call_deferred("run")


func run() -> void:
	var floor_body := StaticBody3D.new()
	var shape := CollisionShape3D.new()
	var slab := BoxShape3D.new()
	slab.size = Vector3(400, 1, 900)
	shape.shape = slab
	shape.position.y = -0.5
	floor_body.add_child(shape)
	var ground := Node3D.new()
	ground.set_meta(&"grip", 1.0)
	ground.add_child(floor_body)
	root.add_child(ground)
	for id: String in ["ace", "eugene", "kiri86"]:
		Drive.potholes = {}
		var car: RigidBody3D = Builder.build({"id": id, "registered": true})
		car.position.y = 0.4
		root.add_child(car)
		var marks := preload("res://scenes/vehicle/tire_marks.gd").new()
		root.add_child(marks)
		marks.setup(car)
		await wait(60)
		check(car.has_node("Horn") and car.get_node("Horn").stream != null, "%s has no horn." % id)
		# Driving straight on asphalt leaves nothing behind.
		await settle(car, 15.0)
		await wait(60)
		check(marks.skids == 0, "%s marked the road without sliding." % id)
		await settle(car, 8.0)
		# Steering comes on over several frames and settles without passing the end.
		Input.action_press("drive_left")
		await wait(3)
		var early := absf(car.steering)
		await wait(40)
		var late := absf(car.steering)
		check(early > 0.01 and early < late * 0.6, "%s steers in a jerk: %.3f then %.3f." % [id, early, late])
		Input.action_release("drive_left")
		await wait(40)
		check(absf(car.steering) < 0.02, "%s does not straighten up." % id)
		# Full brakes in a straight line, and a normal bend, leave no marks: ABS.
		await settle(car, 22.0)
		marks.skids = 0
		Input.action_press("drive_brake")
		await wait(45)
		check(marks.skids == 0 and car.linear_velocity.length() < 17.5, "%s skids under braking: %d marks, %.1f m/s." % [id, marks.skids, car.linear_velocity.length()])
		Input.action_release("drive_brake")
		await settle(car, 11.0)
		marks.skids = 0
		Input.action_press("drive_left")
		await wait(60)
		var worst: float = car.slip.max()
		check(marks.skids == 0 and car.angular_velocity.y > 0.45, "%s slides in a normal bend: %.1f m/s, turning %.2f." % [id, worst, car.angular_velocity.y])
		Input.action_release("drive_left")
		# Brake to a stop, keep holding, and it backs up; press again while rolling
		# back and it goes on backwards instead of braking.
		await settle(car, 4.0)
		Input.action_press("drive_brake")
		await wait(45)
		check(car.linear_velocity.z > -0.3 and not car.reversing, "%s must stop before it reverses." % id)
		await wait(90)
		check(car.reversing and car.linear_velocity.z < -1.0, "%s must back up once stopped: %.1f m/s." % [id, car.linear_velocity.z])
		Input.action_release("drive_brake")
		await wait(12)
		var back := car.linear_velocity.z
		Input.action_press("drive_brake")
		await wait(30)
		check(car.linear_velocity.z < back - 0.4, "%s must speed up backwards, not brake: %.1f then %.1f." % [id, back, car.linear_velocity.z])
		check(car.engine_rpm > 1000.0 and car.engine_load > 0.5, "The engine must work in reverse.")
		Input.action_release("drive_brake")
		# The handbrake stops the car, and swings the tail in a bend.
		await settle(car, 14.0)
		Input.action_press("handbrake")
		await wait(60)
		check(car.linear_velocity.length() < 11.0, "%s ignores the handbrake." % id)
		check(marks.skids > 20, "%s left only %d skid marks." % [id, marks.skids])
		await wait(260)
		check(car.linear_velocity.length() < 0.5 and car.global_basis.y.y > 0.99, "%s must come to rest on its wheels: %.2f m/s, up %.3f." % [id, car.linear_velocity.length(), car.global_basis.y.y])
		Input.action_release("handbrake")
		await settle(car, 14.0)
		Input.action_press("handbrake")
		Input.action_press("drive_left")
		await wait(50)
		var way := car.linear_velocity.normalized()
		var tail := rad_to_deg(car.global_basis.z.angle_to(way))
		check(tail > 12.0 and car.global_basis.y.y > 0.96, "%s should slide its tail: %.0f degrees." % [id, tail])
		Input.action_release("handbrake")
		Input.action_release("drive_left")
		# One wheel in a hole: that corner drops, the rest hold the car up.
		await settle(car, 0.0)
		await wait(60)
		var level := car.global_basis
		var corner: Vector3 = car.touching[0]
		Drive.potholes = {Vector2i(floori(corner.x / 8.0), floori(corner.z / 8.0)): [Vector4(corner.x, corner.y, corner.z, 0.5)]}
		check(Drive.hole_at(corner) > 0.08, "The hole is too shallow.")
		await wait(90)
		var lean := rad_to_deg(car.global_basis.y.angle_to(level.y))
		check(lean > 0.4 and lean < 5.0, "%s leans %.2f degrees with one wheel in a hole." % [id, lean])
		print("%s: steering %.2f then %.2f, tail out %.0f degrees, %d skids, leans %.1f degrees in a hole." % [id, early, late, tail, marks.skids, lean])
		marks.free()
		car.free()
	Drive.potholes = {}
	if not failed:
		print("Handling passed.")
	quit(int(failed))


# Back to the middle of the floor, straight, at this speed.
func settle(car: RigidBody3D, speed: float) -> void:
	car.global_transform = Transform3D(Basis.IDENTITY, Vector3(0, 0.1, -200))
	car.angular_velocity = Vector3.ZERO
	car.linear_velocity = Vector3(0, 0, speed)
	car.reset_physics_interpolation()
	await wait(10)


func wait(steps: int) -> void:
	for i in steps:
		await physics_frame


func check(condition: bool, message: String) -> void:
	if not condition:
		failed = true
		push_error(message)
		print(message)
