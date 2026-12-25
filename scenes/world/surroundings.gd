extends Node3D

const Village := preload("res://scenes/world/kanakaalipalam.gd")
const Grove := preload("res://scenes/world/grove.gd")
const POND_Y := 0.05
const WALL_HEIGHT := 8.0

var world: Node3D
var layout: RefCounted


# Roads go first because they share the loop's mesh and collision.
func pave(owner_world: Node3D, asphalt: SurfaceTool, shoulders: SurfaceTool, markings: SurfaceTool) -> void:
	world = owner_world
	layout = world.layout
	for road: Dictionary in layout.exits + layout.side_roads:
		world.add_road_strip(road.points, false, asphalt, shoulders, markings, road.half_width)


func build() -> void:
	build_water()
	build_spillway_bridge()
	build_blocks()
	build_boundary()
	plant_roads()


func build_water() -> void:
	var river := ShaderMaterial.new()
	river.shader = world.WATER
	river.set_shader_parameter("water_color", Color("4f7c80"))
	var deep: SurfaceTool = world.surface(river)
	var mud: SurfaceTool = world.branch_surface(preload("res://assets/environment/first_pickup/gravel_road_diff_1k.jpg"), Color("a39070"), 2.0)
	for outline: PackedVector2Array in layout.backwaters:
		fill(deep, outline, world.WATER_Y - 0.003)
	for outline: PackedVector2Array in layout.shallows:
		fill(deep, outline, world.LAND_Y + POND_Y)
		Village.build_bank(world, mud, outline)
	world.finish(deep, "Backwaters")
	world.finish(mud, "BackwaterBanks")


func fill(water: SurfaceTool, outline: PackedVector2Array, y: float) -> void:
	for index in Geometry2D.triangulate_polygon(outline):
		water.add_vertex(Vector3(outline[index].x, y, outline[index].y))


func build_spillway_bridge() -> void:
	var road: Dictionary = layout.exits[0]
	var points: PackedVector3Array = road.points
	var concrete: StandardMaterial3D = world.paint(Color("c0b59e"))
	var rails: SurfaceTool = world.surface(concrete)
	var posts: Array[Transform3D] = []
	var piers: Array[Transform3D] = []
	for i in range(points.size() - 1):
		if points[i].y < 0.3:
			continue
		var across: Vector3 = layout.lateral(points, i, false)
		var next: Vector3 = layout.lateral(points, i + 1, false)
		for side: float in [-1.0, 1.0]:
			var a: Vector3 = points[i] + across * side * (road.half_width - 0.1)
			var b: Vector3 = points[i + 1] + next * side * (road.half_width - 0.1)
			world.quad(rails, a - Vector3.UP * 0.35, b - Vector3.UP * 0.35, b + Vector3.UP * 0.34, a + Vector3.UP * 0.34)
			world.quad(rails, a + Vector3.UP * 0.58, b + Vector3.UP * 0.58, b + Vector3.UP * 0.82, a + Vector3.UP * 0.82)
			if i % 2 == 0:
				posts.append(Transform3D(Basis(across, Vector3.UP, across.cross(Vector3.UP)).scaled_local(Vector3(0.2, 0.95, 0.24)), a + Vector3.UP * 0.44))
		if i % 9 == 0:
			var height := points[i].y + 0.1
			piers.append(Transform3D(Basis(across, Vector3.UP, across.cross(Vector3.UP)).scaled_local(Vector3(road.half_width * 1.8, height, 1.1)), points[i] - Vector3.UP * (height * 0.5 + 0.05)))
	world.finish(rails, "SpillwayRails", 0.64)
	world.batch(world.box, concrete, posts)
	world.batch(world.box, concrete, piers)


