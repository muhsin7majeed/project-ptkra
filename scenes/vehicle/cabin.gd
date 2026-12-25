extends Marker3D

# Right-hand cockpit for the pack cars, whose bodies have windows but no dashboard.
# The marker is the driver's eye. Everything else is placed in car space.
const STEERING_RATIO := 14.0
const Gauges := preload("res://scenes/vehicle/gauges.gd")

@export var dash_height := 0.86
@export var dash_front := 0.95
@export var half_width := 0.66
@export var floor_height := 0.3
@export var paint_tint := Color.WHITE

@onready var car := get_parent_node_3d()
var wheel := Node3D.new()
var wheel_rest: Basis
var wheel_axis: Vector3
var cabin := Node3D.new()
var mirror := preload("res://scenes/vehicle/mirror.gd").new()
var glass: MeshInstance3D
var rain_pane := MeshInstance3D.new()
var drops := ShaderMaterial.new()
var cockpit := false
var rain := 0.0


func _ready() -> void:
	cabin.name = "Cabin"
	cabin.transform = transform.affine_inverse()
	add_child(cabin)
	glass = part("glass")
	var tinted := StandardMaterial3D.new()
	tinted.albedo_color = Color(0.05, 0.07, 0.08, 0.62)
	tinted.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	tinted.roughness = 0.08
	tinted.metallic_specular = 0.7
	glass.material_override = tinted
	var body := part("body")
	var paint := body.get_active_material(0).duplicate() as BaseMaterial3D
	paint.albedo_color *= paint_tint
	paint.metallic = 0.0
	paint.roughness = 0.42
	paint.cull_mode = BaseMaterial3D.CULL_DISABLED
	body.material_override = paint
	build()
	drops.shader = preload("res://scenes/vehicle/windshield_rain.gdshader")
	rain_pane.mesh = glass.mesh
	rain_pane.material_override = drops
	rain_pane.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	rain_pane.visible = false
	add_child(rain_pane)
	rain_pane.global_transform = glass.global_transform


func part(label: String) -> MeshInstance3D:
	return car.find_child(label, true, false) as MeshInstance3D


func build() -> void:
	var dark := plastic(Color("2b2f33"))
	var soft := plastic(Color("3c4146"))
	var trim := plastic(Color("8d9296"))
	var seat_cloth := plastic(Color("50535a"))
	var driver := position.x
	var rear := dash_front - 0.36
	# Dashboard: a sloping top, a face and a lower shelf.
	box(Vector3(0, dash_height - 0.03, dash_front), Vector3(half_width * 2.0, 0.06, 0.5), dark, -0.08)
	box(Vector3(0, dash_height - 0.15, rear + 0.13), Vector3(half_width * 2.0, 0.22, 0.2), soft, -0.16)
	box(Vector3(0, dash_height - 0.33, rear + 0.2), Vector3(half_width * 2.0, 0.2, 0.2), dark, 0.2)
	box(Vector3(0.0, dash_height - 0.235, rear + 0.045), Vector3(half_width * 1.9, 0.012, 0.02), trim)
	# Instrument hood in front of the driver.
	box(Vector3(driver, dash_height + 0.122, rear + 0.075), Vector3(0.33, 0.014, 0.1), dark, -0.12)
	for side: float in [-1.0, 1.0]:
		box(Vector3(driver + side * 0.16, dash_height + 0.045, rear + 0.065), Vector3(0.018, 0.16, 0.1), dark)
	box(Vector3(driver, dash_height + 0.045, rear + 0.075), Vector3(0.3, 0.15, 0.02), dark)
	var gauges := Gauges.new()
	gauges.name = "Gauges"
	gauges.position = Vector3(driver, dash_height + 0.05, rear + 0.045)
	gauges.scale = Vector3.ONE * 1.16
	gauges.rotation.x = 0.2
	cabin.add_child(gauges)
	# Centre stack.
	box(Vector3(0.0, dash_height - 0.2, rear + 0.04), Vector3(0.27, 0.36, 0.1), dark, -0.12)
	var screen := StandardMaterial3D.new()
	screen.albedo_color = Color("16384a")
	screen.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	box(Vector3(0.0, dash_height - 0.11, rear - 0.018), Vector3(0.19, 0.105, 0.008), screen, -0.12)
	for k in 3:
		knob(Vector3(-0.07 + k * 0.07, dash_height - 0.245, rear - 0.003), trim)
	for at: float in [-half_width + 0.1, -0.2, 0.2, half_width - 0.1]:
		box(Vector3(at, dash_height - 0.1, rear + 0.025), Vector3(0.12, 0.075, 0.02), plastic(Color("17191c")), -0.16)
		for slat in 3:
			box(Vector3(at, dash_height - 0.122 + slat * 0.022, rear + 0.012), Vector3(0.11, 0.005, 0.012), soft)
	box(Vector3(0.0, floor_height + 0.13, rear - 0.35), Vector3(0.22, 0.24, 0.8), dark)
	box(Vector3(0.0, floor_height + 0.32, rear - 0.2), Vector3(0.028, 0.16, 0.028), trim)
	box(Vector3(0.0, floor_height + 0.41, rear - 0.2), Vector3(0.05, 0.05, 0.07), dark)
	# Doors, floor and seats.
	for side: float in [-1.0, 1.0]:
		box(Vector3(side * (half_width + 0.01), dash_height - 0.3, rear - 0.55), Vector3(0.05, 0.46, 1.25), soft)
		box(Vector3(side * (half_width - 0.05), dash_height - 0.2, rear - 0.5), Vector3(0.09, 0.05, 0.62), dark)
		box(Vector3(side * absf(driver), floor_height + 0.12, rear - 0.72), Vector3(0.48, 0.18, 0.5), seat_cloth)
		if signf(driver) != side:
			box(Vector3(side * absf(driver), floor_height + 0.48, rear - 0.98), Vector3(0.46, 0.62, 0.12), seat_cloth, 0.2)
			box(Vector3(side * absf(driver), floor_height + 0.86, rear - 1.05), Vector3(0.24, 0.15, 0.08), seat_cloth, 0.2)
	box(Vector3(0, floor_height, rear - 0.5), Vector3(half_width * 2.0, 0.03, 1.9), dark)
	mirror.name = "Mirror"
	mirror.position = Vector3(driver * 0.25, position.y + 0.14, dash_front - 0.32)
	# Turned a little toward the driver.
	mirror.rotation.y = -0.22 * signf(driver) * -1.0
	cabin.add_child(mirror)
	build_wheel(Vector3(driver, dash_height - 0.045, rear - 0.12), dark, trim)


