extends Camera3D

const CHASE_DISTANCE := 6.0
const CHASE_HEIGHT := 1.4
const FAR_DISTANCE := 9.0
const FAR_HEIGHT := 2.6
const LOOK_SPEED := 0.003
const LOOK_AHEAD := 1.3 # Metres beyond the car, at speed.
# The view key goes through these.
const VIEWS := ["near", "driver", "far", "bonnet"]
# The nearest thing drawn. Further off keeps distant surfaces from flickering.
const CLEAR := 0.2
const STIFF_SLOW := 5.5
const STIFF_FAST := 8.0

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
var view := 0
var hood := Vector3.INF # A place on the bonnet, found when first needed.
var looking := false
var glance := Vector2.ZERO

var sweep := PhysicsShapeQueryParameters3D.new()
var heading := 0.0
var turning := 0.0 # How fast the heading changes.
var height := 0.0
var pull := 0.0
var speed_before := 0.0
var backing := 0.0 # Seconds spent in reverse.
var swing := 0.0 # 0 behind the car, 1 in front of it.
var since_look := 9.0
var peek := 0.0
var last_position := Vector3.INF
var reach := 1.0
var trauma := 0.0
var rattle := 20.0
var shake_time := 0.0


func _ready() -> void:
	physics_interpolation_mode = PHYSICS_INTERPOLATION_MODE_OFF
	near = CLEAR
	var sphere := SphereShape3D.new()
	sphere.radius = 0.25
	sweep.shape = sphere
	if car.has_signal(&"refitted"):
		car.refitted.connect(reseat)
	sweep.exclude = [car.get_rid()]
	sweep.collision_mask = 1 # Trees and poles would make it jump.


func _input(event: InputEvent) -> void:
	if not car.visible:
		return # Nobody is driving yet, and keys may be typing a name.
	if event.is_action_pressed(&"drive_camera"):
		use_view((view + 1) % VIEWS.size())
	elif event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_RIGHT:
		if event.pressed:
			looking = true
			Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
		else:
			end_look()
	elif event is InputEventMouseMotion and looking:
		look_by(event.screen_relative)


func use_view(which: int) -> void:
	if VIEWS[which] == "driver" and seat == null:
		which += 1
	view = which
	var inside: bool = VIEWS[view] == "driver"
	if inside != cockpit:
		cockpit = inside
		seat.set_cockpit(cockpit)
	glance = Vector2.ZERO
	last_position = Vector3.INF
	fov = 70.0 if cockpit or VIEWS[view] == "bonnet" else chase_fov
	near = 0.06 if cockpit else CLEAR


# The top of the bonnet, a little ahead of the windscreen.
func find_hood() -> Vector3:
	var front := 2.0
	var top := 0.9
	var here: Transform3D = car.global_transform.affine_inverse()
	for part: MeshInstance3D in car.find_children("*", "MeshInstance3D", true, false):
		if part.mesh != null and part.is_visible_in_tree():
			var box: AABB = here * part.global_transform * part.get_aabb()
			front = maxf(front, box.end.z) if box.end.z < 3.5 else front
	if seat != null:
		top = seat.position.y - 0.02
	return Vector3(0, top, front - 0.75)


# After a change of car: find the new seat and go back outside.
func reseat() -> void:
	seat = car.get_node_or_null("DriverEye")
	hood = Vector3.INF
	if cockpit:
		cockpit = false
		view = 0
		fov = chase_fov
		near = CLEAR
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
	if last_position.distance_to(pose.origin) > 10.0:
		snap_to(pose)
	last_position = pose.origin
	settle_glance(delta)
	if cockpit:
		global_transform = pose * seat.transform
		# Drivers look a little into the bend.
		peek = lerpf(peek, car.steering * 0.3, 1.0 - exp(-5.0 * delta))
		rotate_object_local(Vector3.UP, glance.x + peek)
		rotate_object_local(Vector3.RIGHT, glance.y)
	elif VIEWS[view] == "bonnet":
		if hood == Vector3.INF:
			hood = find_hood()
		global_transform = pose * Transform3D(Basis(Vector3.UP, PI), hood)
		rotate_object_local(Vector3.UP, glance.x)
		rotate_object_local(Vector3.RIGHT, glance.y - 0.05)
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


