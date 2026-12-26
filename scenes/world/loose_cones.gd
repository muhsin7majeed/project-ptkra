extends Node3D

# Traffic cones that fly when hit. Ones that were knocked away stand up again
# once the player has gone.
const FORGOTTEN := 130.0 # Metres.
const MODEL := preload("res://assets/environment/works/cone.glb")

var cones: Array[RigidBody3D] = []
var homes: Array[Transform3D] = []
var car: Node3D
var turn := 0


func add(at: Vector3) -> void:
	var cone := RigidBody3D.new()
	cone.mass = 3.0
	cone.collision_layer = 2
	cone.collision_mask = 3
	cone.position = at + Vector3.UP * 0.02
	cone.sleeping = true
	var shape := CollisionShape3D.new()
	var body := CylinderShape3D.new()
	body.radius = 0.2
	body.height = 0.7
	shape.shape = body
	shape.position.y = 0.35
	cone.add_child(shape)
	var model := MODEL.instantiate()
	cone.add_child(model)
	for mesh: MeshInstance3D in model.find_children("*", "MeshInstance3D", true, false):
		mesh.visibility_range_end = 120.0
	add_child(cone)
	cones.append(cone)
	homes.append(cone.transform)


# Looks at one cone each step.
func _physics_process(_delta: float) -> void:
	if car == null or cones.is_empty():
		return
	turn = (turn + 1) % cones.size()
	var cone := cones[turn]
	if cone.position.distance_squared_to(homes[turn].origin) > 0.04 and car.global_position.distance_to(homes[turn].origin) > FORGOTTEN and car.global_position.distance_to(cone.global_position) > FORGOTTEN:
		stand(turn)


func stand(which: int) -> void:
	cones[which].linear_velocity = Vector3.ZERO
	cones[which].angular_velocity = Vector3.ZERO
	cones[which].transform = homes[which]
	cones[which].reset_physics_interpolation()
	cones[which].sleeping = true
