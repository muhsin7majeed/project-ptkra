extends Node3D

# Potholes on chosen worn stretches. The drive script reads their positions, so
# each wheel drops into what the driver can see.
const Drive := preload("res://scenes/vehicle/quickstep_drive.gd")
# Worn parts of the loop, as ring samples. NH66 stays smooth.
const WORN: Array[Vector2i] = [Vector2i(176, 214), Vector2i(262, 296), Vector2i(540, 610), Vector2i(690, 726), Vector2i(800, 870), Vector2i(960, 1040), Vector2i(1100, 1160)]
# The four pictures as circles: x, z and radius, where the picture spans -1 to 1.
const FORMS: Array[Array] = [
	[Vector3(0.0, 0.0, 0.82)],
	[Vector3(0.5, -0.6, 0.4), Vector3(0.3, 0.0, 0.42), Vector3(-0.55, 0.0, 0.26)],
	[Vector3(-0.6, -0.6, 0.42), Vector3(-0.4, 0.1, 0.5), Vector3(0.25, 0.6, 0.42)],
	[Vector3(0.05, 0.1, 0.78)],
]

var poses: Array[Array] = [[], [], [], []]
var looks: Array[ShaderMaterial] = []
var count := 0


func dig(world: Node3D) -> void:
	var layout = world.layout
	var rng := RandomNumberGenerator.new()
	rng.seed = 811
	Drive.potholes = {}
	for span in WORN:
		var i := span.x
		while i < span.y:
			var across: Vector3 = layout.lateral(layout.ring, i, true)
			var half: float = layout.paved[i]
			var size := rng.randf_range(0.65, 1.15)
			var side := rng.randf_range(-1.0, 1.0) * maxf(0.3, half - size * 0.9)
			add_hole(layout.ring[i] + across * side, rng, size)
			# Some come in pairs.
			if rng.randf() < 0.4:
				add_hole(layout.ring[i + 1] + across * clampf(side + rng.randf_range(-1.6, 1.6), -half + 0.6, half - 0.6), rng, rng.randf_range(0.5, 0.75))
			i += rng.randi_range(6, 14)
	for lane: Dictionary in layout.lanes:
		var points: PackedVector3Array = lane.points
		if points.size() < 12 or rng.randf() < 0.45:
			continue
		var i := rng.randi_range(5, 10)
		while i < points.size() - 5:
			add_hole(points[i] + layout.lateral(points, i, false) * rng.randf_range(-1.1, 1.1), rng, rng.randf_range(0.5, 0.85))
			i += rng.randi_range(8, 22)


# Files the hole for the wheels and remembers which picture to show.
func add_hole(at: Vector3, rng: RandomNumberGenerator, size: float) -> void:
	var form := rng.randi() % FORMS.size()
	var turn := Basis(Vector3.UP, rng.randf_range(0, TAU))
	poses[form].append(Transform3D(turn.scaled_local(Vector3(size, 1.0, size)), at + Vector3.UP * 0.014))
	count += 1
	for part: Vector3 in FORMS[form]:
		var spot := at + turn * Vector3(part.x, 0, part.y) * size
		file(Vector4(spot.x, at.y, spot.z, part.z * size))


func file(hole: Vector4) -> void:
	for x in range(-1, 2):
		for z in range(-1, 2):
			# File under the neighbours it touches, so each wheel looks in one cell.
			var cell := Vector2i(floori((hole.x + x * hole.w) / 8.0), floori((hole.z + z * hole.w) / 8.0))
			var filed: Array = Drive.potholes.get_or_add(cell, [])
			if not hole in filed:
				filed.append(hole)


# Call once every hole has been added.
func show_all(world: Node3D) -> void:
	var plane := PlaneMesh.new()
	plane.size = Vector2(2, 2)
	for form in FORMS.size():
		var look := ShaderMaterial.new()
		look.shader = preload("res://scenes/world/potholes.gdshader")
		look.set_shader_parameter("holes", preload("res://assets/environment/potholes/holes.png"))
		look.set_shader_parameter("shape", preload("res://assets/environment/potholes/holes_shape.png"))
		look.set_shader_parameter("tile", Vector2(form % 2, form / 2))
		looks.append(look)
		var here: Array[Transform3D] = []
		here.assign(poses[form])
		world.batch_groves("Potholes%s" % "ABCD"[form], plane, look, here)
