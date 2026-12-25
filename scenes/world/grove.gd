extends "res://scenes/world/kanakaalipalam.gd"

# Dense planting and homes for a finished area. Trees stand almost edge to edge,
# as they do in the aerial view, and greenery reaches the lanes.
const Kit := preload("res://scenes/world/plant_kit.gd")
# Finished areas: the Kumarakodi square, then the coast down from Thottappally.
const AREAS: Array[Rect2] = [Rect2(-70.0, 395.0, 520.0, 475.0), Rect2(-340.0, 4.0, 470.0, 391.0)]
const CELL := 36.0
const FIRST_HEDGE := 20
const TREE_STEP := 6.4
const OLD := preload("res://assets/environment/thottappally/indian_house_old.glb")
const ASIAN := preload("res://assets/environment/homes/asian_house.glb")
const SIMPLE := preload("res://assets/environment/homes/indonesian_house.glb")
# Model, scale, turn that brings its front to +Z.
const HOMES := [[ASIAN, 0.78, 0.0], [COTTAGE, 1.0, -PI / 2.0], [TILED, 1.0, PI], [ASIAN, 0.7, 0.0], [HOUSE, 1.0, PI], [SIMPLE, 1.0, 0.0], [OLD, 1.0, PI]]

var world: Node3D
var layout: RefCounted
var plants := {}
var clearings := FastNoiseLite.new()


static func covers(point: Vector3) -> bool:
	for area in AREAS:
		if area.has_point(Vector2(point.x, point.z)):
			return true
	return false


func dress(owner_world: Node3D) -> void:
	world = owner_world
	layout = world.layout
	clearings.seed = 66
	clearings.frequency = 0.018
	for kind: String in Kit.KINDS:
		plants[kind] = [] as Array[Transform3D]
	for part in ["FirstPickupDetail", "Kanakaalipalam", "Roadside"]:
		add_obstacles(world.get_node(part))
		driveways.append_array(world.get_node(part).driveways)
	build_homes()
	plant_trees()
	plant_edges()
	for kind: String in plants:
		batch(kind)


func build_homes() -> void:
	var data: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(layout.LANE_DATA))
	var plots: Array = data.buildings
	plots.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return a.area > b.area)
	var taken: Array[Vector3] = []
	var rng := RandomNumberGenerator.new()
	rng.seed = 241
	var group := Node3D.new()
	group.name = "Homes"
	add_child(group)
	for plot: Dictionary in plots:
		var site: Vector3 = layout.project_line([plot.at])[0]
		site.y = world.LAND_Y
		var choice: Array = HOMES[rng.randi() % HOMES.size()]
		if plot.area < 22.0 or not covers(site) or not is_clear(world, site, 5.4) or site.x < layout.shore_x(site.z) + 12.0:
			continue
		if taken.any(func(other: Vector3) -> bool: return other.distance_to(site) < 12.5):
			continue
		taken.append(site)
		var toward := nearest_road(site) - site
		# Keep the mapped angle, but turn the front to the road.
		var turn := atan2(plot.edge[0], -plot.edge[1])
		while absf(angle_difference(turn, atan2(toward.x, toward.z))) > PI * 0.25 + 0.01:
			turn += PI * 0.5
		place_home(group, choice, Transform3D(Basis(Vector3.UP, turn), site))
	add_obstacles(group)


func nearest_road(site: Vector3) -> Vector3:
	var best: Vector3 = layout.ring[layout.nearest_index(site)]
	for lane: Dictionary in layout.lanes:
		var near: Vector3 = lane.points[layout.closest_index(lane.points, site)]
		if near.distance_squared_to(site) < best.distance_squared_to(site):
			best = near
	return best


func place_home(group: Node3D, choice: Array, pose: Transform3D) -> void:
	var lot := Node3D.new()
	lot.transform = pose
	group.add_child(lot)
	var model := (choice[0] as PackedScene).instantiate() as Node3D
	lot.add_child(model)
	model.rotate_y(choice[2])
	model.scale = Vector3.ONE * float(choice[1])
	var bounds := AABB()
	var first := true
	for part: MeshInstance3D in model.find_children("*", "MeshInstance3D", true, false):
		part.visibility_range_end = 190.0
		var box := lot.global_transform.affine_inverse() * part.global_transform * part.get_aabb()
		bounds = box if first else bounds.merge(box)
		first = false
	# Models have different origins; centre them and stand them on the ground.
	var middle := bounds.get_center()
	model.position -= Vector3(middle.x, bounds.position.y, middle.z)
	collision_box(lot, Vector3(0, bounds.size.y * 0.5, 0), bounds.size * Vector3(0.94, 1.0, 0.94))


func plant_trees() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 7004
	for area in AREAS:
		plant_area(area, rng)


# Between the road and the sea or the estuary, a few palms and no hedges.
func seaward(site: Vector3) -> bool:
	var i: int = layout.nearest_index(site)
	if i > layout.junctions[1]:
		return false
	return (site - layout.ring[i]).dot(layout.lateral(layout.ring, i, true)) < 0.0


