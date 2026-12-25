extends "res://scenes/world/north_pickup_detail.gd"

const SHELTER := preload("res://assets/environment/kanakaalipalam/bus_stop_shelter.glb")
const BENCH := preload("res://assets/environment/kanakaalipalam/bench.obj")

const GRASS := preload("res://assets/environment/first_pickup/grass_05.png")
const SCENERY := "res://assets/maps/north_alappuzha/kanakaalipalam_scenery.json"
const PALM_SCALE := 1.0 / 439.74
# Stretches of the connector left without trees: open yards, then the fields by NH66.
const OPENINGS: Array[Vector2i] = [Vector2i(102, 113), Vector2i(186, 198), Vector2i(318, 332), Vector2i(352, 392)]

var ponds: Array[PackedVector2Array] = []
var views: Array[PackedVector2Array] = []
var paddy := PackedVector2Array()
var obstacles: Array[Dictionary] = []
var obstacle_cells := {}


func build_connector(world: Node3D) -> void:
	var layout = world.layout
	build_lots(layout, world.LAND_Y, [
		[24, -14.0, TILED], [37, -17.0, COTTAGE], [56, 15.0, HOUSE],
		[92, -12.0, KIOSK], [118, 16.0, TILED], [133, -15.0, BRICK],
		[166, 14.0, COTTAGE], [182, -16.5, TILED],
		[202, -18.0, HOUSE], [208, 13.0, COTTAGE], [223, 11.0, KIOSK],
		[232, 15.0, TILED], [238, -13.5, COTTAGE], [246, -10.0, KIOSK],
		[258, 14.0, HOUSE], [266, -16.0, BRICK], [272, 12.5, COTTAGE],
		[282, -13.0, TILED], [290, 10.5, KIOSK], [297, -17.0, HOUSE],
		[305, 13.5, COTTAGE], [314, -13.0, TILED], [327, -15.0, BRICK],
		[335, -16.5, HOUSE], [344, -11.5, COTTAGE], [350, 14.0, TILED],
		[361, 10.0, KIOSK], [370, -13.0, COTTAGE], [378, 15.0, HOUSE],
	], true)
	var shelter := SHELTER.instantiate() as Node3D
	shelter.name = "Shelter"
	var side: Vector3 = layout.lateral(layout.connector, 226, false)
	shelter.position = layout.connector[226] - side * 6.1
	shelter.position.y = world.LAND_Y
	shelter.basis = Basis(side, Vector3.UP, side.cross(Vector3.UP))
	add_child(shelter)
	var roof := shelter.find_children("*", "MeshInstance3D", true, false)[0] as MeshInstance3D
	roof.visibility_range_end = 150.0
	var bounds := shelter.global_transform.affine_inverse() * roof.global_transform * roof.get_aabb()
	collision_box(shelter, bounds.get_center(), bounds.size)
	var bench := MeshInstance3D.new()
	bench.name = "Bench"
	bench.mesh = BENCH
	var timber := StandardMaterial3D.new()
	timber.albedo_texture = preload("res://assets/environment/kanakaalipalam/bench.png")
	bench.material_override = timber
	bench.visibility_range_end = 90.0
	var shop := $Lots/Lot223 as Node3D
	bench.transform = shop.transform.translated_local(Vector3(3.5, 0, 4.4))
	add_child(bench)
	collision_box(bench, BENCH.get_aabb().get_center(), BENCH.get_aabb().size)
	build_water(world)
	build_paddy(world)
	add_obstacles(self)
	plant_groves(world)
	plant_verges(world)


func add_obstacles(parent: Node) -> void:
	for shape: CollisionShape3D in parent.find_children("*", "CollisionShape3D", true, false):
		if not shape.shape is BoxShape3D:
			continue
		var size := (shape.shape as BoxShape3D).size
		var item := {"inverse": shape.global_transform.affine_inverse(), "bounds": AABB(-size * 0.5, size)}
		obstacles.append(item)
		# Filed under every cell it could affect, allowing for a plant's padding.
		var at := shape.global_position
		var reach := size.length() * 0.5 + 7.5
		for x in range(floori((at.x - reach) / 16.0), floori((at.x + reach) / 16.0) + 1):
			for z in range(floori((at.z - reach) / 16.0), floori((at.z + reach) / 16.0) + 1):
				var cell := Vector2i(x, z)
				if not obstacle_cells.has(cell):
					obstacle_cells[cell] = []
				obstacle_cells[cell].append(item)


func outline_of(layout: RefCounted, entry: Dictionary) -> PackedVector2Array:
	var outline: PackedVector2Array = layout.flatten(layout.project_line(entry.points))
	outline.remove_at(outline.size() - 1)
	if Geometry2D.is_polygon_clockwise(outline):
		outline.reverse()
	return outline


