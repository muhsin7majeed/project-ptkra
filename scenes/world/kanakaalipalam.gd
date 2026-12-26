extends "res://scenes/world/north_pickup_detail.gd"

const SHELTER := preload("res://assets/environment/kanakaalipalam/bus_stop_shelter.glb")
const BENCH := preload("res://assets/environment/kanakaalipalam/bench.obj")

const GRASS := preload("res://assets/environment/first_pickup/grass_05.png")
const SCENERY := "res://assets/maps/north_alappuzha/kanakaalipalam_scenery.json"
const PALM_SCALE := 1.0 / 439.74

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
	# Passengers wait and step out beside every stop.
	for bay: Transform3D in world.career_bays:
		if point.distance_to(Vector2(bay.origin.x, bay.origin.z)) < 4.4 + padding:
			return false
	for road: PackedVector3Array in [layout.connector, layout.ring]:
		var i: int = layout.closest_index(road, site)
		var half_width: float = layout.CONNECTOR_HALF_WIDTH if road == layout.connector else layout.widths[i] + world.fare_extension(i)
		if point.distance_to(Vector2(road[i].x, road[i].z)) < half_width + 1.1 + padding:
			return false
	for road: Dictionary in layout.exits + layout.side_roads:
		var i: int = layout.closest_index(road.points, site)
		if point.distance_to(Vector2(road.points[i].x, road.points[i].z)) < road.half_width + 1.1 + padding:
			return false
	if layout.on_site(site, padding) or world.in_sight_of_sign(site, padding) or world.reserved_for_branch(site, padding) or on_driveway(site) or in_any(ponds, site):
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
