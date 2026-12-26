extends Node3D

# Makes thin roadside things solid: poles, guard stones, signs, streetlights and
# parked scooters. Trees are handled by the grove, close to the car only.
const POST := Vector3(0.24, 3.0, 0.24)

var body := StaticBody3D.new()
var count := 0


func setup(world: Node3D) -> void:
	# The chase camera ignores this layer, so it doesn't jump past every pole.
	body.collision_layer = 1 << (world.get_node("Grove").TRUNK_LAYER - 1)
	body.collision_mask = 0
	var roadside: Node3D = world.get_node("Roadside")
	for foot: Vector3 in roadside.pole_feet:
		add(Transform3D(Basis.IDENTITY, foot + Vector3.UP * 1.5), POST)
	for pose: Transform3D in roadside.guard_stones:
		var size := pose.basis.get_scale()
		add(pose.orthonormalized(), size)
	for pole: Node3D in world.get_node("Streetlights").get_children():
		add(Transform3D(Basis.IDENTITY, pole.global_position + Vector3.UP * 1.5), POST)
	for sign: Node3D in get_tree().get_nodes_in_group(&"road_signs"):
		if world.is_ancestor_of(sign):
			add(Transform3D(Basis.IDENTITY, sign.global_position + Vector3.UP * 1.5), POST)
	for spot: Vector3 in roadside.scooters:
		add(Transform3D(Basis.IDENTITY, spot + Vector3.UP * 0.5), Vector3(0.8, 1.0, 0.8))
	add_child(body)
	world.get_node("Car").collision_mask |= body.collision_layer


func add(pose: Transform3D, size: Vector3) -> void:
	var shape := BoxShape3D.new()
	shape.size = size
	var owner := body.create_shape_owner(self)
	body.shape_owner_add_shape(owner, shape)
	body.shape_owner_set_transform(owner, pose)
	count += 1