func build_water(world: Node3D) -> void:
	var layout = world.layout
	var data: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(SCENERY))
	paddy = outline_of(layout, data.paddies[0])
	var pond_paint := ShaderMaterial.new()
	pond_paint.shader = world.WATER
	pond_paint.set_shader_parameter("water_color", Color("52705c"))
	var water: SurfaceTool = world.surface(pond_paint)
	var mud: SurfaceTool = world.branch_surface(preload("res://assets/environment/first_pickup/gravel_road_diff_1k.jpg"), Color("a39070"), 2.0)
	for entry: Dictionary in data.ponds:
		var pond := outline_of(layout, entry)
		ponds.append(pond)
		for index in Geometry2D.triangulate_polygon(pond):
			water.add_vertex(Vector3(pond[index].x, world.LAND_Y + 0.05, pond[index].y))
		build_bank(world, mud, pond)
		views.append(view_of(layout, pond))
	world.finish(water, "InlandPonds")
	world.finish(mud, "InlandBanks")


# The ground plane has no holes, so a low bank hides the raised water's edge.
static func build_bank(world: Node3D, mud: SurfaceTool, pond: PackedVector2Array) -> void:
	var rows: Array[PackedVector3Array] = []
	for i in pond.size():
		var before := (pond[i] - pond[i - 1]).normalized()
		var after := (pond[(i + 1) % pond.size()] - pond[i]).normalized()
		var outward := (before + after).normalized().orthogonal()
		if Geometry2D.is_point_in_polygon(pond[i] + outward * 0.02, pond):
			outward = -outward
		var row := PackedVector3Array()
		for step: Vector2 in [Vector2(-0.12, 0.0), Vector2(0.16, 0.11), Vector2(0.5, -0.03)]:
			var point := pond[i] + outward * step.x
			row.append(Vector3(point.x, world.LAND_Y + step.y, point.y))
		rows.append(row)
	for i in rows.size():
		var next := rows[(i + 1) % rows.size()]
		for j in 2:
			world.quad(mud, rows[i][j], rows[i][j + 1], next[j + 1], next[j])


# Area between a pond and the nearest stretch of road, kept free of tall plants.
func view_of(layout: RefCounted, pond: PackedVector2Array) -> PackedVector2Array:
	var closest := 0
	var lowest := INF
	for corner in pond:
		var i: int = layout.closest_index(layout.connector, Vector3(corner.x, 0, corner.y))
		var gap := corner.distance_squared_to(Vector2(layout.connector[i].x, layout.connector[i].z))
		if gap < lowest:
			lowest = gap
			closest = i
	var points := pond.duplicate()
	for i: int in [closest - 5, closest + 5]:
		points.append(Vector2(layout.connector[i].x, layout.connector[i].z))
	return Geometry2D.convex_hull(points)


func build_paddy(world: Node3D) -> void:
	var rice: SurfaceTool = world.branch_surface(preload("res://assets/environment/thottappally/Grass110.jpg"), Color("9fd44f"), 4.0)
	for index in Geometry2D.triangulate_polygon(paddy):
		rice.add_vertex(Vector3(paddy[index].x, world.LAND_Y + 0.02, paddy[index].y))
	world.finish(rice, "InlandPaddy")
	var bunds: SurfaceTool = world.branch_surface(preload("res://assets/environment/first_pickup/gravel_road_diff_1k.jpg"), Color("a3a86a"), 2.0)
	var edge := paddy.duplicate()
	edge.append(paddy[0])
	var lines: Array[PackedVector2Array] = [edge]
	var bounds := Rect2(paddy[0], Vector2.ZERO)
	for corner in paddy:
		bounds = bounds.expand(corner)
	for z in range(int(bounds.position.y) + 14, int(bounds.end.y), 28):
		lines.append_array(Geometry2D.intersect_polyline_with_polygon([Vector2(bounds.position.x, z), Vector2(bounds.end.x, z + 9)], paddy))
	for x in range(int(bounds.position.x) + 22, int(bounds.end.x), 44):
		lines.append_array(Geometry2D.intersect_polyline_with_polygon([Vector2(x, bounds.position.y), Vector2(x + 12, bounds.end.y)], paddy))
	for line in lines:
		for i in range(line.size() - 1):
			var side := (line[i + 1] - line[i]).normalized().orthogonal()
			var previous := PackedVector3Array()
			for step: Vector2 in [Vector2(-0.6, 0.0), Vector2(-0.25, 0.12), Vector2(0.25, 0.12), Vector2(0.6, 0.0)]:
				var a := line[i] + side * step.x
				var b := line[i + 1] + side * step.x
				var pair := PackedVector3Array([Vector3(a.x, world.LAND_Y + step.y, a.y), Vector3(b.x, world.LAND_Y + step.y, b.y)])
				if not previous.is_empty():
					world.quad(bunds, previous[0], pair[0], pair[1], previous[1])
				previous = pair
	world.finish(bunds, "InlandBunds")
	# Standing rice is only needed where NH66 passes close enough to show it.
	var rng := RandomNumberGenerator.new()
	rng.seed = 835
	var stalks: Array[Transform3D] = []
	var highway := PackedVector2Array()
	var middle: int = world.layout.connector_junctions[1]
	for i in range(middle - 60, middle + 61, 6):
		var point: Vector3 = world.layout.ring[posmod(i, world.layout.ring.size())]
		highway.append(Vector2(point.x, point.z))
	for x in range(int(bounds.position.x), int(bounds.end.x) + 1):
		for z in range(int(bounds.end.y) - 110, int(bounds.end.y) + 1):
			var spot := Vector2(x + rng.randf_range(-0.3, 0.3), z + rng.randf_range(-0.3, 0.3))
			var turn := rng.randf_range(0.0, TAU)
			var height := rng.randf_range(1.5, 1.9)
			if not Geometry2D.is_point_in_polygon(spot, paddy):
				continue
			for point in highway:
				if spot.distance_squared_to(point) < 62.0 * 62.0:
					stalks.append(Transform3D(Basis(Vector3.UP, turn).scaled_local(Vector3(2.6, height, 2.6)), Vector3(spot.x, world.LAND_Y, spot.y)))
					break
	var crop: StandardMaterial3D = world.foliage(GRASS, Color("cdf07c"), 0.14)
	crop.backlight_enabled = true
	crop.backlight = Color("7f9a45")
	world.batch_grass("InlandRice", crop, stalks)


