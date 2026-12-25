extends Node3D

enum Stage { PICKUP, DROPOFF, COMPLETE }

const FARE := 120
const STOP_SECONDS := 0.6
const STOP_SPEED := 0.45
const BAY_HALF_WIDTH := 0.75
const BAY_HALF_LENGTH := 3.0
const PASSENGER_SPEED := 1.35
const PASSENGER_MODEL := preload("res://assets/characters/passenger/passenger.glb")
const PLAIN := {"model": PASSENGER_MODEL, "scale": 0.455, "idle": &"Idle", "walk": &"Walk"}
const DOOR_LATCH := preload("res://assets/audio/coast/door.ogg")

var look := PLAIN
var stage := Stage.PICKUP
var balance := 0
var fare := FARE
var pickup_side := 1.0
var dropoff_title := "BEACH DROP-OFF"
var pickup_bay: Transform3D
var dropoff_bay: Transform3D
var pickup_marker: Node3D
var dropoff_marker: Node3D
var stopped_for := 0.0
var boarding := false
var passenger: Node3D
var animation: AnimationPlayer
var door: AudioStreamPlayer3D
var waiting_at: Vector3
var exit_at: Vector3
var board_at: Vector3

@onready var car: RigidBody3D = get_node("../Car")
@onready var status: Label = get_node("../HUD/TripStatus")


func configure(pickup: Transform3D, dropoff: Transform3D) -> void:
	pickup_bay = pickup
	dropoff_bay = dropoff
	pickup_marker = make_marker(self, pickup, "PICKUP", Color("ffe09b"), pickup_side)
	dropoff_marker = make_marker(self, dropoff, dropoff_title, Color("a8f0dd"), -1.0)
	dropoff_marker.hide()
	waiting_at = pickup * Vector3(2.55 * pickup_side, -0.045, -1.1)
	exit_at = dropoff * Vector3(-3.7, -0.015, -2.4)
	var character := (look.model as PackedScene).instantiate() as Node3D
	character.scale = Vector3.ONE * float(look.scale)
	passenger = Node3D.new()
	passenger.name = "Passenger"
	passenger.position = waiting_at
	passenger.rotation.y = pickup.basis.get_euler().y - PI * 0.5
	add_child(passenger)
	passenger.add_child(character)
	animation = character.find_child("AnimationPlayer", true, false) as AnimationPlayer
	for clip: StringName in [look.idle, look.walk]:
		animation.get_animation(clip).loop_mode = Animation.LOOP_LINEAR
	animation.play(look.idle)
	door = AudioStreamPlayer3D.new()
	door.bus = &"Vehicles"
	door.stream = DOOR_LATCH
	door.unit_size = 4.0
	door.volume_db = -7.0
	add_child(door)


func _physics_process(delta: float) -> void:
	advance(car.global_position, car.linear_velocity.length(), delta)
	if stage == Stage.COMPLETE:
		return
	var bay := pickup_bay if stage == Stage.PICKUP else dropoff_bay
	var local := bay.affine_inverse() * car.global_position
	var metres := roundi(Vector2(local.x, local.z).length())
	var instruction := "Find the passenger at the tea shop" if stage == Stage.PICKUP else "Follow the road to the beach drop-off"
	if metres <= 18:
		instruction = "Pull into the marked bay and stop"
	status.text = "ROADSIDE FARE  /  ₹%d\n%s  ·  %d m" % [fare, instruction, metres]
	if boarding:
		status.text = "ROADSIDE FARE  /  ₹%d\nBoarding · keep the car stopped" % fare


func advance(where: Vector3, speed: float, delta: float) -> void:
	if stage == Stage.COMPLETE:
		move_passenger(exit_at, delta)
		return
	var bay := pickup_bay if stage == Stage.PICKUP else dropoff_bay
	var local := bay.affine_inverse() * where
	var in_bay := absf(local.x) <= BAY_HALF_WIDTH and absf(local.z) <= BAY_HALF_LENGTH and absf(local.y) < 0.5
	if not in_bay or speed > STOP_SPEED:
		stopped_for = 0.0
		boarding = false
		if stage == Stage.PICKUP:
			move_passenger(waiting_at, delta)
		return
	if boarding:
		if move_passenger(board_at, delta):
			play_door(board_at)
			boarding = false
			stage = Stage.DROPOFF
			passenger.hide()
			animation.stop()
			pickup_marker.hide()
			dropoff_marker.show()
		return
	stopped_for += delta
	if stopped_for < STOP_SECONDS:
		return
	stopped_for = 0.0
	if stage == Stage.PICKUP:
		board_at = bay * Vector3(local.x + 1.16 * pickup_side, 0.0, local.z - 0.35)
		boarding = true
	else:
		passenger.position = bay * Vector3(local.x - 1.16, 0.0, local.z - 0.35)
		play_door(passenger.position)
		passenger.show()
		stage = Stage.COMPLETE
		balance += fare
		dropoff_marker.hide()
		status.text = "FARE COMPLETE  /  ₹%d EARNED\nFree drive" % balance


func move_passenger(target: Vector3, delta: float) -> bool:
	var offset := target - passenger.position
	if offset.length() > 0.02:
		passenger.rotation.y = lerp_angle(passenger.rotation.y, atan2(offset.x, offset.z), minf(1.0, 12.0 * delta))
		passenger.position = passenger.position.move_toward(target, PASSENGER_SPEED * delta)
		if animation.current_animation != look.walk:
			animation.play(look.walk, 0.16)
	if passenger.position.distance_to(target) > 0.02:
		return false
	if animation.current_animation != look.idle:
		animation.play(look.idle, 0.16)
	return true


func play_door(point: Vector3) -> void:
	if DisplayServer.get_name() != "headless":
		door.position = point + Vector3.UP * 0.7
		door.play()


static func make_marker(parent: Node3D, bay: Transform3D, title: String, color: Color, outside: float) -> Node3D:
	var marker := Node3D.new()
	marker.transform = bay
	parent.add_child(marker)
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


static func piece(parent: Node3D, mesh: Mesh, paint: Material, point: Vector3, size: Vector3) -> void:
	var instance := MeshInstance3D.new()
	instance.mesh = mesh
	instance.material_override = paint
	instance.position = point
	instance.scale = size
	parent.add_child(instance)
