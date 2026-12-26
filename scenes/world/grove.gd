extends "res://scenes/world/kanakaalipalam.gd"

# Dense planting and homes for the whole loop. Positions are worked out once by
# tools/bake_grove.gd; the game loads close detail around the car. Trees stand almost edge to edge,
# as they do in the aerial view, and greenery reaches the lanes.
const Kit := preload("res://scenes/world/plant_kit.gd")
const Data := preload("res://scenes/world/grove_data.gd")
const SAVED := "res://assets/maps/north_alappuzha/grove.res"
# Plants reach this far past the playable edge.
const SKIRT := 75.0
const CELL := 36.0
const FAR_CELL := 144.0
const LOAD_REACH := 108.0
const HOME_REACH := 330.0
const HOME_VIEW := 310.0
const HOME_WHOLE := 235.0 # Homes further off are still rising out of the ground.
# Trunks can be hit this close to the car. They sit on their own layer, which
# the chase camera ignores.
const TRUNK_REACH := 62.0
const TRUNK_LAYER := 2
const FIRST_HEDGE := 20
const TREE_STEP := 6.6
const OLD := preload("res://assets/environment/thottappally/indian_house_old.glb")
const ASIAN := preload("res://assets/environment/homes/asian_house.glb")
const SIMPLE := preload("res://assets/environment/homes/indonesian_house.glb")
# Model, scale, turn that brings its front to +Z.
const HOMES := [[ASIAN, 0.78, 0.0], [COTTAGE, 1.0, -PI / 2.0], [TILED, 1.0, PI], [ASIAN, 0.7, 0.0], [HOUSE, 1.0, PI], [SIMPLE, 1.0, 0.0], [OLD, 1.0, PI]]

var world: Node3D
var layout: RefCounted
var plants := {}
var clearings := FastNoiseLite.new()


var fields: Array[PackedVector2Array] = []
var field_bounds: Array[Rect2] = []
var data: Data
var car: Node3D
var chunks := {}
var trunks := {}
var homes_out := {}
var shapes := {}
var last_spot := Vector3.INF
var turn := 0
static var shade_reach := 80.0 # Set by the graphics quality.


func dress(owner_world: Node3D) -> void:
	world = owner_world
	layout = world.layout
	read_fields()
	build_fields()
	data = load(SAVED) if ResourceLoader.exists(SAVED) else null
	# Exported builds hold compiled scripts, so they trust the saved file.
	if data == null or not OS.has_feature("template") and data.stamp != stamp():
		push_warning("Plant positions are out of date. Run tools/bake_grove.gd.")
		data = plan()
	place_far()
	car = world.get_node("Car")


# Anything that changes where plants or homes go.
static func stamp() -> String:
	var parts := ""
	for file in ["res://assets/maps/north_alappuzha/lanes.json", "res://scenes/world/grove.gd", "res://scenes/world/plant_kit.gd", "res://scenes/world/grove_data.gd", "res://scenes/world/career_stops.gd", "res://scenes/world/site_plan.gd", "res://scenes/world/signs.gd", "res://scenes/world/north_layout.gd", "res://scenes/world/roadside.gd", "res://scenes/world/north_pickup_detail.gd", "res://scenes/world/kanakaalipalam.gd"]:
		parts += FileAccess.get_md5(file)
	return parts.md5_text()


func read_fields() -> void:
	var map: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(layout.LANE_DATA))
	for field: Dictionary in map.fields:
		var outline: PackedVector2Array = layout.flatten(layout.project_line(field.points))
		var bounds := Rect2(outline[0], Vector2.ZERO)
		for point in outline:
			bounds = bounds.expand(point)
		fields.append(outline)
		field_bounds.append(bounds)


func in_field(site: Vector3) -> bool:
	var point := Vector2(site.x, site.z)
	for i in fields.size():
		if field_bounds[i].has_point(point) and Geometry2D.is_point_in_polygon(point, fields[i]):
			return true
	return false


func build_fields() -> void:
	var crop: SurfaceTool = world.branch_surface(preload("res://assets/environment/thottappally/Grass110.jpg"), Color("a5cf5c"), 4.5)
	for outline in fields:
		for index in Geometry2D.triangulate_polygon(outline):
			crop.add_vertex(Vector3(outline[index].x, world.LAND_Y + 0.018, outline[index].y))
	world.finish(crop, "MappedFields")


