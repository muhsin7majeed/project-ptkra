extends RigidBody3D

const WHEEL_NAMES: Array[String] = ["wheel_fl", "wheel_fr", "wheel_rl", "wheel_rr"]
const CENTRE_OF_MASS := Vector3(0.0, 0.59, 0.0)
const SUSPENSION_REST := 0.28
const ANCHOR_LIFT := 0.17
const SPRING_RATE := 30_000.0
const DAMPING := 3850.0
const TIRE_CORNERING := 5200.0
const BRAKE_FORCE := 4150.0
const FINAL_DRIVE := 3.9
const GEARS: Array[float] = [3.60, 2.05, 1.38, 1.00, 0.78]

var grounded_wheels := 0
var loose_wheels := 0
var engine_rpm := 900.0
var gear := 1

var wheels: Array[Node3D] = []
var wheel_positions: Array[Vector3] = []
var wheel_bases: Array[Basis] = []
var wheel_spin := [0.0, 0.0, 0.0, 0.0]
var spawn: Transform3D
var steering := 0.0
var throttle := 0.0
var brake_was_down := false
var reversing := false
var reset_pending := false


func _ready() -> void:
	spawn = global_transform
	for wheel_name in WHEEL_NAMES:
		var wheel := $Quickstep.find_child(wheel_name, true, false) as Node3D
		wheels.append(wheel)
		wheel_positions.append(to_local(wheel.global_position))
		wheel_bases.append(wheel.basis)


func _physics_process(_delta: float) -> void:
	if Input.is_action_just_pressed(&"drive_reset"):
		reset_pending = true
		sleeping = false


func _integrate_forces(state: PhysicsDirectBodyState3D) -> void:
	if reset_pending:
		state.transform = spawn
		state.linear_velocity = Vector3.ZERO
		state.angular_velocity = Vector3.ZERO
		reset_physics_interpolation.call_deferred()
		steering = 0.0
		throttle = 0.0
		gear = 1
		brake_was_down = false
		reversing = false
		reset_pending = false
		return

	var step := state.step
	var forward := state.transform.basis.z
	var up := state.transform.basis.y
	var speed := state.linear_velocity.dot(forward)
	var throttle_input := Input.get_action_strength(&"drive_accelerate")
	var brake := Input.get_action_strength(&"drive_brake")
	var brake_down := brake > 0.0
	if brake_down and not brake_was_down:
		reversing = absf(speed) < 0.4 and throttle_input == 0.0
	if not brake_down or throttle_input > 0.0:
		reversing = false
	brake_was_down = brake_down
	throttle = move_toward(throttle, throttle_input, step * 4.0)

	var steering_input := Input.get_axis(&"drive_right", &"drive_left")
	var max_angle := deg_to_rad(lerpf(32.0, 7.0, smoothstep(3.0, 28.0, absf(speed))))
	steering = move_toward(steering, steering_input * max_angle, step * 2.4)

	var drive_force := drivetrain_force(speed, throttle)
	if reversing:
		drive_force = -3900.0 * brake * (1.0 - smoothstep(3.0, 7.0, -speed))
		brake = 0.0
	elif brake_down:
		drive_force = 0.0
	elif speed < -0.4 and throttle_input > 0.0:
		brake = throttle_input
		drive_force = 0.0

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
			travel = maxf(0.0, anchor.distance_to(contact.position) - radius)
			var offset: Vector3 = contact.position - state.transform.origin
			var velocity := state.linear_velocity + state.angular_velocity.cross(offset - state.transform.basis * CENTRE_OF_MASS)
			var normal: Vector3 = contact.normal
			var normal_load := clampf((SUSPENSION_REST - travel) * SPRING_RATE - velocity.dot(up) * DAMPING, 0.0, 12_000.0)
			var wheel_forward := forward.rotated(up, yaw).slide(normal).normalized()
			var sideways := normal.cross(wheel_forward)
			var rolling_speed := velocity.dot(wheel_forward)
			var brake_force := clampf(-rolling_speed * mass / (4.0 * step), -brake * BRAKE_FORCE, brake * BRAKE_FORCE)
			var rolling_drag := clampf(rolling_speed * 65.0, -420.0, 420.0)
			var push := drive_force * 0.5 if front else 0.0
			var tire := wheel_forward * (push + brake_force - rolling_drag) - sideways * velocity.dot(sideways) * TIRE_CORNERING
			var grip: float = contact.collider.get_parent().get_meta(&"grip", 0.62)
			if grip < 0.8:
				loose_wheels += 1
			state.apply_force(normal * normal_load + tire.limit_length(grip * normal_load), offset)
			wheel_spin[index] = fposmod(wheel_spin[index] + rolling_speed / radius * step, TAU)
		var visual_offset := Vector3.UP * (ANCHOR_LIFT - travel)
		var visual_basis := Basis(Vector3.UP, yaw) * wheel_bases[index] * Basis(Vector3.RIGHT, wheel_spin[index])
		wheels[index].transform = Transform3D(visual_basis, wheel_position + visual_offset)


func drivetrain_force(speed: float, pedal: float) -> float:
	var wheel_rpm := absf(speed) * 60.0 / (TAU * wheel_positions[0].y)
	var rpm := wheel_rpm * GEARS[gear - 1] * FINAL_DRIVE
	if rpm > 5500.0 and gear < GEARS.size():
		gear += 1
	elif rpm < 2350.0 and gear > 1:
		gear -= 1
	var ratio := GEARS[gear - 1] * FINAL_DRIVE
	engine_rpm = maxf(900.0 + 1000.0 * pedal, wheel_rpm * ratio)
	var torque := (155.0 + 45.0 * smoothstep(1000.0, 3400.0, engine_rpm)) * (1.0 - smoothstep(5500.0, 6800.0, engine_rpm))
	return (pedal * torque - (1.0 - pedal) * clampf(speed * 2.0, 0.0, 27.0)) * ratio * 0.9 / wheel_positions[0].y