func build_blocks() -> void:
	var group := Node3D.new()
	group.name = "RoadBlocks"
	add_child(group)
	for road: Dictionary in layout.exits + layout.side_roads:
		var points: PackedVector3Array = road.points
		var index: int = road.block
		var across: Vector3 = layout.lateral(points, index, false)
		var block := Node3D.new()
		block.name = str(road.name).replace(" ", "")
		# Local +Z faces the loop, so signs and lamps meet the arriving driver.
		block.transform = Transform3D(Basis(across, Vector3.UP, across.cross(Vector3.UP)), points[index])
		if block.basis.z.dot(points[index - 1] - points[index]) < 0.0:
			block.basis = block.basis.rotated(Vector3.UP, PI)
		group.add_child(block)
		var span: float = road.half_width + (0.0 if points[index].y > 0.3 else 1.4)
		var count := maxi(2, roundi(span * 2.0 / 2.3))
		for k in count:
			var x := (float(k) + 0.5) / count * span * 2.0 - span
			var y: float = 0.0 if absf(x) < road.half_width else world.LAND_Y - points[index].y
			barricade(block, Vector3(x, y, 0.3 * (k % 2)), k == count / 2)
		var body := StaticBody3D.new()
		var shape := CollisionShape3D.new()
		var solid := BoxShape3D.new()
		# Wide enough to close the verge where the fence meets the road at an angle.
		solid.size = Vector3(span * 2.0 if points[index].y > 0.3 else 21.0, 3.0, 0.7)
		shape.shape = solid
		shape.position = Vector3(0, 1.2, 0.1)
		body.add_child(shape)
		block.add_child(body)


# Steel police barricade, 2.1 m wide. The local kits only had road-cone shapes.
func barricade(block: Node3D, at: Vector3, signed: bool) -> void:
	var stand := Node3D.new()
	stand.position = at
	block.add_child(stand)
	var yellow: StandardMaterial3D = world.paint(Color("e8b21c"))
	var black: StandardMaterial3D = world.paint(Color("22252a"))
	for side: float in [-1.0, 1.0]:
		world.local_box(stand, Vector3(side * 1.0, 0.62, 0), Vector3(0.06, 1.24, 0.06), yellow)
		world.local_box(stand, Vector3(side * 1.0, 0.04, 0), Vector3(0.07, 0.07, 0.7), yellow)
		var lamp: StandardMaterial3D = world.paint(Color("ff3b24"), true)
		world.local_box(stand, Vector3(side * 0.93, 1.3, 0.03), Vector3(0.12, 0.12, 0.08), lamp)
	world.local_box(stand, Vector3(0, 0.85, 0), Vector3(1.96, 0.62, 0.05), yellow)
	world.local_box(stand, Vector3(0, 0.3, 0), Vector3(1.96, 0.06, 0.05), yellow)
	for k in 5:
		var stripe: MeshInstance3D = world.local_box(stand, Vector3(-0.8 + k * 0.4, 0.62, 0.03), Vector3(0.2, 0.14, 0.012), black)
		stripe.name = "Stripe%d" % k
	if signed:
		var sign := Label3D.new()
		sign.text = "ROAD CLOSED"
		sign.position = Vector3(0, 0.94, 0.04)
		sign.font_size = 64
		sign.pixel_size = 0.0042
		sign.modulate = Color("1b1d20")
		sign.outline_size = 0
		stand.add_child(sign)