# Slow: decides every position. The bake tool saves the result.
func plan() -> Data:
	clearings.seed = 66
	clearings.frequency = 0.018
	for kind: String in Kit.KINDS:
		plants[kind] = [] as Array[Transform3D]
	for part in ["FirstPickupDetail", "Kanakaalipalam", "Roadside"]:
		add_obstacles(world.get_node(part))
		driveways.append_array(world.get_node(part).driveways)
	var result := Data.new()
	result.stamp = stamp()
	build_homes(result)
	plant_trees()
	plant_edges()
	for kind: String in plants:
		for pose: Transform3D in plants[kind]:
			var row := PackedFloat32Array([pose.basis.x.x, pose.basis.y.x, pose.basis.z.x, pose.origin.x, pose.basis.x.y, pose.basis.y.y, pose.basis.z.y, pose.origin.y, pose.basis.x.z, pose.basis.y.z, pose.basis.z.z, pose.origin.z])
			file_under(result.near, CELL, kind, pose.origin, row)
			if Kit.KINDS[kind].get("far", false):
				crowd_under(result.far, FAR_CELL, kind, pose)
			else:
				crowd_under(result.low, CELL, kind, pose)
			crowd_under(result.shade, CELL, kind, pose)
	return result


func file_under(store: Dictionary, size: float, kind: String, at: Vector3, row: PackedFloat32Array) -> void:
	var cell := Vector2i(floori(at.x / size), floori(at.z / size))
	if not store.has(cell):
		store[cell] = {}
	if not store[cell].has(kind):
		store[cell][kind] = PackedFloat32Array()
	store[cell][kind].append_array(row)


# Every kind of plant in an area shares one row list, so it is drawn in one go.
func crowd_under(store: Dictionary, size: float, kind: String, pose: Transform3D) -> void:
	var cell := Vector2i(floori(pose.origin.x / size), floori(pose.origin.z / size))
	var span := Kit.picture_span(kind)
	var basis := pose.basis.scaled_local(Vector3.ONE * span)
	var facts := Kit.crowd_facts(kind)
	if not store.has(cell):
		store[cell] = PackedFloat32Array()
	store[cell].append_array(PackedFloat32Array([basis.x.x, basis.y.x, basis.z.x, pose.origin.x, basis.x.y, basis.y.y, basis.z.y, pose.origin.y, basis.x.z, basis.y.z, basis.z.z, pose.origin.z, facts.r, facts.g, facts.b, facts.a]))


# Distant trees for the whole map stay loaded; each is four triangles.
func place_far() -> void:
	for cell: Vector2i in data.far:
		var group := patch(self, Kit.crowd_mesh(), data.far[cell], true)
		group.visibility_range_end = Kit.FAR_RANGE + FAR_CELL * 0.5
		group.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF


func _process(_delta: float) -> void:
	if car == null:
		return
	var here := car.global_position
	# After a reset or a new start, fetch everything at once.
	var jumped := here.distance_to(last_spot) > 40.0
	last_spot = here
	# Plants and homes take turns, a little at a time.
	turn += 1
	if jumped or turn % 3 == 0:
		stream_plants(here, 64 if jumped else 2)
		stream_trunks(here)
	if jumped or turn % 3 == 1:
		stream_homes(here, 1000 if jumped else 1)
	if jumped or turn % 3 == 2:
		raise_homes(here)


func stream_plants(here: Vector3, budget: int) -> void:
	var middle := Vector2(here.x, here.z)
	for cell: Vector2i in chunks.keys():
		if middle.distance_to((Vector2(cell) + Vector2(0.5, 0.5)) * CELL) > LOAD_REACH + CELL:
			chunks[cell].queue_free()
			chunks.erase(cell)
	var span := ceili(LOAD_REACH / CELL)
	var home := Vector2i(floori(here.x / CELL), floori(here.z / CELL))
	var wanted: Array[Vector2i] = []
	for x in range(-span, span + 1):
		for z in range(-span, span + 1):
			var cell := home + Vector2i(x, z)
			if data.near.has(cell) and not chunks.has(cell) and middle.distance_to((Vector2(cell) + Vector2(0.5, 0.5)) * CELL) < LOAD_REACH:
				wanted.append(cell)
	if wanted.is_empty():
		return
	wanted.sort_custom(func(a: Vector2i, b: Vector2i) -> bool: return middle.distance_squared_to((Vector2(a) + Vector2(0.5, 0.5)) * CELL) < middle.distance_squared_to((Vector2(b) + Vector2(0.5, 0.5)) * CELL))
	for cell in wanted.slice(0, budget):
		chunks[cell] = grow_chunk(cell)


