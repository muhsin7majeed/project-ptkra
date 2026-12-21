extends Node3D

enum Stage { PICKUP, DROPOFF, COMPLETE }

const FARE := 120
const STOP_SECONDS := 0.6
const STOP_SPEED := 0.45
const BAY_HALF_WIDTH := 0.75
const BAY_HALF_LENGTH := 3.0

var stage := Stage.PICKUP
var balance := 0
var pickup_bay: Transform3D
var dropoff_bay: Transform3D
var pickup_marker: Node3D
var dropoff_marker: Node3D
var stopped_for := 0.0

@onready var car: RigidBody3D = get_node("../Car")
@onready var status: Label = get_node("../HUD/TripStatus")


func configure(pickup: Transform3D, dropoff: Transform3D) -> void:
	pickup_bay = pickup
	dropoff_bay = dropoff
	pickup_marker = make_marker(pickup, "PICKUP", Color("ffe09b"), 1.0)
	dropoff_marker = make_marker(dropoff, "BEACH DROP-OFF", Color("a8f0dd"), -1.0)
	add_passenger(pickup_marker)
	dropoff_marker.hide()


func _physics_process(delta: float) -> void:
	advance(car.global_position, car.linear_velocity.length(), delta)
	if stage == Stage.COMPLETE:
		return
	var bay := pickup_bay if stage == Stage.PICKUP else dropoff_bay
	var local := bay.affine_inverse() * car.global_position
	var metres := roundi(Vector2(local.x, local.z).length())
	var instruction := "Find the passenger by the houses" if stage == Stage.PICKUP else "Follow the road to the beach drop-off"
	if metres <= 18:
		instruction = "Pull into the marked bay and stop"
	status.text = "ROADSIDE FARE  /  ₹%d\n%s  ·  %d m" % [FARE, instruction, metres]


func advance(where: Vector3, speed: float, delta: float) -> void:
	if stage == Stage.COMPLETE:
		return
	var bay := pickup_bay if stage == Stage.PICKUP else dropoff_bay
	var local := bay.affine_inverse() * where
	var in_bay := absf(local.x) <= BAY_HALF_WIDTH and absf(local.z) <= BAY_HALF_LENGTH and absf(local.y) < 0.5
	if not in_bay or speed > STOP_SPEED:
		stopped_for = 0.0
		return
	stopped_for += delta
	if stopped_for < STOP_SECONDS:
		return
	stopped_for = 0.0
	if stage == Stage.PICKUP:
		stage = Stage.DROPOFF
		pickup_marker.hide()
		dropoff_marker.show()
	else:
		stage = Stage.COMPLETE
		balance += FARE
		dropoff_marker.hide()
		status.text = "FARE COMPLETE  /  ₹%d EARNED\nFree drive" % balance


func make_marker(bay: Transform3D, title: String, color: Color, outside: float) -> Node3D:
	var marker := Node3D.new()
	marker.transform = bay
	add_child(marker)
	var paint := StandardMaterial3D.new()
	paint.albedo_color = color
	paint.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	var stripe := BoxMesh.new()
	for x: float in [-1.03, 1.03]:
		for z: float in [-2.85, 2.85]:
			var toward_middle := 1.0 if z < 0.0 else -1.0
			var across_middle := 1.0 if x < 0.0 else -1.0
			piece(marker, stripe, paint, Vector3(x, 0.015, z + toward_middle * 0.4), Vector3(0.07, 0.02, 0.8))
			piece(marker, stripe, paint, Vector3(x + across_middle * 0.28, 0.015, z), Vector3(0.56, 0.02, 0.07))
	var sign := Label3D.new()
	sign.text = title
	sign.modulate = color
	sign.outline_modulate = Color("263331")
	sign.outline_size = 12
	sign.font_size = 56
	sign.pixel_size = 0.012
	sign.position = Vector3(outside * 1.9, 2.37, 0.0)
	sign.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	marker.add_child(sign)
	return marker


func add_passenger(marker: Node3D) -> void:
	var shirt := StandardMaterial3D.new()
	shirt.albedo_color = Color("3f7572")
	var trousers := StandardMaterial3D.new()
	trousers.albedo_color = Color("344351")
	var skin := StandardMaterial3D.new()
	skin.albedo_color = Color("a97655")
	var body := CapsuleMesh.new()
	body.radial_segments = 8
	body.rings = 4
	var spot := Vector3(2.05, 0.0, 0.0)
	piece(marker, body, shirt, spot + Vector3.UP * 1.08, Vector3(0.43, 0.31, 0.25))
	piece(marker, body, skin, spot + Vector3.UP * 1.56, Vector3(0.22, 0.13, 0.23))
	for z: float in [-0.09, 0.09]:
		piece(marker, body, trousers, spot + Vector3(0.0, 0.4, z), Vector3(0.16, 0.39, 0.16))


func piece(parent: Node3D, mesh: Mesh, paint: Material, point: Vector3, size: Vector3) -> void:
	var instance := MeshInstance3D.new()
	instance.mesh = mesh
	instance.material_override = paint
	instance.position = point
	instance.scale = size
	parent.add_child(instance)