# A wire fence shows the edge near roads; the wall behind it closes the whole district.
func build_boundary() -> void:
	var edge: PackedVector2Array = layout.boundary
	var faces := PackedVector3Array()
	var posts: Array[Transform3D] = []
	var wire: SurfaceTool = world.surface(world.paint(Color("7d7f78")))
	for i in edge.size():
		var a := edge[i]
		var b := edge[(i + 1) % edge.size()]
		var low_a := Vector3(a.x, -1.0, a.y)
		var low_b := Vector3(b.x, -1.0, b.y)
		var up := Vector3.UP * WALL_HEIGHT
		faces.append_array([low_a, low_b, low_b + up, low_a, low_b + up, low_a + up])
		var steps := maxi(1, roundi(a.distance_to(b) / 4.0))
		for k in steps:
			var p := a.lerp(b, float(k) / steps)
			var q := a.lerp(b, float(k + 1) / steps)
			if layout.in_deep_water(p) or layout.in_deep_water(q) or on_road(p.lerp(q, 0.5)):
				continue
			if p.x < layout.shore_x(p.y) + 3.0 or q.x < layout.shore_x(q.y) + 3.0:
				continue
			posts.append(Transform3D(Basis.from_scale(Vector3(0.13, 1.3, 0.13)), Vector3(p.x, world.LAND_Y + 0.6, p.y)))
			for height: float in [0.45, 0.8, 1.15]:
				var from := Vector3(p.x, world.LAND_Y + height, p.y)
				var to := Vector3(q.x, world.LAND_Y + height, q.y)
				world.quad(wire, from, to, to + Vector3.UP * 0.025, from + Vector3.UP * 0.025)
	world.finish(wire, "BoundaryWire")
	world.get_node("BoundaryWire").visibility_range_end = 0.0
	world.batch_groves("BoundaryPosts", world.box, world.paint(Color("b7b1a2")), posts)
	var wall := StaticBody3D.new()
	wall.name = "Boundary"
	var shape := CollisionShape3D.new()
	var surface := ConcavePolygonShape3D.new()
	surface.backface_collision = true
	surface.set_faces(faces)
	shape.shape = surface
	wall.add_child(shape)
	add_child(wall)


func on_road(point: Vector2) -> bool:
	for road: Dictionary in layout.exits + layout.side_roads:
		var points: PackedVector3Array = road.points
		var i: int = road.block
		if point.distance_to(Vector2(points[i].x, points[i].z)) < road.half_width + 2.4:
			return true
	return false


func plant_roads() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 66
	var palms: Array[Transform3D] = []
	var canopy: Array[Transform3D] = []
	for road: Dictionary in layout.exits + layout.side_roads:
		var points: PackedVector3Array = road.points
		for i in range(6, points.size(), 5):
			if points[i].y > 0.3:
				continue
			var across: Vector3 = layout.lateral(points, i, false)
			for side: float in [-1.0, 1.0]:
				var base: Vector3 = points[i] + across * side * (road.half_width + rng.randf_range(3.5, 18.0))
				base.y = world.LAND_Y
				var turn := Basis(Vector3.UP, rng.randf_range(0.0, TAU))
				var height := rng.randf_range(7.0, 12.5)
				var broad := rng.randf() < 0.3
				if not clear_of_roads(base) or layout.is_wet(Vector2(base.x, base.z)) or base.x < layout.shore_x(base.z) + 6.0:
					continue
				if broad:
					canopy.append(Transform3D(turn.scaled_local(Vector3.ONE * height / 12.5), base))
				else:
					palms.append(Transform3D(turn.scaled_local(Vector3.ONE * height * Village.PALM_SCALE), base))
	world.batch_groves("EdgePalms", preload("res://assets/environment/first_pickup/palm_tree.obj"), world.foliage(preload("res://assets/environment/first_pickup/palm_tree.png")), palms)
	world.batch_groves("EdgeCanopy", preload("res://assets/environment/kanakaalipalam/ciaba_tree01.obj"), world.foliage(preload("res://assets/environment/kanakaalipalam/ciaba_tree01.png"), Color.WHITE, 0.39), canopy)


func clear_of_roads(base: Vector3) -> bool:
	var near: int = layout.nearest_index(base)
	if base.distance_to(layout.ring[near]) < layout.widths[near] + world.fare_extension(near) + 3.5 or world.near_coastal_lot(base):
		return false
	if layout.lane_gap(base) < layout.LANE_HALF_WIDTH + 2.0 or Grove.covers(base):
		return false
	for road: Dictionary in layout.exits + layout.side_roads:
		if base.distance_to(road.points[layout.closest_index(road.points, base)]) < road.half_width + 3.0:
			return false
	return true
