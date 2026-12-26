extends RigidBody3D

const SUSPENSION_REST := 0.28
const ANCHOR_LIFT := 0.17
const SPRING_RATE := 30_000.0
const DAMPING := 3850.0
const TIRE_CORNERING := 5200.0
const BRAKE_FORCE := 4150.0
const REVERSE_WAIT := 0.6 # Seconds.
const WHEELBASE := 2.55
const HANDBRAKE_FORCE := 5200.0
const FINAL_DRIVE := 3.9
const GEARS: Array[float] = [3.45, 2.06, 1.46, 1.12, 0.86]
const WIND_DRAG := 0.54
const ROLLING_FORCE := 39.0
const SHIFT_SECONDS := 0.30
const WHEEL_INERTIA := 1.1 # kg m²

@export var wheel_names: Array[String] = ["wheel_fl", "wheel_fr", "wheel_rl", "wheel_rr"]
@export var torque_scale := 1.0
# For the plain test scenes, which play one recording.
@export var engine_sound: AudioStream
@export var engine_reference := 1500.0
# How well the car copes with bad roads, 0 to 1: shallower potholes, more grip on dirt.
@export var rough_road := 0.0

signal refitted

var grounded_wheels := 0
var loose_wheels := 0
var engine_rpm := 900.0
var gear := 1
var shift_engagement := 1.0

var target_gear := 1
var shift_elapsed := SHIFT_SECONDS
var shift_delay := 0.0

var wheels: Array[Node3D] = []
var wheel_positions: Array[Vector3] = []
var wheel_bases: Array[Basis] = []
var wheel_offsets: Array[Vector3] = [] # From the middle of the wheel to its node.
var wheel_rates := [0.0, 0.0, 0.0, 0.0] # Radians a second.
var wheel_parent_inverses: Array[Transform3D] = []
var wheel_spin := [0.0, 0.0, 0.0, 0.0]
var spawn: Transform3D
var steering := 0.0
var throttle := 0.0
# Career cars steer softly and have a handbrake; the comparison car stays as it was.
var eased := false
var handbrake := 0.0
var slip := [0.0, 0.0, 0.0, 0.0] # Metres a second each tyre slides, for marks and squeal.
var touching: Array[Vector3] = [Vector3.INF, Vector3.INF, Vector3.INF, Vector3.INF]
var loose := [false, false, false, false]
var holes_were := [0.0, 0.0, 0.0, 0.0]
var brake_was_down := false
var standing := 0.0 # Seconds stopped with the brake still held.
# How hard the engine works, 0 to 1, and which one it is.
var engine_load := 0.0
var engine_id := ""
var has_turbo := false
var crackles := false
var idle_rpm := 900.0
var red_rpm := 5050.0
var brake_applied := false
var reversing := false
var reset_pending := false
# Worn patches by 8 m cell: position, with the radius in w. Set by the world.
static var potholes := {}
const DEEPEST := 0.13 # Metres.
# Litres left. Below zero the engine only limps, so nobody is stranded.
var fuel := INF
var mileage := 6.0
var jolt := 0.0 # Deepest drop since it was last read, 0 to 1.


func _ready() -> void:
	spawn = global_transform
	find_wheels()


func find_wheels() -> void:
	wheels.clear()
	wheel_positions.clear()
	wheel_bases.clear()
	wheel_offsets.clear()
	wheel_parent_inverses.clear()
	var to_car := global_transform.affine_inverse()
	for wheel_name in wheel_names:
		var wheel := find_child(wheel_name, true, false) as Node3D
		var rest_pose := to_car * wheel.global_transform
		wheels.append(wheel)
		# Some models hang a wheel from its outer face. Turning it there would
		# swing it out of the arch, so everything works from its middle.
		var hub := middle_of(wheel, to_car, rest_pose.origin)
		wheel_offsets.append(rest_pose.origin - hub)
		wheel_positions.append(hub)
		wheel_bases.append(rest_pose.basis)
		wheel_parent_inverses.append((to_car * wheel.get_parent_node_3d().global_transform).affine_inverse())


func _physics_process(_delta: float) -> void:
	burn(_delta)
	if Input.is_action_just_pressed(&"drive_reset"):
		reset_pending = true
		sleeping = false


static func middle_of(wheel: Node3D, to_car: Transform3D, fallback: Vector3) -> Vector3:
	var meshes: Array = wheel.find_children("*", "MeshInstance3D", true, false)
	if wheel is MeshInstance3D:
		meshes.append(wheel)
	if meshes.is_empty():
		return fallback
	var bounds := AABB()
	for i in meshes.size():
		var box: AABB = to_car * meshes[i].global_transform * meshes[i].get_aabb()
		bounds = box if i == 0 else bounds.merge(box)
	return bounds.get_center()


