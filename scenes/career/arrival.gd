extends CanvasLayer

# How the player arrives at a car. A new one is shown off first: the camera walks
# round it while its name stands beside it. Then, and on every other arrival, the
# view glides to its place behind the car and the driving screen fades in.
signal done

const Style := preload("res://scenes/career/style.gd")
const WALK := 7.0 # Seconds round a new car.
const GLIDE := 1.9

var world: Node3D
var hud: Control
var touch: Control
var car: RigidBody3D
var view: Camera3D
var eye := Camera3D.new()
var words := Control.new()
var clock := 0.0
var walking := false
var from := {} # Where the glide starts, seen from the car.


func setup(owner_world: Node3D, owner_hud: Control, keys: Control) -> void:
	name = "Arrival"
	layer = 30
	world = owner_world
	hud = owner_hud
	touch = keys
	car = world.get_node("Car")
	view = world.get_node("Camera")
	eye.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	eye.near = 0.1
	eye.far = view.far
	world.add_child(eye)
	hud.modulate.a = 0.0
	if touch:
		touch.modulate.a = 0.0


# A new car, with its name and a line below it.
func show_off(title: String, below: String) -> void:
	walking = true
	car.freeze = true
	words.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	words.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(words)
	Style.shade(words, Vector2.ZERO, Vector2.RIGHT, 0.7, 0.5)
	Style.shade(words, Vector2.DOWN, Vector2.ZERO, 0.5, 0.3)
	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation", -4)
	Style.place(column, Rect2(0, 1, 0, 0), Rect2(60, -250, 700, 190))
	words.add_child(column)
	column.add_child(Style.text("Yours now", 26, Style.AMBER, 600, 80))
	column.add_child(Style.text(title, 88, Style.WHITE, 700, 75))
	column.add_child(Style.text(below, 22, Style.SOFT, 400))
	words.modulate.a = 0.0
	_process(0.0)
	eye.make_current()


func glide() -> void:
	walking = false
	clock = 0.0
	if from.is_empty():
		# Start to one side, a little higher and further away.
		var here := seen_from_car(view.global_position)
		from = {"turn": here.turn + 1.05, "reach": here.reach + 4.0, "up": here.up + 1.5, "fov": 40.0}
	_process(0.0)
	eye.make_current()


# A place as a turn round the car, a distance and a height.
func seen_from_car(at: Vector3) -> Dictionary:
	var gap := at - car.global_position
	return {"turn": atan2(gap.x, gap.z), "reach": Vector2(gap.x, gap.z).length(), "up": gap.y}


func stand(place: Dictionary) -> Vector3:
	return car.global_position + Vector3(sin(place.turn) * place.reach, place.up, cos(place.turn) * place.reach)


func _process(delta: float) -> void:
	clock += delta
	var middle := car.get_global_transform_interpolated().origin + Vector3.UP * 0.62
	if walking:
		var share := clampf(clock / WALK, 0.0, 1.0)
		var nose := atan2(car.global_basis.z.x, car.global_basis.z.z)
		from = {"turn": nose + lerpf(0.95, -1.75, share), "reach": lerpf(5.4, 6.4, share), "up": lerpf(0.75, 1.55, smoothstep(0.0, 1.0, share)), "fov": 38.0}
		eye.fov = from.fov
		eye.look_at_from_position(stand(from), middle)
		# The car stands right of the words.
		eye.h_offset = -0.9 * (1.0 - smoothstep(0.75, 1.0, share))
		words.modulate.a = smoothstep(0.3, 1.1, clock) * (1.0 - smoothstep(WALK - 0.9, WALK - 0.1, clock))
		if clock >= WALK:
			glide()
		return
	var share := clampf(clock / GLIDE, 0.0, 1.0)
	share = share * share * (3.0 - 2.0 * share)
	var to := seen_from_car(view.global_position)
	var way := {"turn": lerp_angle(from.turn, to.turn, share), "reach": lerpf(from.reach, to.reach, share), "up": lerpf(from.up, to.up, share)}
	eye.h_offset = lerpf(eye.h_offset, 0.0, share)
	eye.fov = lerpf(from.fov, view.fov, share)
	var at := stand(way)
	var facing := Basis.looking_at(middle - at).get_rotation_quaternion()
	eye.global_transform = Transform3D(Basis(facing.slerp(view.global_basis.get_rotation_quaternion(), share)), at)
	if car.freeze:
		car.freeze = false
	hud.modulate.a = smoothstep(0.55, 1.0, clock / GLIDE)
	if touch:
		touch.modulate.a = hud.modulate.a
	if clock >= GLIDE:
		finish()


func finish() -> void:
	set_process(false)
	car.freeze = false
	hud.modulate.a = 1.0
	if touch:
		touch.modulate.a = 1.0
	view.make_current()
	eye.queue_free()
	done.emit()
	queue_free()


# Any key moves on from the walk round.
func _input(event: InputEvent) -> void:
	if walking and clock > 0.7 and event.is_pressed() and not event is InputEventMouseMotion:
		get_viewport().set_input_as_handled()
		glide()
