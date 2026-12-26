extends Marker3D

# Right-hand driver's seat: the sourced cabin is mirrored, its dials are replaced
# by working ones, and the steering wheel turns.
const Builder := preload("res://scenes/vehicle/car_builder.gd")
const STEERING_RATIO := 14.0
const BACK := 0.4

var parts: Dictionary
var seat := Vector3.ZERO
var mirror_at := Vector3.ZERO
var panel := {}
var car: RigidBody3D
var wheel := Node3D.new()
var wheel_rest: Basis
var wheel_axis: Vector3
var cockpit := false
var mirror := preload("res://scenes/vehicle/mirror.gd").new()


func _ready() -> void:
	car = get_parent()
	var here := car.global_transform
	var flip := here * Transform3D(Basis.FLIP_X, Vector3.ZERO) * here.affine_inverse()
	for mesh: MeshInstance3D in [parts.interior, parts.steering]:
		mesh.global_transform = flip * mesh.global_transform
		var material := mesh.get_active_material(0).duplicate() as BaseMaterial3D
		material.albedo_color = Color(2.2, 2.2, 2.3)
		mesh.material_override = material
	var rim: MeshInstance3D = parts.steering
	var hub := here.affine_inverse() * (rim.global_transform * rim.get_aabb().get_center())
	# The eye sits behind and above the wheel. The car faces +Z.
	transform = Transform3D(Basis(Vector3.UP, PI) * Basis(Vector3.RIGHT, deg_to_rad(-3.0)), hub + Vector3(0, 0.0, -BACK) + seat)
	# The wheel turns about its own column, through the hub.
	wheel.name = "SteeringWheel"
	car.add_child.call_deferred(wheel)
	wheel.position = hub
	wheel_axis = Vector3.FORWARD.rotated(Vector3.RIGHT, deg_to_rad(28.0))
	wheel_rest = wheel.basis
	adopt_rim.call_deferred(rim)
	var gauges := preload("res://scenes/vehicle/gauges.gd").new()
	gauges.name = "Gauges"
	gauges.dials = panel.dials
	gauges.screen = panel.screen
	gauges.transform = transform.affine_inverse() * Transform3D(Basis(Vector3.RIGHT, panel.tilt), hub + panel.at)
	add_child(gauges)
	mirror.name = "Mirror"
	mirror.transform = transform.affine_inverse() * Transform3D(Basis(Vector3.UP, 0.22), mirror_at)
	add_child(mirror)


func adopt_rim(rim: MeshInstance3D) -> void:
	if is_instance_valid(rim) and rim.is_inside_tree() and wheel.is_inside_tree():
		rim.owner = null
		rim.reparent(wheel)


func _physics_process(_delta: float) -> void:
	wheel.basis = wheel_rest.rotated(wheel_axis, car.steering * STEERING_RATIO)


func set_cockpit(active: bool) -> void:
	cockpit = active
	mirror.set_active(active)
	for pane: MeshInstance3D in parts.glass:
		pane.visible = not active
