extends Node3D

# Potholes on chosen worn stretches. The drive script reads their positions, so
# wheels drop into what the driver can see.
const Drive := preload("res://scenes/vehicle/quickstep_drive.gd")
# Worn parts of the loop, as ring samples. NH66 stays smooth.
const WORN: Array[Vector2i] = [Vector2i(176, 214), Vector2i(262, 296), Vector2i(540, 610), Vector2i(690, 726), Vector2i(800, 870), Vector2i(960, 1040), Vector2i(1100, 1160)]


func dig(world: Node3D) -> void:
	var layout = world.layout
	var rng := RandomNumberGenerator.new()
	rng.seed = 811
	var poses: Array[Transform3D] = []
	Drive.potholes = {}
	for span in WORN:
		var i := span.x
		while i < span.y:
			var across: Vector3 = layout.lateral(layout.ring, i, true)
			var side: float = rng.randf_range(-0.82, 0.82) * layout.widths[i]
			add_hole(poses, layout.ring[i] + across * side, rng)
			# Holes come in twos and threes.
			if rng.randf() < 0.55:
				add_hole(poses, layout.ring[i + 1] + across * clampf(side + rng.randf_range(-1.0, 1.0), -2.3, 2.3), rng)
			i += rng.randi_range(4, 11)
	for lane: Dictionary in layout.lanes:
		var points: PackedVector3Array = lane.points
		if points.size() < 12 or rng.randf() < 0.45:
			continue
		var i := rng.randi_range(5, 10)
		while i < points.size() - 5:
			add_hole(poses, points[i] + layout.lateral(points, i, false) * rng.randf_range(-1.5, 1.5), rng)
			i += rng.randi_range(6, 20)
	var plane := PlaneMesh.new()
	plane.size = Vector2(2, 2)
	var broken := ShaderMaterial.new()
	broken.shader = preload("res://scenes/world/potholes.gdshader")
	world.batch_groves("Potholes", plane, broken, poses)


func add_hole(poses: Array[Transform3D], at: Vector3, rng: RandomNumberGenerator) -> void:
	var radius := rng.randf_range(0.28, 0.62)
	var stretch := rng.randf_range(0.8, 1.35)
	poses.append(Transform3D(Basis(Vector3.UP, rng.randf_range(0, TAU)).scaled_local(Vector3(radius * stretch, 1.0, radius) * 1.3), at + Vector3.UP * 0.014))
	for x in range(-1, 2):
		for z in range(-1, 2):
			# File under the neighbours it touches, so each wheel looks in one cell.
			var cell := Vector2i(floori((at.x + x * radius) / 8.0), floori((at.z + z * radius) / 8.0))
			var filed: Array = Drive.potholes.get_or_add(cell, [])
			var hole := Vector4(at.x, at.y, at.z, radius)
			if not hole in filed:
				filed.append(hole)
