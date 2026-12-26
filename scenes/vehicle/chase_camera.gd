extends Camera3D

const CHASE_DISTANCE := 6.0
const CHASE_HEIGHT := 1.4
const LOOK_SPEED := 0.003

@onready var car := get_node("../Car")
@onready var status: Label = get_node("../HUD/Status")
@onready var title := status.text
@onready var seat := car.get_node_or_null("DriverEye") as Marker3D
@onready var chase_fov := fov

# Player settings.
static var look_scale := 1.0
static var shaking := true

var compact_hud := false
var cockpit := false
var looking := false
var glance := Vector2.ZERO

var sweep := PhysicsShapeQueryParameters3D.new()
var heading := 0.0
var last_position := Vector3.INF
var reach := 1.0
var trauma := 0.0
var rattle := 20.0
var shake_time := 0.0


func _ready() -> void:
	physics_interpolation_mode = PHYSICS_INTERPOLATION_MODE_OFF
	var sphere := SphereShape3D.new()
	sphere.radius = 0.25
	sweep.shape = sphere
	if car.has_signal(&"refitted"):
		car.refitted.connect(reseat)
	sweep.exclude = [car.get_rid()]
	sweep.collision_mask = 1 # Trees and poles would make it jump.


func _input(event: InputEvent) -> void:
	if seat != null and event.is_action_pressed(&"drive_camera"):
		cockpit = not cockpit
		seat.set_cockpit(cockpit)
		glance = Vector2.ZERO
		last_position = Vector3.INF
		fov = 70.0 if cockpit else chase_fov
	elif event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_RIGHT:
		if event.pressed:
			looking = true
			Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
		else:
			end_look()
	elif event is InputEventMouseMotion and looking:
		look_by(event.screen_relative)


# After a change of car: find the new seat and go back outside.
func reseat() -> void:
	seat = car.get_node_or_null("DriverEye")
	if cockpit:
		cockpit = false
		fov = chase_fov
	last_position = Vector3.INF


func look_by(motion: Vector2) -> void:
	glance -= motion * LOOK_SPEED * look_scale
	if cockpit:
		glance.x = clampf(glance.x, -1.92, 1.92)
		glance.y = clampf(glance.y, -0.6, 0.5)
	else:
		glance.x = wrapf(glance.x, -PI, PI)
		glance.y = clampf(glance.y, -1.05, 0.32)


func shake(amount: float, speed: float) -> void:
	if not shaking:
		return
	trauma = minf(1.0, trauma + amount)
	rattle = speed
	shake_time = randf() * 50.0


func apply_shake(delta: float) -> void:
	if trauma <= 0.0:
		return
	trauma = maxf(0.0, trauma - delta * 1.9)
	shake_time += delta * rattle
	var push := trauma * trauma
	h_offset = push * 0.16 * sin(shake_time * 1.3)
	v_offset = push * 0.13 * sin(shake_time * 1.7 + 2.0)
	rotate_object_local(Vector3.BACK, push * 0.045 * sin(shake_time * 1.1 + 4.0))


func _notification(what: int) -> void:
	if what == NOTIFICATION_APPLICATION_FOCUS_OUT or what == NOTIFICATION_EXIT_TREE:
		end_look()


func end_look() -> void:
	if looking:
		looking = false
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE


func _process(delta: float) -> void:
	var pose: Transform3D = car.get_global_transform_interpolated()
	if not looking:
		glance *= exp(-10.0 * delta)
	if cockpit:
		global_transform = pose * seat.transform
		rotate_object_local(Vector3.UP, glance.x)
		rotate_object_local(Vector3.RIGHT, glance.y)
	else:
		update_chase(pose, delta)
	apply_shake(delta)
	var gear_label := "R" if car.reversing else str(car.gear)
	if compact_hud:
		status.text = "%.0f km/h  ·  %s  ·  %.0f RPM" % [car.linear_velocity.length() * 3.6, gear_label, car.engine_rpm]
		return
	status.text = "%s\n%3.0f km/h  |  %s  |  %4.0f RPM  |  %d/4 wheels grounded\nWASD / arrows or stick + triggers · R / Y reset · Hold RMB to look" % [title, car.linear_velocity.length() * 3.6, gear_label, car.engine_rpm, car.grounded_wheels]
	if seat != null:
		status.text += " · C / R3 view"


func update_chase(pose: Transform3D, delta: float) -> void:
	var yaw := atan2(pose.basis.z.x, pose.basis.z.z)
	var blend := 1.0 - exp(-8.0 * delta)
	if last_position.distance_to(pose.origin) > 10.0:
		blend = 1.0
	last_position = pose.origin
	heading = lerp_angle(heading, yaw, blend)
	var focus := pose.origin + Vector3.UP * 1.25
	var offset := Vector3(0, CHASE_HEIGHT, -CHASE_DISTANCE).rotated(Vector3.RIGHT, -glance.y)
	offset = offset.rotated(Vector3.UP, heading + glance.x)
	sweep.transform = Transform3D(Basis.IDENTITY, focus)
	sweep.motion = offset
	var clear := get_world_3d().direct_space_state.cast_motion(sweep)[0]
	reach = minf(clear, lerpf(reach, 1.0, blend))
	global_transform = Transform3D(Basis.looking_at(-offset), focus + offset * reach)
