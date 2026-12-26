extends Node3D

# Working dials that cover the ones printed on each car's own panel, at the same
# place, size and tilt. Cars without a panel get a small screen. They face -Z.
const SWEEP := deg_to_rad(240.0)
const FACE := Color("0d1115")
const INK := Color("e8edf0")
const RED := Color("ff5a36")
const FULL := {"speed": 180.0, "rpm": 8.0, "fuel": 1.0}
# Kind, sideways place (+ is the driver's left), height and radius.
const USUAL := [["speed", -0.062, 0.0, 0.052], ["rpm", 0.062, 0.0, 0.052]]

var dials: Array = USUAL
var screen := Vector2.ZERO # Size of a screen behind the dials, if any.
var car: Node
var needles := {}
var speed_needle: Node3D
var gear := Label3D.new()


func _ready() -> void:
	if screen != Vector2.ZERO:
		var back := bar(Vector3(screen.x, screen.y, 0.012), FACE)
		back.position.z = 0.009
		add_child(back)
		var rim := bar(Vector3(screen.x + 0.008, screen.y + 0.008, 0.01), Color("2a2f33"))
		rim.position.z = 0.012
		add_child(rim)
	for item: Array in dials:
		needles[item[0]] = dial(item[0], Vector2(item[1], item[2]), item[3])
	speed_needle = needles.speed
	var main: Array = dials[0]
	letter(gear, Vector3(main[1], main[2] - main[3] * 0.62, -0.004), main[3] * 0.0088)
	car = get_parent()
	while not car is RigidBody3D:
		car = car.get_parent()


func dial(kind: String, at: Vector2, radius: float) -> Node3D:
	var face := MeshInstance3D.new()
	var disc := CylinderMesh.new()
	disc.top_radius = radius
	disc.bottom_radius = radius
	disc.height = 0.003
	face.mesh = disc
	face.rotation.x = PI * 0.5
	face.position = Vector3(at.x, at.y, 0)
	face.material_override = flat(FACE)
	face.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(face)
	var marks: int = {"speed": 9, "rpm": 8, "fuel": 4}[kind]
	for k in marks + 1:
		var angle := sweep_angle(float(k) / marks)
		var way := Vector3(sin(angle), cos(angle), 0)
		var hot := kind == "rpm" and k >= 7 or kind == "fuel" and k == 0
		var tick := bar(Vector3(radius * 0.045, radius * 0.16, 0.001), RED if hot else INK)
		tick.position = Vector3(at.x, at.y, -0.003) + way * radius * 0.86
		tick.rotation.z = -angle
		add_child(tick)
		var text := ""
		match kind:
			"speed": text = str(k * 20) if k % 2 == 0 else ""
			"rpm": text = str(k) if k % 2 == 0 else ""
			"fuel": text = {0: "E", 4: "F"}.get(k, "")
		if text:
			var number := Label3D.new()
			number.text = text
			letter(number, Vector3(at.x, at.y, -0.004) + way * radius * 0.6, radius * (0.0044 if kind != "fuel" else 0.0066))
	var pivot := Node3D.new()
	pivot.position = Vector3(at.x, at.y, -0.006)
	var needle := bar(Vector3(radius * 0.055, radius * 0.82, 0.001), RED)
	needle.position.y = radius * 0.34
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
	label.modulate = INK
	add_child(label)


func flat(color: Color) -> StandardMaterial3D:
	var paint := StandardMaterial3D.new()
	paint.albedo_color = color
	paint.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	return paint


func turn(kind: String, value: float) -> void:
	if needles.has(kind):
		needles[kind].rotation.z = -sweep_angle(clampf(value / FULL[kind], 0.0, 1.0))


func _process(_delta: float) -> void:
	if not is_visible_in_tree():
		return
	turn("speed", car.linear_velocity.length() * 3.6)
	turn("rpm", car.shown_rpm() / 1000.0)
	turn("fuel", 0.6 if not is_finite(car.fuel) else car.fuel / car.get_meta(&"tank", 40.0))
	gear.text = "R" if car.reversing else str(car.gear)