# Hard acceleration drinks more; idling drinks a little.
func burn(delta: float) -> void:
	if fuel == INF or freeze:
		return
	var kilometres := linear_velocity.length() * delta / 1000.0
	fuel = maxf(0.0, fuel - kilometres / mileage * (0.75 + 0.6 * throttle) - delta * 0.00012)


# Becomes another car without leaving the world, so traffic, cameras and the map
# keep hold of the same body.
func refit(choice: Dictionary) -> void:
	var fresh: RigidBody3D = load("res://scenes/vehicle/car_builder.gd").build(choice)
	for child in get_children():
		if child.has_meta(&"foreign"):
			continue
		remove_child(child)
		child.queue_free()
	for key in ["mass", "center_of_mass", "torque_scale", "rough_road", "eased", "engine_id", "idle_rpm", "red_rpm", "has_turbo", "crackles", "wheel_names"]:
		set(key, fresh.get(key))
	set_meta(&"choice", choice)
	set_meta(&"tank", fresh.get_meta(&"tank"))
	for child in fresh.get_children():
		fresh.remove_child(child)
		add_child(child)
	fresh.free()
	find_wheels()
	refitted.emit()


# Keys and buttons are all or nothing, so the wheel is turned as arms would turn
# it: quick to begin, softer near the end, slower at speed, and quicker back to
# the middle. A stick or a touch wheel already says how far, and is followed.
func ease_steering(input: float, most: float, speed: float, step: float) -> void:
	var wanted := input * most
	var returning := absf(wanted) < absf(steering) or wanted * steering < 0.0
	var pace := lerpf(8.5, 4.5, smoothstep(4.0, 26.0, speed)) * (1.5 if returning else 1.0)
	var change := (wanted - steering) * (1.0 - exp(-pace * step))
	steering += clampf(change, -step * 2.0, step * 2.0)