func in_any(areas: Array[PackedVector2Array], site: Vector3) -> bool:
	for area in areas:
		if Geometry2D.is_point_in_polygon(Vector2(site.x, site.z), area):
			return true
	return false


# Padding is the plant's trunk or canopy clearance from walls, drives and road edges.
func is_clear(world: Node3D, site: Vector3, padding: float) -> bool:
	var layout = world.layout
	var point := Vector2(site.x, site.z)
	for road: PackedVector3Array in [layout.connector, layout.ring]:
		var i: int = layout.closest_index(road, site)
		var half_width: float = layout.CONNECTOR_HALF_WIDTH if road == layout.connector else layout.widths[i] + world.fare_extension(i)
		if point.distance_to(Vector2(road[i].x, road[i].z)) < half_width + 1.1 + padding:
			return false
	for road: Dictionary in layout.exits + layout.side_roads:
		var i: int = layout.closest_index(road.points, site)
		if point.distance_to(Vector2(road.points[i].x, road.points[i].z)) < road.half_width + 1.1 + padding:
			return false
	if world.reserved_for_branch(site, padding) or on_driveway(site) or in_any(ponds, site):
		return false
	if Geometry2D.is_point_in_polygon(point, paddy) or layout.is_wet(point):
		return false
	for item: Dictionary in obstacle_cells.get(Vector2i(floori(site.x / 16.0), floori(site.z / 16.0)), []):
		var local: Vector3 = item.inverse * site
		var bounds: AABB = item.bounds
		local.y = bounds.get_center().y
		if bounds.grow(padding).has_point(local):
			return false
	return true