func build_wheel(at: Vector3, rubber: Material, trim: Material) -> void:
	wheel_axis = Vector3.FORWARD.rotated(Vector3.RIGHT, deg_to_rad(24.0))
	wheel.name = "SteeringWheel"
	wheel.position = at
	wheel.basis = Basis(Vector3.RIGHT, wheel_axis, Vector3.RIGHT.cross(wheel_axis))
	wheel_rest = wheel.basis
	cabin.add_child(wheel)
	var rim := MeshInstance3D.new()
	var ring := TorusMesh.new()
	ring.inner_radius = 0.158
	ring.outer_radius = 0.186
	rim.mesh = ring
	rim.material_override = rubber
	wheel.add_child(rim)
	for angle: float in [0.0, PI, PI * 0.5]:
		var spoke := MeshInstance3D.new()
		var arm := BoxMesh.new()
		arm.size = Vector3(0.16, 0.014, 0.034)
		spoke.mesh = arm
		spoke.material_override = trim if angle == PI * 0.5 else rubber
		spoke.basis = Basis(Vector3.UP, angle)
		spoke.position = spoke.basis.x * 0.09 - Vector3.UP * 0.012
		wheel.add_child(spoke)
	var hub := MeshInstance3D.new()
	var pad := CylinderMesh.new()
	pad.top_radius = 0.05
	pad.bottom_radius = 0.062
	pad.height = 0.035
	hub.mesh = pad
	hub.material_override = rubber
	wheel.add_child(hub)


func knob(at: Vector3, material: Material) -> void:
	var shape := MeshInstance3D.new()
	var mesh := CylinderMesh.new()
	mesh.top_radius = 0.019
	mesh.bottom_radius = 0.021
	mesh.height = 0.03
	shape.mesh = mesh
	shape.position = at
	shape.rotation.x = -PI * 0.5
	shape.material_override = material
	cabin.add_child(shape)


func box(at: Vector3, size: Vector3, material: Material, tilt := 0.0) -> void:
	var shape := MeshInstance3D.new()
	var mesh := BoxMesh.new()
	mesh.size = size
	shape.mesh = mesh
	shape.position = at
	shape.rotation.x = tilt
	shape.material_override = material
	shape.visibility_range_end = 25.0
	cabin.add_child(shape)


func plastic(color: Color, roughness := 0.8) -> StandardMaterial3D:
	var material := StandardMaterial3D.new()
	material.albedo_color = color
	material.roughness = roughness
	return material


func _physics_process(_delta: float) -> void:
	wheel.basis = wheel_rest.rotated(wheel_axis, car.steering * STEERING_RATIO)


func set_rain(amount: float) -> void:
	rain = amount
	rain_pane.visible = cockpit and rain > 0.0
	drops.set_shader_parameter("intensity", rain)


func set_cockpit(active: bool) -> void:
	cockpit = active
	glass.visible = not active
	mirror.set_active(active)
	set_rain(rain)