# A view the player has chosen stays while the car stands. Driving off brings it
# gently back behind the car.
func settle_glance(delta: float) -> void:
	if looking:
		since_look = 0.0
		return
	since_look += delta
	if car.linear_velocity.length() > 1.2 and since_look > 0.7:
		glance *= exp(-3.0 * delta)


func snap_to(pose: Transform3D) -> void:
	heading = atan2(pose.basis.z.x, pose.basis.z.z)
	turning = 0.0
	height = pose.origin.y
	pull = 0.0
	backing = 0.0
	swing = 0.0
	speed_before = 0.0
	glance = Vector2.ZERO


# The camera hangs on a spring behind the car. It swings out in bends, falls
# back under power, rides over bumps softly, and moves to the front in reverse.
func update_chase(pose: Transform3D, delta: float) -> void:
	delta = minf(delta, 0.05)
	var velocity: Vector3 = car.linear_velocity
	var speed := velocity.length()
	var forward := velocity.dot(pose.basis.z)
	# Aim between where the car points and where it is really going.
	var target := atan2(pose.basis.z.x, pose.basis.z.z)
	if forward > 3.0:
		target = lerp_angle(target, atan2(velocity.x, velocity.z), 0.35 * smoothstep(3.0, 10.0, forward))
	var stiff := lerpf(STIFF_SLOW, STIFF_FAST, smoothstep(3.0, 25.0, speed))
	turning += (stiff * stiff * angle_difference(heading, target) - 2.0 * stiff * turning) * delta
	heading = wrapf(heading + turning * delta, -PI, PI)
	# Reverse for a moment, not just a twitch, and the view goes round.
	if car.reversing and forward < -0.5:
		backing = minf(backing + delta, 0.5)
	elif forward > 0.6 or car.throttle > 0.15:
		# Letting go of the pedal keeps the view; only driving off turns it back.
		backing = maxf(backing - delta * 2.0, 0.0)
	swing = lerpf(swing, 1.0 if backing > 0.25 else 0.0, 1.0 - exp(-3.4 * delta))
	var push := clampf((forward - speed_before) / delta * 0.07, -0.45, 0.6)
	speed_before = forward
	pull = lerpf(pull, push, 1.0 - exp(-2.6 * delta))
	height = lerpf(height, pose.origin.y, 1.0 - exp(-11.0 * delta))
	fov = chase_fov + 9.0 * smoothstep(7.0, 36.0, speed)
	var focus := Vector3(pose.origin.x, height + 1.25, pose.origin.z) + pose.basis.z.slide(Vector3.UP) * LOOK_AHEAD * (1.0 - 2.0 * swing) * smoothstep(1.0, 9.0, speed)
	var far: bool = VIEWS[view] == "far"
	var away := (FAR_DISTANCE if far else CHASE_DISTANCE) + 0.8 * smoothstep(6.0, 34.0, speed) + pull * (1.0 - swing)
	var offset := Vector3(0, FAR_HEIGHT if far else CHASE_HEIGHT, -away).rotated(Vector3.RIGHT, -glance.y)
	offset = offset.rotated(Vector3.UP, heading + glance.x + swing * PI)
	sweep.transform = Transform3D(Basis.IDENTITY, focus)
	sweep.motion = offset
	var clear := get_world_3d().direct_space_state.cast_motion(sweep)[0]
	reach = minf(clear, lerpf(reach, 1.0, 1.0 - exp(-8.0 * delta)))
	global_transform = Transform3D(Basis.looking_at(-offset), focus + offset * reach)
	rotate_object_local(Vector3.BACK, clampf(turning * speed * 0.0014, -0.022, 0.022))
