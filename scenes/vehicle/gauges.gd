extends Node3D

# Two backlit dials facing -Z, so they work in any car and at night.
const RADIUS := 0.052
const SWEEP := deg_to_rad(240.0)
const TOP_SPEED := 180.0
const TOP_RPM := 7.0

var car: Node
var speed_needle: Node3D
var rpm_needle: Node3D
var gear := Label3D.new()


func _ready() -> void:
	speed_needle = dial(0.062, TOP_SPEED, 9, 20.0)
	rpm_needle = dial(-0.062, TOP_RPM, 7, 1.0)
	letter(gear, Vector3(0, -0.036, -0.004), 0.00042)
	car = get_parent()
	while not car is RigidBody3D:
		car = car.get_parent()


func dial(x: float, _top: float, marks: int, step: float) -> Node3D:
	var face := MeshInstance3D.new()
	var disc := CylinderMesh.new()
	disc.top_radius = RADIUS
	disc.bottom_radius = RADIUS
	disc.height = 0.003
	face.mesh = disc
	face.rotation.x = PI * 0.5
	face.position.x = x
	face.material_override = flat(Color("10151a"))
	face.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(face)
	for k in marks + 1:
		var angle := sweep_angle(float(k) / marks)
		var way := Vector3(sin(angle), cos(angle), 0)
		var tick := bar(Vector3(0.0022, 0.0075, 0.001), Color("e8edf0"))
		tick.position = Vector3(x, 0, -0.003) + way * (RADIUS - 0.007)
		tick.rotation.z = -angle
		add_child(tick)
		if k % 2 == 0 or marks < 9:
			var number := Label3D.new()
			number.text = str(int(k * step))
			letter(number, Vector3(x, 0, -0.004) + way * (RADIUS - 0.0185), 0.00022)
	var pivot := Node3D.new()
	pivot.position = Vector3(x, 0, -0.006)
	var needle := bar(Vector3(0.0028, RADIUS * 0.82, 0.001), Color("ff5a36"))
	needle.position.y = RADIUS * 0.34
	pivot.add_child(needle)
	add_child(pivot)
	return pivot


# Seen from the driver's seat, +X is on the left.
func sweep_angle(share: float) -> float:
	return SWEEP * (0.5 - share)


func bar(size: Vector3, color: Color) -> MeshInstance3D:
	var part := MeshInstance3D.new()
	var box := BoxMesh.new()
	box.size = size
	part.mesh = box
	part.material_override = flat(color)
	part.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return part


func letter(label: Label3D, at: Vector3, pixel: float) -> void:
	label.position = at
	label.rotation.y = PI
	label.pixel_size = pixel
	label.font_size = 40
	label.outline_size = 0
	label.modulate = Color("e8edf0")
	add_child(label)


func flat(color: Color) -> StandardMaterial3D:
	var paint := StandardMaterial3D.new()
	paint.albedo_color = color
	paint.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	return paint


func _process(_delta: float) -> void:
	if not is_visible_in_tree():
		return
	var speed: float = car.linear_velocity.length() * 3.6
	speed_needle.rotation.z = -sweep_angle(clampf(speed / TOP_SPEED, 0.0, 1.0))
	rpm_needle.rotation.z = -sweep_angle(clampf(car.engine_rpm / 1000.0 / TOP_RPM, 0.0, 1.0))
	gear.text = "R" if car.reversing else str(car.gear)
