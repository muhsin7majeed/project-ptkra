extends Marker3D

const STEERING_RATIO := 14.0
const PANEL := Vector3(-0.33, 0.843, 0.598)

@onready var car := get_parent_node_3d()
@onready var wheel := car.find_child("kiri86_Steering", true, false) as Node3D
var wheel_rest: Basis
var wheel_axis: Vector3
var cockpit := false
var mirror := preload("res://scenes/vehicle/mirror.gd").new()


func _ready() -> void:
	var flip := car.global_transform * Transform3D(Basis.FLIP_X, Vector3.ZERO) * car.global_transform.affine_inverse()
	var interior := car.find_child("kiri86_Interior", true, false) as Node3D
	interior.global_transform = flip * interior.global_transform
	wheel.global_transform = flip * wheel.global_transform
	wheel_rest = wheel.basis
	# The source texture is nearly black, and its instrument panel is blank.
	for part in [interior, wheel]:
		for trim: MeshInstance3D in part.find_children("*", "MeshInstance3D", true, false):
			var material := trim.get_active_material(0).duplicate() as BaseMaterial3D
			material.albedo_color = Color(2.6, 2.6, 2.7)
			trim.material_override = material
	var gauges := preload("res://scenes/vehicle/gauges.gd").new()
	gauges.name = "Gauges"
	gauges.transform = transform.affine_inverse() * Transform3D(Basis.IDENTITY, PANEL)
	add_child(gauges)
	mirror.name = "Mirror"
	mirror.transform = transform.affine_inverse() * Transform3D(Basis(Vector3.UP, 0.22), Vector3(-0.08, 1.225, 0.53))
	add_child(mirror)
	var column := Vector3.FORWARD.rotated(Vector3.RIGHT, PI / 6.0)
	wheel_axis = (wheel.get_parent_node_3d().global_basis.inverse() * car.global_basis * column).normalized()


func _physics_process(_delta: float) -> void:
	wheel.basis = wheel_rest.rotated(wheel_axis, car.steering * STEERING_RATIO)


func set_cockpit(active: bool) -> void:
	cockpit = active
	mirror.set_active(active)
	for part in ["Windshield", "Glass_Driver", "Glass_Passenger", "Body_Glass"]:
		var glass := get_parent().find_child("kiri86_" + part, true, false) as Node3D
		glass.visible = not active