func _integrate_forces(state: PhysicsDirectBodyState3D) -> void:
	if reset_pending:
		state.transform = spawn
		state.linear_velocity = Vector3.ZERO
		state.angular_velocity = Vector3.ZERO
		reset_physics_interpolation.call_deferred()
		steering = 0.0
		throttle = 0.0
		gear = 1
		target_gear = 1
		engine_rpm = 900.0
		shift_elapsed = SHIFT_SECONDS
		shift_delay = 0.0
		shift_engagement = 1.0
		brake_was_down = false
		standing = 0.0
		brake_applied = false
		reversing = false
		wheel_rates.fill(0.0)
		reset_pending = false
		return

	var step := state.step
	var forward := state.transform.basis.z
	var up := state.transform.basis.y
	var speed := state.linear_velocity.dot(forward)
	var throttle_input := Input.get_action_strength(&"drive_accelerate")
	var brake := Input.get_action_strength(&"drive_brake")
	var brake_down := brake > 0.0
	# The pedal brakes while rolling forward. Pressed at a standstill, or while
	# already rolling back, it reverses. Held after a stop, it waits a moment first.
	standing = standing + step if brake_down and absf(speed) < 0.4 else 0.0
	if not brake_down or throttle_input > 0.0:
		reversing = false
	elif speed < (-0.4 if brake_was_down else 0.4) or standing > REVERSE_WAIT:
		reversing = true
	brake_was_down = brake_down
	throttle = move_toward(throttle, throttle_input, step * 4.0)

	var steering_input := Input.get_axis(&"drive_right", &"drive_left")
	var max_angle := steering_room(state, speed, signf(steering_input)) if eased else deg_to_rad(lerpf(32.0, 7.0, smoothstep(3.0, 28.0, absf(speed))))
	if eased:
		ease_steering(steering_input, max_angle, absf(speed), step)
	else:
		steering = move_toward(steering, steering_input * max_angle, step * 2.4)
	handbrake = Input.get_action_strength(&"handbrake") if eased else 0.0

	var ground_velocity := state.linear_velocity.slide(Vector3.UP)
	state.apply_central_force(-WIND_DRAG * ground_velocity.length() * ground_velocity)

	var drive_force := drivetrain_force(speed, brake if reversing else throttle, step)
	engine_load = (brake if reversing else throttle) * shift_engagement
	if reversing:
		drive_force = -3900.0 * brake * (1.0 - smoothstep(3.0, 7.0, -speed))
		brake = 0.0
	elif brake_down:
		drive_force = 0.0
	elif speed < -0.4 and throttle_input > 0.0:
		brake = throttle_input
		drive_force = 0.0
	brake_applied = brake > 0.0

	grounded_wheels = 0
	loose_wheels = 0
	for index in wheels.size():
		var wheel_position := wheel_positions[index]
		var radius := wheel_position.y
		var anchor := state.transform * (wheel_position + Vector3.UP * ANCHOR_LIFT)
		var front := index < 2
		var yaw := steering if front else 0.0
		var query := PhysicsRayQueryParameters3D.create(anchor, anchor - up * (SUSPENSION_REST + radius), 1, [get_rid()])
		var contact := state.get_space_state().intersect_ray(query)
		var travel := SUSPENSION_REST
		if not contact.is_empty() and contact.normal.dot(up) > 0.4:
			grounded_wheels += 1
			var hole := hole_at(contact.position) * (1.0 - 0.45 * rough_road)
			jolt = maxf(jolt, hole / DEEPEST * clampf(absf(speed) / 9.0, 0.0, 1.0))
			# Climbing out, the edge of the hole holds the wheel back.
			var climb := clampf((holes_were[index] - hole) / step, 0.0, 2.5)
			holes_were[index] = hole
			travel = clampf(anchor.distance_to(contact.position) - radius + hole, 0.0, SUSPENSION_REST)
			var offset: Vector3 = contact.position - state.transform.origin
			var velocity := state.linear_velocity + state.angular_velocity.cross(offset - state.transform.basis * center_of_mass)
			var normal: Vector3 = contact.normal
			var normal_load := clampf((SUSPENSION_REST - travel) * SPRING_RATE - velocity.dot(up) * DAMPING, 0.0, 12_000.0)
			var wheel_forward := forward.rotated(up, yaw).slide(normal).normalized()
			var sideways := normal.cross(wheel_forward)
			var rolling_speed := velocity.dot(wheel_forward)
			var brake_force := clampf(-rolling_speed * mass / (4.0 * step), -brake * BRAKE_FORCE, brake * BRAKE_FORCE)
			var rolling_drag := clampf(rolling_speed * 65.0, -ROLLING_FORCE, ROLLING_FORCE)
			var push := drive_force * 0.5 if front else 0.0
			var side_speed := velocity.dot(sideways)
			var locked := handbrake if not front else 0.0
			# A locked wheel drags along instead of rolling, and no longer steers.
			brake_force += clampf(-rolling_speed * mass / (2.0 * step), -locked * HANDBRAKE_FORCE, locked * HANDBRAKE_FORCE)
			brake_force -= signf(rolling_speed) * climb * normal_load * 0.32
			var corner := side_speed * TIRE_CORNERING * (1.0 - 0.72 * locked)
			var grip: float = contact.collider.get_parent().get_meta(&"grip", 0.62)
			if grip < 0.8:
				loose_wheels += 1
				grip = lerpf(grip, 0.8, rough_road * 0.6)
			var most := grip * normal_load * (1.0 - 0.22 * locked)
			if eased and locked < 0.1:
				# ABS: the brakes only take the grip that cornering leaves over.
				var left := sqrt(maxf(0.0, pow(0.98 * most, 2.0) - pow(minf(absf(corner), 0.9 * most), 2.0)))
				brake_force = clampf(brake_force, -left, left)
			var tire := wheel_forward * (push + brake_force - rolling_drag) - sideways * corner
			state.apply_force(normal * normal_load + tire.limit_length(most), offset)
			touching[index] = contact.position
			loose[index] = grip < 0.8
			# A tyre only slides once it is asked for more than it can hold.
			var asked := tire.length() / maxf(most, 1.0)
			slip[index] = maxf(absf(side_speed) * smoothstep(1.0, 1.5, asked), absf(rolling_speed) * locked)
			wheel_rates[index] = rolling_speed / radius * (1.0 - locked)
		else:
			spin_free(index, drive_force, brake, radius, step)
			touching[index] = Vector3.INF
			slip[index] = 0.0
		wheel_spin[index] = fposmod(wheel_spin[index] + wheel_rates[index] * step, TAU)
		var visual_offset := Vector3.UP * (ANCHOR_LIFT - travel)
		var turned := Basis(Vector3.UP, yaw) * Basis(Vector3.RIGHT, wheel_spin[index])
		wheels[index].transform = wheel_parent_inverses[index] * Transform3D(turned * wheel_bases[index], wheel_position + turned * wheel_offsets[index] + visual_offset)