func stream_trunks(here: Vector3) -> void:
	var middle := Vector2(here.x, here.z)
	for cell: Vector2i in trunks.keys():
		if middle.distance_to((Vector2(cell) + Vector2(0.5, 0.5)) * CELL) > TRUNK_REACH + CELL * 0.5:
			trunks[cell].queue_free()
			trunks.erase(cell)
	var home := Vector2i(floori(here.x / CELL), floori(here.z / CELL))
	for x in range(-2, 3):
		for z in range(-2, 3):
			var cell := home + Vector2i(x, z)
			if data.near.has(cell) and not trunks.has(cell) and middle.distance_to((Vector2(cell) + Vector2(0.5, 0.5)) * CELL) < TRUNK_REACH:
				trunks[cell] = harden(data.near[cell])


func harden(kinds: Dictionary) -> StaticBody3D:
	var body := StaticBody3D.new()
	body.collision_layer = 1 << (TRUNK_LAYER - 1)
	body.collision_mask = 0
	for kind: String in kinds:
		if not Kit.KINDS[kind].has("trunk"):
			continue
		if not shapes.has(kind):
			shapes[kind] = CylinderShape3D.new()
			shapes[kind].radius = Kit.KINDS[kind].trunk
			shapes[kind].height = 3.0
		var rows: PackedFloat32Array = kinds[kind]
		for i in range(0, rows.size(), 12):
			var owner := body.create_shape_owner(body)
			body.shape_owner_add_shape(owner, shapes[kind])
			body.shape_owner_set_transform(owner, Transform3D(Basis.IDENTITY, Vector3(rows[i + 3], rows[i + 7] + 1.5, rows[i + 11])))
	add_child(body)
	return body


func grow_chunk(cell: Vector2i) -> Node3D:
	var kinds: Dictionary = data.near[cell]
	var chunk := Node3D.new()
	add_child(chunk)
	for kind: String in kinds:
		var info: Dictionary = Kit.KINDS[kind]
		var close := patch(chunk, Kit.mesh(kind), kinds[kind])
		close.visibility_range_end = info.near + CELL * 0.75 + 6.0
		close.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	if data.low.has(cell):
		# Low plants turn into flat pictures of themselves, then sink away.
		var flat := patch(chunk, Kit.crowd_mesh(), data.low[cell], true)
		flat.visibility_range_end = Kit.LOW_RANGE + CELL * 0.75
		flat.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	if data.shade.has(cell):
		# Pictures throw every plant's shadow, at a fraction of the cost, as far as the
		# sun's shadows reach, so they fade instead of ending.
		var shade := patch(chunk, Kit.crowd_mesh(true), data.shade[cell], true)
		shade.visibility_range_end = shade_reach + CELL * 0.75
		shade.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY
	return chunk


func stream_homes(here: Vector3, budget: int) -> void:
	for i: int in homes_out.keys():
		if homes_out[i].position.distance_to(here) > HOME_REACH + 40.0:
			homes_out[i].queue_free()
			homes_out.erase(i)
	# Nearest first, so nothing close is left for later.
	var wanted: Array[Vector2] = []
	for i in data.homes.size():
		var away: float = data.homes[i].origin.distance_squared_to(here)
		if away < HOME_REACH * HOME_REACH and not homes_out.has(i):
			wanted.append(Vector2(away, i))
	if budget < wanted.size():
		wanted.sort()
	for next in wanted.slice(0, budget):
		var i := int(next.y)
		homes_out[i] = place_home(self, HOMES[data.home_kinds[i]], data.homes[i])


# Far homes grow out of the ground instead of appearing whole.
func raise_homes(here: Vector3) -> void:
	for lot: Node3D in homes_out.values():
		var share := 1.0 - smoothstep(HOME_WHOLE, HOME_VIEW - 10.0, lot.position.distance_to(here))
		if lot.get_meta(&"share", 1.0) != share:
			lot.set_meta(&"share", share)
			var model := lot.get_child(0) as Node3D
			model.visible = share > 0.0
			model.position.y = -(1.0 - share) * float(lot.get_meta(&"tall")) + float(lot.get_meta(&"foot"))