func plant_area(area: Rect2, rng: RandomNumberGenerator) -> void:
	var x := area.position.x
	while x < area.end.x:
		var z := area.position.y
		while z < area.end.y:
			var site := Vector3(x + rng.randf_range(-2.6, 2.6), world.LAND_Y, z + rng.randf_range(-2.6, 2.6))
			var roll := rng.randf()
			var skip := rng.randf()
			var size := rng.randf()
			z += TREE_STEP
			# Leave some sunlit clearings, more of them by the sea.
			var open := clearings.get_noise_2d(site.x, site.z)
			if open > 0.34 or (site.x < layout.shore_x(site.z) + 45.0 and skip < 0.5) or site.x < layout.shore_x(site.z) + 9.0:
				continue
			if world.open_coast(site) or not is_clear(world, site, 0.7):
				continue
			var shoreward := seaward(site)
			if shoreward and skip < 0.8:
				continue
			var kind := "palm" if roll < 0.3 or shoreward else ("tall" if roll < 0.55 else "shade")
			add(kind, site, size, rng)
			if skip > 0.45 and not shoreward:
				var low := site + Vector3(rng.randf_range(-2.6, 2.6), 0, rng.randf_range(-2.6, 2.6))
				if is_clear(world, low, 0.5):
					add(["shrub", "broadleaf", "fern", "shrub"][rng.randi() % 4], low, rng.randf(), rng)
		x += TREE_STEP


# A loose hedge along lanes and the main road, broken by gaps and gateways.
func plant_edges() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 4242
	var roads: Array = []
	for lane: Dictionary in layout.lanes:
		roads.append([lane.points, layout.LANE_HALF_WIDTH + 0.95, false])
	var main := PackedVector3Array()
	for i in range(FIRST_HEDGE, 560):
		main.append(layout.ring[i])
	roads.append([main, 0.0, true])
	for road: Array in roads:
		var points: PackedVector3Array = road[0]
		for i in points.size():
			if points[i].y > 0.3:
				continue
			var across: Vector3 = layout.lateral(points, i, false)
			var edge: float = road[1]
			if road[2]:
				edge = layout.widths[FIRST_HEDGE + i] + 1.3
			for side: float in [-1.0, 1.0]:
				if road[2] and (side < 0.0 and i < layout.junctions[1] - FIRST_HEDGE or world.get_node("Roadside").in_town(FIRST_HEDGE + i, 2)):
					continue
				# The kind changes slowly, so stretches read as one garden's hedge.
				var tone := clearings.get_noise_2d(points[i].x * 3.0 + side * 90.0, points[i].z * 3.0)
				if tone > 0.38:
					continue
				for k in 2:
					var site := points[i] + across * side * (edge + rng.randf_range(0.0, 1.5) + k * 1.1) + across.cross(Vector3.UP) * rng.randf_range(-1.0, 1.0)
					site.y = world.LAND_Y
					var kinds: Array = ["bush", "bush", "flowers"] if tone < -0.12 else (["shrub", "shrub", "broadleaf"] if tone < 0.12 else ["fern", "broadleaf", "shrub"])
					var kind: String = kinds[rng.randi() % 3]
					if is_clear(world, site, 0.0) and not world.open_coast(site):
						add(kind, site, rng.randf(), rng)


func add(kind: String, site: Vector3, size: float, rng: RandomNumberGenerator) -> void:
	var range_of: Vector2 = Kit.KINDS[kind].height
	var tall := lerpf(range_of.x, range_of.y, size)
	var basis := Basis(Vector3.UP, rng.randf_range(0.0, TAU)) * Basis(Vector3.RIGHT, rng.randf_range(-0.05, 0.05))
	var spread := tall * rng.randf_range(0.92, 1.18)
	plants[kind].append(Transform3D(basis.scaled_local(Vector3(spread, tall, spread)), site))


func batch(kind: String) -> void:
	var info: Dictionary = Kit.KINDS[kind]
	var cells := {}
	for pose: Transform3D in plants[kind]:
		var cell := Vector2i(floori(pose.origin.x / CELL), floori(pose.origin.z / CELL))
		if not cells.has(cell):
			cells[cell] = [] as Array[Transform3D]
		cells[cell].append(pose)
	for cell: Vector2i in cells:
		var close := patch(Kit.mesh(kind), cells[cell])
		close.name = "Grove_%s_%d_%d" % [kind, cell.x, cell.y]
		close.visibility_range_end = info.near
		close.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		if info.get("far", false):
			var far := patch(Kit.far_mesh(kind), cells[cell])
			far.name = "Far_%s_%d_%d" % [kind, cell.x, cell.y]
			far.visibility_range_begin = info.near
			far.visibility_range_end = Kit.FAR_RANGE
			far.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			# The flat picture also throws the near tree's shadow, at a fraction of the cost.
			var shade := patch(Kit.far_mesh(kind), cells[cell])
			shade.name = "Shade_%s_%d_%d" % [kind, cell.x, cell.y]
			shade.visibility_range_end = info.near + 15.0
			shade.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY


func patch(mesh: Mesh, poses: Array[Transform3D]) -> MultiMeshInstance3D:
	var parts := MultiMesh.new()
	parts.transform_format = MultiMesh.TRANSFORM_3D
	parts.mesh = mesh
	parts.instance_count = poses.size()
	for i in poses.size():
		parts.set_instance_transform(i, poses[i])
	var group := MultiMeshInstance3D.new()
	group.multimesh = parts
	add_child(group)
	return group