func plant_groves(world: Node3D) -> void:
	var layout = world.layout
	var road: PackedVector3Array = layout.connector
	var rng := RandomNumberGenerator.new()
	var palms: Array[Transform3D] = []
	var canopy: Array[Transform3D] = []
	var bananas: Array[Transform3D] = []
	var young_bananas: Array[Transform3D] = []
	var shrubs: Array[Transform3D] = []
	for i in range(8, road.size() - 8, 5):
		var open := false
		for gap in OPENINGS:
			open = open or (i >= gap.x and i <= gap.y)
		var across: Vector3 = layout.lateral(road, i, false)
		for side: int in [-1, 1]:
			rng.seed = 1986 + 3 * i + side
			var anchor := road[i] + across * side * (rng.randf_range(48.0, 70.0) if open else rng.randf_range(9.0, 36.0))
			anchor.y = world.LAND_Y
			for j in 3:
				var base := anchor + Vector3(rng.randf_range(-5.5, 5.5), 0, rng.randf_range(-5.5, 5.5))
				var turn := Basis(Vector3.UP, rng.randf_range(0.0, TAU))
				var height := rng.randf_range(7.0, 12.5)
				if in_any(views, base) or not is_clear(world, base, 1.5):
					continue
				palms.append(Transform3D((turn * Basis(Vector3.FORWARD, 0.1 * sin(height * 3.0))).scaled_local(Vector3.ONE * height * PALM_SCALE), base))
				var low := base + turn.z * 1.3
				if is_clear(world, low, 0.7):
					shrubs.append(Transform3D(turn.scaled_local(Vector3.ONE * rng.randf_range(0.009, 0.014)), low))
			var shade := road[i] + across * side * rng.randf_range(17.0, 44.0)
			shade.y = world.LAND_Y
			var size := rng.randf_range(0.7, 1.0)
			if i % 3 == 0 and not open and not in_any(views, shade) and is_clear(world, shade, 4.2 * size):
				canopy.append(Transform3D(Basis(Vector3.UP, rng.randf_range(0.0, TAU)).scaled_local(Vector3.ONE * size), shade))
	for lot: Node3D in $Lots.get_children():
		rng.seed = hash(str(lot.name))
		for corner: Vector3 in [Vector3(-6.2, 0, 1.0), Vector3(6.4, 0, -1.5), Vector3(-5.0, 0, -6.4), Vector3(4.2, 0, -7.0)]:
			var base := lot.transform * (corner + Vector3(rng.randf_range(-0.7, 0.7), 0, rng.randf_range(-0.7, 0.7)))
			var pose := Transform3D(Basis(Vector3.UP, rng.randf_range(0.0, TAU)).scaled_local(Vector3.ONE * rng.randf_range(0.6, 0.88)), base)
			var young := rng.randf() < 0.5
			if in_any(views, base) or not is_clear(world, base, 1.5):
				continue
			(young_bananas if young else bananas).append(pose)
	for shrub in garden_shrubs:
		if is_clear(world, shrub.origin, 0.0):
			shrubs.append(shrub)
	# Growth on the far bank frames each pond without hiding the water.
	for pond in ponds:
		var middle := Vector2.ZERO
		for corner in pond:
			middle += corner / pond.size()
		var from: Vector3 = road[layout.closest_index(road, Vector3(middle.x, 0, middle.y))]
		var away := (middle - Vector2(from.x, from.z)).normalized()
		for i in pond.size():
			var corner := pond[i]
			if (corner - middle).dot(away) <= 0.0:
				continue
			var spot := corner + (corner - middle).normalized() * 1.5
			var base := Vector3(spot.x, world.LAND_Y, spot.y)
			if is_clear(world, base, 0.5):
				shrubs.append(Transform3D(Basis(Vector3.UP, i * 2.4).scaled_local(Vector3.ONE * (0.009 + 0.003 * sin(i * 1.7))), base))
	world.batch_groves("InlandPalms", preload("res://assets/environment/first_pickup/palm_tree.obj"), world.foliage(preload("res://assets/environment/first_pickup/palm_tree.png")), palms)
	world.batch_groves("InlandShrubs", preload("res://assets/environment/first_pickup/trop_shrub_05.obj"), world.foliage(preload("res://assets/environment/first_pickup/trop_shrub_05.png"), Color("b0c59c")), shrubs)
	world.batch_groves("InlandCanopy", preload("res://assets/environment/kanakaalipalam/ciaba_tree01.obj"), world.foliage(preload("res://assets/environment/kanakaalipalam/ciaba_tree01.png"), Color.WHITE, 0.39), canopy)
	world.batch_groves("InlandBanana", preload("res://assets/environment/kanakaalipalam/banana01.obj"), world.foliage(preload("res://assets/environment/kanakaalipalam/banana01.png"), Color.WHITE, 0.16), bananas)
	world.batch_groves("InlandYoungBanana", preload("res://assets/environment/kanakaalipalam/banana02.obj"), world.foliage(preload("res://assets/environment/kanakaalipalam/banana02.png"), Color.WHITE, 0.24), young_bananas)


func plant_verges(world: Node3D) -> void:
	var layout = world.layout
	var road: PackedVector3Array = layout.connector
	var rng := RandomNumberGenerator.new()
	rng.seed = 226
	var clumps: Array[Transform3D] = []
	for i in range(7, road.size() - 7, 2):
		var across: Vector3 = layout.lateral(road, i, false)
		for side: float in [-1.0, 1.0]:
			for j in 4:
				var site: Vector3 = road[i] + across * side * (layout.CONNECTOR_HALF_WIDTH + rng.randf_range(1.2, 3.8)) + across.cross(Vector3.UP) * rng.randf_range(-2.0, 2.0)
				site.y = world.LAND_Y
				var pose := Transform3D(Basis(Vector3.UP, rng.randf_range(0.0, TAU)).scaled_local(Vector3.ONE * rng.randf_range(0.68, 1.36)), site)
				if is_clear(world, site, 0.1):
					clumps.append(pose)
	world.batch_grass("InlandGrass", world.foliage(GRASS, Color("d0d5b4"), 0.42), clumps)