func build_homes(result: Data) -> void:
	var map: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(layout.LANE_DATA))
	var plots: Array = map.buildings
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
		var choice := rng.randi() % HOMES.size()
		if plot.area < 22.0 or in_field(site) or not is_clear(world, site, 5.4) or site.x < layout.shore_x(site.z) + 12.0:
			continue
		if taken.any(func(other: Vector3) -> bool: return other.distance_to(site) < 12.5):
			continue
		taken.append(site)
		var toward := nearest_road(site) - site
		# Keep the mapped angle, but turn the front to the road.
		var turn := atan2(plot.edge[0], -plot.edge[1])
		while absf(angle_difference(turn, atan2(toward.x, toward.z))) > PI * 0.25 + 0.01:
			turn += PI * 0.5
		result.homes.append(Transform3D(Basis(Vector3.UP, turn), site))
		result.home_kinds.append(choice)
		place_home(group, HOMES[choice], result.homes[-1])
	add_obstacles(group)
	group.queue_free()


func nearest_road(site: Vector3) -> Vector3:
	var best: Vector3 = layout.ring[layout.nearest_index(site)]
	for lane: Dictionary in layout.lanes:
		var near: Vector3 = lane.points[layout.closest_index(lane.points, site)]
		if near.distance_squared_to(site) < best.distance_squared_to(site):
			best = near
	return best


func place_home(group: Node3D, choice: Array, pose: Transform3D) -> Node3D:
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
		part.visibility_range_end = HOME_VIEW + 15.0
		var box := lot.global_transform.affine_inverse() * part.global_transform * part.get_aabb()
		bounds = box if first else bounds.merge(box)
		first = false
	# Models have different origins; centre them and stand them on the ground.
	var middle := bounds.get_center()
	model.position -= Vector3(middle.x, bounds.position.y, middle.z)
	lot.set_meta(&"foot", model.position.y)
	lot.set_meta(&"tall", bounds.size.y + 0.3)
	collision_box(lot, Vector3(0, bounds.size.y * 0.5, 0), bounds.size * Vector3(0.94, 1.0, 0.94))
	return lot


func plant_trees() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 7004
	var edge: PackedVector2Array = layout.boundary
	for grown in Geometry2D.offset_polygon(layout.boundary, SKIRT, Geometry2D.JOIN_ROUND):
		if grown.size() > 20:
			edge = grown
	# Roads that leave the map keep their trees until they fade out.
	for road: Dictionary in layout.exits + layout.side_roads:
		for strip in Geometry2D.offset_polyline(layout.flatten(road.points), 48.0, Geometry2D.JOIN_ROUND, Geometry2D.END_ROUND):
			for merged in Geometry2D.merge_polygons(edge, strip):
				if not Geometry2D.is_polygon_clockwise(merged) and layout.area(merged) > layout.area(edge):
					edge = merged
	var bounds := Rect2(edge[0], Vector2.ZERO)
	for point in edge:
		bounds = bounds.expand(point)
	plant_area(bounds, edge, rng)


# Between the road and the sea or the estuary, a few palms and no hedges.
func seaward(site: Vector3) -> bool:
	var i: int = layout.nearest_index(site)
	if i > layout.junctions[1]:
		return false
	return (site - layout.ring[i]).dot(layout.lateral(layout.ring, i, true)) < 0.0


func plant_area(area: Rect2, edge: PackedVector2Array, rng: RandomNumberGenerator) -> void:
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
			if not Geometry2D.is_point_in_polygon(Vector2(site.x, site.z), edge) or in_field(site) or in_any(world.get_node("Kanakaalipalam").views, site):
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
	for i in range(FIRST_HEDGE, layout.ring.size() - 20):
		main.append(layout.ring[i])
	roads.append([main, 0.0, true])
	roads.append([layout.connector, layout.CONNECTOR_HALF_WIDTH + 1.0, false])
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
	if world.get_node("Roadside").on_footpath(site):
		return
	var range_of: Vector2 = Kit.KINDS[kind].height
	var tall := lerpf(range_of.x, range_of.y, size)
	var basis := Basis(Vector3.UP, rng.randf_range(0.0, TAU)) * Basis(Vector3.RIGHT, rng.randf_range(-0.05, 0.05))
	var spread := tall * rng.randf_range(0.92, 1.18)
	plants[kind].append(Transform3D(basis.scaled_local(Vector3(spread, tall, spread)), site))


func patch(parent: Node3D, mesh: Mesh, rows: PackedFloat32Array, crowd := false) -> MultiMeshInstance3D:
	var parts := MultiMesh.new()
	parts.transform_format = MultiMesh.TRANSFORM_3D
	parts.use_custom_data = crowd
	parts.mesh = mesh
	parts.instance_count = rows.size() / (16 if crowd else 12)
	parts.buffer = rows
	var group := MultiMeshInstance3D.new()
	group.multimesh = parts
	parent.add_child(group)
	return group