# How far the front wheels may turn: about as much as the tyres can use at this
# speed, a little more so that too fast is still too fast, and further to catch
# a slide.
func steering_room(state: PhysicsDirectBodyState3D, speed: float, side: float) -> float:
	var usable := atan(WHEELBASE * 9.8 / maxf(speed * speed, 1.0))
	var flat := state.linear_velocity.slide(state.transform.basis.y)
	var sliding := 0.0
	if speed > 4.0:
		sliding = maxf(0.0, side * state.transform.basis.z.signed_angle_to(flat, state.transform.basis.y))
	return minf(deg_to_rad(32.0), usable + deg_to_rad(1.2 + 3.4 * smoothstep(15.0, 26.0, speed)) + sliding)


# Engine speed as the driver sees and hears it. Every engine shares one gearbox
# underneath, stretched between its own idle and red line.
func shown_rpm() -> float:
	return idle_rpm + (engine_rpm - 900.0) * (red_rpm - idle_rpm) / (5050.0 - 900.0)


# A wheel off the ground keeps turning. The engine speeds up the front ones, the
# brakes stop any of them, and otherwise they run down slowly.
func spin_free(index: int, drive_force: float, brake: float, radius: float, step: float) -> void:
	var rate: float = wheel_rates[index]
	if index < 2 and brake == 0.0:
		rate += drive_force * 0.5 * radius / WHEEL_INERTIA * step
		rate = clampf(rate, -12.0 / radius, 60.0 / radius)
	rate = move_toward(rate, 0.0, brake * BRAKE_FORCE * radius / WHEEL_INERTIA * step)
	wheel_rates[index] = rate * exp(-0.35 * step)


# How deep the ground is here, in metres: a steep edge and a rough, flat floor.
static func hole_at(point: Vector3) -> float:
	var depth := 0.0
	for hole: Vector4 in potholes.get(Vector2i(floori(point.x / 8.0), floori(point.z / 8.0)), []):
		var away := Vector2(point.x - hole.x, point.z - hole.z).length() / hole.w
		if away < 1.0 and absf(point.y - hole.y) < 0.4:
			depth = maxf(depth, depth_of(hole.w) * (1.0 - smoothstep(0.7, 1.0, away)))
	return depth


static func depth_of(radius: float) -> float:
	return clampf(0.045 + 0.095 * radius, 0.06, DEEPEST)


func drivetrain_force(speed: float, pedal: float, step: float) -> float:
	var wheel_rpm := absf(speed) * 60.0 / (TAU * wheel_positions[0].y)
	update_gearbox(wheel_rpm, pedal, step)
	var ratio := GEARS[gear - 1] * FINAL_DRIVE
	var target_rpm := maxf(900.0 + 1100.0 * pedal, wheel_rpm * ratio)
	engine_rpm = lerpf(engine_rpm, target_rpm, 1.0 - exp(-18.0 * step))
	var torque := lerpf(102.0, 129.0, smoothstep(950.0, 2500.0, engine_rpm))
	torque *= 1.0 - 0.33 * smoothstep(3300.0, 5700.0, engine_rpm)
	torque *= 1.0 - smoothstep(5700.0, 6350.0, engine_rpm)
	if fuel <= 0.0:
		torque *= 0.3 * (1.0 - smoothstep(4.0, 9.0, speed))
	var engine_brake := (1.0 - pedal) * clampf(speed * 1.0, 0.0, 21.0)
	return shift_engagement * (pedal * torque * torque_scale - engine_brake) * ratio * 0.90 / wheel_positions[0].y


func update_gearbox(wheel_rpm: float, pedal: float, step: float) -> void:
	if shift_elapsed >= SHIFT_SECONDS:
		shift_delay = maxf(0.0, shift_delay - step)
		var rpm := wheel_rpm * GEARS[gear - 1] * FINAL_DRIVE
		if shift_delay == 0.0 and not reversing:
			if pedal > 0.04 and rpm > lerpf(2750.0, 5050.0, pedal) and gear < GEARS.size():
				target_gear = gear + 1
				shift_elapsed = 0.0
			elif rpm < lerpf(1350.0, 2620.0, pedal) and gear > 1:
				target_gear = gear - 1
				shift_elapsed = 0.0
	if shift_elapsed < SHIFT_SECONDS:
		shift_elapsed = minf(SHIFT_SECONDS, shift_elapsed + step)
		var progress := shift_elapsed / SHIFT_SECONDS
		if progress >= 0.43:
			gear = target_gear
		shift_engagement = 1.0 - 0.79 * smoothstep(0.0, 0.35, progress) + 0.79 * smoothstep(0.48, 1.0, progress)
		if shift_elapsed >= SHIFT_SECONDS:
			shift_delay = 0.28
