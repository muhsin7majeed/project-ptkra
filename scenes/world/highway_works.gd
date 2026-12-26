extends Node3D

# NH66 as it really is now: the old two-lane road carries everyone while six
# lanes are built around it. Long white walls, red earth, soil heaps, machines
# and cones. The paving itself is in north_alappuzha.gd.
const FOLDER := "res://assets/environment/works/%s.glb"
const WALL := 0.95
const THICK := 0.28

var world: Node3D
var layout: RefCounted
var roadside: Node3D
var props := 0
var loose := preload("res://scenes/world/loose_cones.gd").new()
var known := {}


func build(owner_world: Node3D) -> void:
	loose.name = "Cones"
	loose.car = owner_world.get_node("Car")
	add_child(loose)
	world = owner_world
	layout = world.layout
	roadside = world.get_node("Roadside")
	build_walls()
	place_props()


# Works are open here: no junction, stop, shop, plot or bridge needs the space.
func open_at(i: int, side: float, margin := 5.0) -> bool:
	var key := Vector3(i, side, margin)
	if not known.has(key):
		known[key] = is_open(i, side, margin)
	return known[key]


func is_open(i: int, side: float, margin: float) -> bool:
	if layout.paved[i] > layout.OLD_HIGHWAY_HALF + 0.3 or layout.ring[i].y > 0.2 or world.near_fare_stop(i) or roadside.leaves_loop(i, margin):
		return false
	for town: Dictionary in roadside.TOWNS:
		if i >= town.from - 2 and i <= town.to + 2 and (town.side == 0 or signf(town.side) == side):
			return false
	var edge: Vector3 = layout.ring[i] + layout.lateral(layout.ring, i, true) * side * (layout.widths[i] + 1.4)
	if layout.lane_gap(edge) < layout.LANE_HALF_WIDTH + 2.6 or layout.at_lane_mouth(edge, 1.0) or edge.distance_to(layout.connector[layout.closest_index(layout.connector, edge)]) < 5.0:
		return false
	return not layout.on_site(edge, 2.5) and not world.on_exit(edge, 2.0)


func build_walls() -> void:
	var white: StandardMaterial3D = world.paint(Color("e3e0d6"))
	var grey: StandardMaterial3D = world.paint(Color("a39d90"))
	var tops: SurfaceTool = world.surface(white)
	var feet: SurfaceTool = world.surface(grey)
	var guard := PackedVector3Array()
	var up := Vector3.UP
	for side: float in [-1.0, 1.0]:
		for i in range(layout.junctions[2], layout.ring.size() - 1):
			if not open_at(i, side) or not open_at(i + 1, side):
				continue
			var a_out: Vector3 = layout.lateral(layout.ring, i, true) * side
			var b_out: Vector3 = layout.lateral(layout.ring, i + 1, true) * side
			var a: Vector3 = layout.ring[i] + a_out * (layout.widths[i] + 0.15) - up * 0.1
			var b: Vector3 = layout.ring[i + 1] + b_out * (layout.widths[i + 1] + 0.15) - up * 0.1
			var a2 := a + a_out * THICK
			var b2 := b + b_out * THICK
			# Stained foot, whitewashed top, as on the real walls.
			for part: Array in [[feet, 0.0, 0.34], [tops, 0.34, WALL]]:
				world.quad(part[0], a + up * part[1], b + up * part[1], b + up * part[2], a + up * part[2])
				world.quad(part[0], a2 + up * part[1], b2 + up * part[1], b2 + up * part[2], a2 + up * part[2])
			world.quad(tops, a + up * WALL, b + up * WALL, b2 + up * WALL, a2 + up * WALL)
			for end: Array in [[i - 1, a, a2], [i + 2, b, b2]]:
				if end[0] >= layout.ring.size() or not open_at(end[0], side):
					world.quad(tops, end[1], end[2], end[2] + up * WALL, end[1] + up * WALL)
			guard.append_array([a, b, b + up * 1.1, a, b + up * 1.1, a + up * 1.1])
	world.finish(tops, "WorksWalls")
	world.finish(feet, "WorksWallFeet")
	world.add_barrier("WorksBarrier", guard)


func place_props() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 660
	var i: int = layout.junctions[2] + 40
	var turn := 0
	while i < layout.ring.size() - 40:
		var side := -1.0 if rng.randf() < 0.5 else 1.0
		var run := range(i - 4, i + 5).all(func(k: int) -> bool: return open_at(k, side, 9.0))
		# Machines must not stand between a driver and a sign.
		for spot: Transform3D in world.sign_spots:
			var board := spot.affine_inverse().origin
			run = run and (board.distance_to(layout.ring[i]) > 42.0 or signf((board - layout.ring[i]).dot(layout.lateral(layout.ring, i, true))) != side)
		if not run:
			i += 3
			continue
		match turn % 7:
			0, 4: heap(i, side, rng)
			1: machine("excavator", i, side, rng)
			2, 5: cones(i, side)
			3: blocks(i, side)
			6: machine("roller", i, side, rng)
		turn += 1
		i += rng.randi_range(13, 22)


# A point on the earth strip: 0 is beside the asphalt, 1 beside the wall.
func strip(i: int, side: float, share: float) -> Vector3:
	var inner: float = layout.paved[i] + 0.4
	return layout.ring[i] + layout.lateral(layout.ring, i, true) * side * lerpf(inner, layout.widths[i], share)


func put(file: String, at: Vector3, yaw: float, size: float, solid: Vector3, reach := 200.0) -> void:
	var model := (load(FOLDER % file) as PackedScene).instantiate() as Node3D
	model.transform = Transform3D(Basis(Vector3.UP, yaw).scaled(Vector3.ONE * size), at)
	add_child(model)
	for mesh: MeshInstance3D in model.find_children("*", "MeshInstance3D", true, false):
		mesh.visibility_range_end = reach
	props += 1
	if solid == Vector3.ZERO:
		return
	var body := StaticBody3D.new()
	var shape := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = solid
	shape.shape = box
	shape.position.y = solid.y * 0.5
	body.add_child(shape)
	body.transform = Transform3D(Basis(Vector3.UP, yaw), at)
	add_child(body)


func heap(i: int, side: float, rng: RandomNumberGenerator) -> void:
	for k in rng.randi_range(1, 3):
		put("sand_pile", strip(i + k * 2, side, rng.randf_range(0.55, 0.68)) - Vector3.UP * 0.05, rng.randf_range(0, TAU), rng.randf_range(0.36, 0.5), Vector3(1.9, 0.6, 1.9))


func machine(file: String, i: int, side: float, rng: RandomNumberGenerator) -> void:
	var along: float = world.yaw_at(i) + (PI if rng.randf() < 0.5 else 0.0)
	# The excavator's length lies along its own X axis.
	if file == "excavator":
		put(file, strip(i, side, 0.62), along + PI * 0.5, 0.82, Vector3(5.6, 2.6, 2.1))
	else:
		put(file, strip(i, side, 0.6), along, 0.85, Vector3(1.9, 2.6, 3.8))


func cones(i: int, side: float) -> void:
	for k in range(-4, 5):
		loose.add(strip(i + k, side, 0.06))
		props += 1


func blocks(i: int, side: float) -> void:
	for k in range(-2, 3):
		put("concrete_barrier", strip(i + k, side, 0.12), world.yaw_at(i + k) + PI * 0.5, 0.9, Vector3(2.0, 1.0, 0.55), 160.0)
