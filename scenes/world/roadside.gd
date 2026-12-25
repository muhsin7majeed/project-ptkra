extends "res://scenes/world/kanakaalipalam.gd"

const OLD := preload("res://assets/environment/thottappally/indian_house_old.glb")
const Shops := preload("res://scenes/world/shop_row.gd")

# Shop streets, placed where the map has clusters of shops. Side 0 is both sides.
const TOWNS: Array[Dictionary] = [
	{"name": "Thottappally", "from": 7, "to": 17, "side": 1},
	{"name": "PallanaJunction", "from": 330, "to": 347, "side": 1},
	{"name": "Pallana", "from": 359, "to": 398, "side": 0},
	{"name": "PallanaEast", "from": 733, "to": 757, "side": 0},
	{"name": "KarthikaRoad", "from": 886, "to": 924, "side": 0},
	{"name": "KaruvattaWest", "from": 1056, "to": 1074, "side": 0},
	{"name": "HighSchoolJunction", "from": 1184, "to": 1194, "side": 0},
	{"name": "Kaduvankulangara", "from": 1258, "to": 1312, "side": 0},
	{"name": "Karuvatta", "from": 1492, "to": 1530, "side": 0},
	{"name": "NH66Stop", "from": 1905, "to": 1934, "side": 0},
	{"name": "ThottappallyNH66", "from": 2188, "to": 2208, "side": -1},
]
const FIRST := 470
const Grove := preload("res://scenes/world/grove.gd")
const FOOTPATH := 1.9
const POLE_STEP := 13

var world: Node3D
var layout: RefCounted
var shop_glow := StandardMaterial3D.new()


func dress(owner_world: Node3D) -> void:
	world = owner_world
	layout = world.layout
	shop_glow.cull_mode = BaseMaterial3D.CULL_DISABLED
	shop_glow.albedo_color = Color("b9ab8c")
	shop_glow.emission = Color("ffd79a")
	shop_glow.emission_energy_multiplier = 0.8
	paddy = world.get_node("Kanakaalipalam").paddy
	for part in ["FirstPickupDetail", "Kanakaalipalam"]:
		add_obstacles(world.get_node(part))
		driveways.append_array(world.get_node(part).driveways)
	build_towns()
	add_obstacles(self)
	build_homes()
	obstacles.clear()
	obstacle_cells.clear()
	for part in [world.get_node("FirstPickupDetail"), world.get_node("Kanakaalipalam"), self]:
		add_obstacles(part)
	build_median()
	build_signs()
	build_poles()
	build_river_banks()
	build_waterfront()
	plant_loop()


# One lamp per 48 m of street. Compatibility lights at most eight per mesh.
func lamp_sites() -> Array[Transform3D]:
	var sites: Array[Transform3D] = []
	for town in TOWNS:
		for i in range(town.from + 4, town.to, 22):
			if leaves_loop(i, 5.0):
				continue
			var side := 1.0 if town.side >= 0 else -1.0
			var toward: Vector3 = layout.lateral(layout.ring, i, true) * -side
			sites.append(Transform3D(Basis(toward, Vector3.UP, toward.cross(Vector3.UP)), layout.ring[i] - toward * (road_edge(i, side) + 0.35)))
	return sites


func in_town(index: int, margin := 0) -> bool:
	for town in TOWNS:
		if index >= town.from - margin and index <= town.to + margin:
			return true
	return false


# Distance from the centre line to the back of the shoulder, including fare bays.
func road_edge(index: int, side: float) -> float:
	return layout.widths[index] + (world.fare_extension(index) if side < 0.0 else 0.0) + 0.9


func leaves_loop(index: int, margin: float) -> bool:
	if world.near_intersection(index):
		return true
	for road: Dictionary in layout.exits + layout.side_roads:
		if layout.ring[index].distance_to(road.points[0]) < margin + road.half_width:
			return true
	for lane: Dictionary in layout.lanes:
		for join: int in lane.joins:
			if join >= 0 and layout.ring[index].distance_to(layout.ring[join]) < margin + layout.LANE_HALF_WIDTH - 1.0:
				return true
	for branch: PackedVector3Array in [layout.connector, layout.coastal_pocket]:
		for end: Vector3 in [branch[0], branch[-1]]:
			if layout.ring[index].distance_to(end) < margin + 3.0:
				return true
	return false


func build_towns() -> void:
	for town in TOWNS:
		var row: Node3D = Shops.new()
		row.name = town.name
		add_child(row)
		var rng := RandomNumberGenerator.new()
		rng.seed = hash(town.name)
		for side: int in [-1, 1]:
			if town.side != 0 and town.side != side:
				continue
			build_footpath(row, town.from, town.to, side)
			var i: int = town.from
			while i < town.to:
				var width := rng.randf_range(4.4, 8.2)
				var span := ceili(width / layout.spacing)
				var middle := i + span / 2
				if middle >= town.to:
					break
				if shop_fits(middle, side, width):
					var across: Vector3 = layout.lateral(layout.ring, middle, true) * side
					var front: Vector3 = layout.ring[middle] + across * (road_edge(middle, side) + FOOTPATH + 0.35)
					front.y = world.LAND_Y
					row.add_shop(Transform3D(Basis.looking_at(across, Vector3.UP), front), width, rng)
					i += span + (1 if rng.randf() < 0.3 else 0)
				else:
					i += 1
		row.finish(world, shop_glow)


func shop_fits(index: int, side: int, width: float) -> bool:
	if leaves_loop(index, width * 0.5 + 3.0) or layout.ring[index].y > 0.25:
		return false
	var across: Vector3 = layout.lateral(layout.ring, index, true) * side
	var along := across.cross(Vector3.UP)
	for depth: float in [FOOTPATH + 0.4, FOOTPATH + 8.5]:
		for x: float in [-0.5, 0.0, 0.5]:
			var site: Vector3 = layout.ring[index] + across * (road_edge(index, side) + depth) + along * x * width
			site.y = world.LAND_Y
			if not is_clear(world, site, 0.0) or site.x < layout.shore_x(site.z) + 12.0:
				return false
	return true


func build_footpath(row: Node3D, from: int, to: int, side: int) -> void:
	var paving: SurfaceTool = world.branch_surface(preload("res://assets/environment/first_pickup/concrete_floor_02_diff_1k.jpg"), Color("e2d3bd"), 2.4)
	var kerbs: Array[Transform3D] = []
	var dark_kerbs: Array[Transform3D] = []
	var up := Vector3.UP
	for i in range(from, to):
		if leaves_loop(i, 5.5) or leaves_loop(i + 1, 5.5) or layout.ring[i].y > 0.25:
			continue
		var a: Vector3 = layout.lateral(layout.ring, i, true) * side
		var b: Vector3 = layout.lateral(layout.ring, i + 1, true) * side
		var near_a: Vector3 = layout.ring[i] + a * road_edge(i, side) + up * 0.05
		var near_b: Vector3 = layout.ring[i + 1] + b * road_edge(i + 1, side) + up * 0.05
		world.quad(paving, near_a, near_b, near_b + b * (FOOTPATH + 0.6), near_a + a * (FOOTPATH + 0.6))
		var run := near_b - near_a
		var pose := Transform3D(Basis(up.cross(run).normalized() * 0.16, up * 0.36, run * 0.98), near_a.lerp(near_b, 0.5) - up * 0.15)
		(kerbs if i % 2 == 0 else dark_kerbs).append(pose)
	world.finish(paving, "%sFootpath%d" % [row.name, side])
	world.batch(world.box, world.paint(Color("d9d5c6")), kerbs)
	world.batch(world.box, world.paint(Color("3a3d3b")), dark_kerbs)


func build_homes() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 1201
	var entries: Array = []
	var taken: Array[Vector3] = []
	var models: Array[PackedScene] = [HOUSE, COTTAGE, TILED, OLD, COTTAGE, HOUSE, TILED, BRICK, KIOSK]
	for i in range(FIRST, layout.ring.size() - 14, 5):
		for side: int in [1, -1]:
			var index := i + (0 if side > 0 else 2)
			var model: PackedScene = models[rng.randi() % models.size()]
			var setback := rng.randf_range(10.0, 14.5) if model != KIOSK else rng.randf_range(5.5, 7.0)
			var skip := rng.randf() < (0.35 if layout.kind[index] == 1 else 0.5)
			if skip or in_town(index, 4) or leaves_loop(index, 12.0) or world.near_fare_stop(index) or layout.ring[index].y > 0.25:
				continue
			var across: Vector3 = layout.lateral(layout.ring, index, true) * side
			var site: Vector3 = layout.ring[index] + across * (layout.widths[index] + setback)
			site.y = world.LAND_Y
			var free := is_clear(world, site, 5.2) and not Grove.covers(site)
			for corner: Vector3 in [across * 6.0, across * -5.0, across.cross(Vector3.UP) * 6.0, across.cross(Vector3.UP) * -6.0]:
				free = free and not layout.is_wet(Vector2(site.x + corner.x, site.z + corner.z))
			for other in taken:
				free = free and other.distance_to(site) > 14.0
			if free:
				taken.append(site)
				entries.append([index, side * (layout.widths[index] + setback), model])
	build_lots(layout, world.LAND_Y, entries, false, "Homes")
	# The scanned house is darker than its neighbours.
	var plaster: BaseMaterial3D
	for lot: Node3D in $Homes.get_children():
		if lot.get_child(0).scene_file_path != OLD.resource_path:
			continue
		for part: MeshInstance3D in lot.get_child(0).find_children("*", "MeshInstance3D", true, false):
			if plaster == null:
				plaster = part.get_active_material(0).duplicate()
				plaster.albedo_color = Color(1.9, 1.85, 1.75)
				plaster.roughness = 0.95
				plaster.metallic = 0.0
			part.material_override = plaster


func build_median() -> void:
	var concrete: SurfaceTool = world.branch_surface(preload("res://assets/environment/first_pickup/concrete_floor_02_diff_1k.jpg"), Color("d8d2c2"), 2.4)
	var plants: Array[Transform3D] = []
	for i in range(layout.junctions[2] + 30, layout.ring.size() - 30):
		if median_gap(i) or median_gap(i + 1):
			continue
		var a: Vector3 = layout.ring[i]
		var b: Vector3 = layout.ring[i + 1]
		var ai: Vector3 = layout.lateral(layout.ring, i, true) * 0.6
		var bi: Vector3 = layout.lateral(layout.ring, i + 1, true) * 0.6
		var up := Vector3.UP * 0.2
		world.quad(concrete, a - ai, b - bi, b - bi + up, a - ai + up)
		world.quad(concrete, a + ai + up, b + bi + up, b + bi, a + ai)
		world.quad(concrete, a - ai + up, b - bi + up, b + bi + up, a + ai + up)
		for end: Array in [[i - 1, a, ai], [i + 2, b, bi]]:
			if median_gap(end[0]):
				world.quad(concrete, end[1] - end[2], end[1] + end[2], end[1] + end[2] + up, end[1] - end[2] + up)
		if i % 3 == 0 and a.y < 0.3:
			plants.append(Transform3D(Basis(Vector3.UP, i * 1.9).scaled_local(Vector3.ONE * 0.0062), a + up))
	world.finish(concrete, "HighwayMedian", 0.64)
	world.batch_groves("InlandShrubs", preload("res://assets/environment/first_pickup/trop_shrub_05.obj"), world.foliage(preload("res://assets/environment/first_pickup/trop_shrub_05.png"), Color("b0c59c")), plants)


# Openings at junctions and fare stops, plus regular U-turns.
func median_gap(index: int) -> bool:
	if leaves_loop(index, 9.0) or index % 130 < 6:
		return true
	for stop: int in world.FARE_STOPS:
		var ahead := absi(index - stop)
		if ahead > 5 and ahead < 13:
			return true
	return false


func build_poles() -> void:
	var concrete: StandardMaterial3D = world.paint(Color("a9a69b"))
	var poles: Array[Transform3D] = []
	var wire_paint: StandardMaterial3D = world.paint(Color("2b2f31"), true)
	for road: Array in [[layout.ring, 12, layout.ring.size() - 8, true], [layout.connector, 10, layout.connector.size() - 10, false]]:
		var points: PackedVector3Array = road[0]
		var last := Vector3.INF
		var last_across := Vector3.ZERO
		var wires: SurfaceTool = world.surface(wire_paint)
		var spans := 0
		for i in range(road[1], road[2], POLE_STEP):
			var across: Vector3 = layout.lateral(points, i, road[3])
			var base := Vector3.INF
			# Step along or back a little when the usual spot is taken.
			for shift: float in [0.0, 1.2, 2.4, 4.0]:
				var half: float = layout.widths[i] if road[3] else layout.CONNECTOR_HALF_WIDTH
				var spot: Vector3 = points[i] + across * (half + 1.55 + shift)
				spot.y = world.LAND_Y
				if points[i].y < 0.3 and is_clear(world, spot, 0.12) and clear_of_signs(spot):
					base = spot
					break
			if base == Vector3.INF:
				last = base
				continue
			poles.append(Transform3D(Basis.from_scale(Vector3(0.2, 7.8, 0.2)), base + Vector3.UP * 3.9))
			poles.append(Transform3D(Basis(across, Vector3.UP, across.cross(Vector3.UP)).scaled_local(Vector3(1.5, 0.1, 0.1)), base + Vector3.UP * 7.3))
			if last != Vector3.INF:
				spans += 1
				for lane: float in [-0.65, 0.0, 0.65]:
					hang(wires, last + last_across * lane + Vector3.UP * 7.42, base + across * lane + Vector3.UP * 7.42)
			if spans >= 6:
				close_wires(wires)
				wires = world.surface(wire_paint)
				spans = 0
			last = base
			last_across = across
		close_wires(wires)
	world.batch_groves("RoadsidePoles", world.box, concrete, poles)


func clear_of_signs(spot: Vector3) -> bool:
	for sign: Node3D in get_tree().get_nodes_in_group(&"road_signs"):
		if world.is_ancestor_of(sign) and sign.position.distance_to(spot) < 9.0:
			return false
	return true


func hang(wires: SurfaceTool, a: Vector3, b: Vector3) -> void:
	var previous := a
	for k in range(1, 7):
		var share := k / 6.0
		var point := a.lerp(b, share) - Vector3.UP * 0.75 * 4.0 * share * (1.0 - share)
		world.quad(wires, previous, point, point + Vector3.UP * 0.035, previous + Vector3.UP * 0.035)
		previous = point


func close_wires(wires: SurfaceTool) -> void:
	var part := MeshInstance3D.new()
	part.mesh = wires.commit()
	part.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	part.visibility_range_end = 170.0
	add_child(part)


func build_signs() -> void:
	world.add_sign(layout.junctions[0] + 26, "COASTAL ROAD  ↑\nPallana  പല്ലന")
	world.add_sign(layout.junctions[1] - 22, "←  Kumarakodi  കുമാരകോടി\n↑  Trikkunnappuzha  തൃക്കുന്നപ്പുഴ")
	world.add_sign(layout.junctions[1] + 50, "PALLANA\nപല്ലന")
	world.add_sign(layout.junctions[2] - 22, "←  Alappuzha  ആലപ്പുഴ\n→  Haripad  ഹരിപ്പാട്")
	world.add_sign(1486, "KARUVATTA\nകരുവാറ്റ")
	world.add_sign(layout.ring.size() - 34, "↑  Alappuzha  ആലപ്പുഴ\n←  Thottappally  തോട്ടപ്പള്ളി")
	for i: int in layout.connector_junctions:
		world.add_sign(i - 10, "KANAKAALIPALAM\nLocal connector")
	for i: int in [layout.junctions[2] + 44, 1580, 1780, 2060]:
		shield(i)


func shield(index: int) -> void:
	var across: Vector3 = layout.lateral(layout.ring, index, true)
	var stand := Node3D.new()
	stand.position = layout.ring[index] + across * (layout.widths[index] + 1.5)
	stand.rotation.y = world.yaw_at(index) + PI
	add_child(stand)
	world.local_box(stand, Vector3(0, 1.0, 0), Vector3(0.09, 2.3, 0.09), world.paint(Color("6e7062")))
	world.local_box(stand, Vector3(0, 2.35, 0.02), Vector3(0.92, 1.06, 0.05), world.paint(Color("20242a")))
	world.local_box(stand, Vector3(0, 2.35, 0.05), Vector3(0.82, 0.96, 0.04), world.paint(Color("f0b722")))
	var text := Label3D.new()
	text.text = "NH\n66"
	text.font = world.SIGN_FONT
	text.font_size = 72
	text.pixel_size = 0.0055
	text.line_spacing = -26.0
	text.outline_size = 0
	text.modulate = Color("20242a")
	text.position = Vector3(0, 2.33, 0.08)
	stand.add_child(text)


func build_river_banks() -> void:
	var mud: SurfaceTool = world.branch_surface(preload("res://assets/environment/first_pickup/gravel_road_diff_1k.jpg"), Color("8d8062"), 2.0)
	var palms: Array[Transform3D] = []
	var reeds: Array[Transform3D] = []
	var rng := RandomNumberGenerator.new()
	rng.seed = 332
	for water: PackedVector2Array in [layout.river] + layout.backwaters:
		var count := water.size()
		var flip := -1.0 if Geometry2D.is_polygon_clockwise(water) else 1.0
		for i in count:
			var a := water[i]
			var b := water[(i + 1) % count]
			var length := a.distance_to(b)
			var outward := (b - a).normalized().orthogonal() * flip
			if length < 0.2:
				continue
			if not layout.in_deep_water((a + b) * 0.5 + outward * 1.5):
				var rows: Array = []
				for point: Vector2 in [a, b]:
					var row := PackedVector3Array()
					for step: Vector2 in [Vector2(-0.4, 0.05), Vector2(0.35, 0.3), Vector2(1.7, -0.02)]:
						row.append(Vector3(point.x + outward.x * step.x, world.LAND_Y + step.y, point.y + outward.y * step.x))
					rows.append(row)
				if layout.ring[layout.nearest_index(Vector3(a.x, 0, a.y))].distance_to(Vector3(a.x, 0, a.y)) > 7.0:
					for j in 2:
						world.quad(mud, rows[0][j], rows[0][j + 1], rows[1][j + 1], rows[1][j])
			var walked := rng.randf_range(0.0, 7.0)
			while walked < length:
				var spot := a.lerp(b, walked / length) + outward * rng.randf_range(2.0, 6.5)
				walked += rng.randf_range(4.0, 11.0)
				var base := Vector3(spot.x, world.LAND_Y, spot.y)
				if base.distance_to(layout.ring[layout.nearest_index(base)]) > 240.0 or not is_clear(world, base, 1.5) or in_view(base):
					continue
				var turn := Basis(Vector3.UP, rng.randf_range(0.0, TAU))
				if rng.randf() < 0.6:
					palms.append(Transform3D((turn * Basis(Vector3.FORWARD, 0.16)).scaled_local(Vector3.ONE * rng.randf_range(7.5, 12.0) * PALM_SCALE), base))
				else:
					reeds.append(Transform3D(turn.scaled_local(Vector3.ONE * rng.randf_range(0.01, 0.017)), base))
	world.finish(mud, "RiverBanks")
	batch_plants(palms, [], reeds)


# Painted guard stones on the sea side, and country boats on nearby water.
func build_waterfront() -> void:
	var white: Array[Transform3D] = []
	var black: Array[Transform3D] = []
	for i in range(20, layout.junctions[1] - 10, 2):
		var across: Vector3 = layout.lateral(layout.ring, i, true)
		var spot: Vector3 = layout.ring[i] - across * (road_edge(i, -1.0) + 0.6)
		spot.y = world.LAND_Y
		if leaves_loop(i, 6.0) or world.near_fare_stop(i) or absi(i - world.CAREER_PICKUP) < 12 or not is_clear(world, spot, 0.2):
			continue
		var pose := Basis(across, Vector3.UP, across.cross(Vector3.UP))
		white.append(Transform3D(pose.scaled_local(Vector3(0.26, 0.86, 0.3)), spot + Vector3.UP * 0.43))
		black.append(Transform3D(pose.scaled_local(Vector3(0.27, 0.2, 0.31)), spot + Vector3.UP * 0.62))
	world.batch_groves("GuardStones", world.box, world.paint(Color("e6e2d4")), white)
	world.batch_groves("GuardBands", world.box, world.paint(Color("23272a")), black)
	var boats: Array[Transform3D] = []
	var rng := RandomNumberGenerator.new()
	rng.seed = 7
	for i in range(8, layout.ring.size(), 6):
		for side: float in [-1.0, 1.0]:
			var across: Vector3 = layout.lateral(layout.ring, i, true)
			var spot: Vector3 = layout.ring[i] + across * side * rng.randf_range(26.0, 75.0)
			var flat := Vector2(spot.x, spot.z)
			var turn := rng.randf_range(0.0, TAU)
			var bow := Vector2(sin(turn), cos(turn)) * 4.5
			if boats.size() < 16 and layout.in_deep_water(flat + bow) and layout.in_deep_water(flat - bow):
				if boats.is_empty() or boats[-1].origin.distance_to(spot) > 30.0:
					boats.append(Transform3D(Basis(Vector3.UP, turn), Vector3(spot.x, world.WATER_Y - 0.12, spot.z)))
	world.batch_groves("CountryBoats", canoe(), world.paint(Color("4a3426")), boats)


# A narrow vallam with raised ends, about 7.5 m long. No local model fits this shape.
func canoe() -> ArrayMesh:
	var hull := SurfaceTool.new()
	hull.begin(Mesh.PRIMITIVE_TRIANGLES)
	var rows: Array[PackedVector3Array] = []
	for k in 13:
		var t := k / 6.0 - 1.0
		var beam := 0.62 * (1.0 - pow(absf(t), 2.6)) + 0.03
		var rise := 0.55 * pow(absf(t), 3.0)
		var z := t * 3.75
		rows.append(PackedVector3Array([Vector3(-beam, 0.48 + rise, z), Vector3(-beam * 0.6, 0.05 + rise * 0.8, z), Vector3(0, -0.04 + rise * 0.7, z), Vector3(beam * 0.6, 0.05 + rise * 0.8, z), Vector3(beam, 0.48 + rise, z)]))
	for k in 12:
		for j in 4:
			world.quad(hull, rows[k][j], rows[k][j + 1], rows[k + 1][j + 1], rows[k + 1][j])
	for z: float in [-1.6, 0.3, 1.9]:
		world.quad(hull, Vector3(-0.55, 0.4, z), Vector3(0.55, 0.4, z), Vector3(0.55, 0.4, z + 0.22), Vector3(-0.55, 0.4, z + 0.22))
	hull.generate_normals()
	return hull.commit()


# Keep the existing sea openings and pond views, and leave finished areas alone.
func in_view(base: Vector3) -> bool:
	return Grove.covers(base) or world.open_coast(base) or in_any(world.get_node("Kanakaalipalam").views, base)


func plant_loop() -> void:
	var rng := RandomNumberGenerator.new()
	var palms: Array[Transform3D] = []
	var canopy: Array[Transform3D] = []
	var shrubs: Array[Transform3D] = []
	var bananas: Array[Transform3D] = []
	var grass: Array[Transform3D] = []
	for i in range(10, layout.ring.size() - 10, 4):
		var across: Vector3 = layout.lateral(layout.ring, i, true)
		var coast := i < FIRST
		var town := in_town(i, 1)
		for side: int in [-1, 1]:
			rng.seed = 90210 + 7 * i + side
			# The sea and the estuary stay visible from the coastal road.
			if coast and side < 0 and i < layout.junctions[1]:
				continue
			var edge := road_edge(i, side)
			# Broad trees make the middle layer, just behind walls and shops.
			for k in 2:
				var size := rng.randf_range(0.62, 1.05)
				var shade: Vector3 = layout.ring[i] + across * side * (edge + (rng.randf_range(13.5, 24.0) if town else rng.randf_range(4.6, 30.0))) + across.cross(Vector3.UP) * rng.randf_range(-4.0, 4.0)
				shade.y = world.LAND_Y
				if rng.randf() < 0.62 and is_clear(world, shade, 2.6 * size) and not in_view(shade):
					canopy.append(Transform3D(Basis(Vector3.UP, rng.randf_range(0.0, TAU)).scaled_local(Vector3.ONE * size), shade))
			if not coast:
				for k in 2:
					var base: Vector3 = layout.ring[i] + across * side * (edge + rng.randf_range(12.0 if town else 3.4, 34.0)) + across.cross(Vector3.UP) * rng.randf_range(-4.0, 4.0)
					base.y = world.LAND_Y
					if is_clear(world, base, 1.4) and not in_view(base):
						var turn := Basis(Vector3.UP, rng.randf_range(0.0, TAU))
						palms.append(Transform3D((turn * Basis(Vector3.FORWARD, rng.randf_range(-0.12, 0.12))).scaled_local(Vector3.ONE * rng.randf_range(7.0, 12.5) * PALM_SCALE), base))
			if town:
				continue
			for k in 3:
				var low: Vector3 = layout.ring[i] + across * side * (edge + rng.randf_range(1.6, 7.0)) + across.cross(Vector3.UP) * rng.randf_range(-4.0, 4.0)
				low.y = world.LAND_Y
				if is_clear(world, low, 0.8) and not in_view(low):
					shrubs.append(Transform3D(Basis(Vector3.UP, rng.randf_range(0.0, TAU)).scaled_local(Vector3.ONE * rng.randf_range(0.007, 0.013)), low))
			if not coast:
				for k in 5:
					var tuft: Vector3 = layout.ring[i] + across * side * (edge + rng.randf_range(0.2, 3.0)) + across.cross(Vector3.UP) * rng.randf_range(-4.4, 4.4)
					tuft.y = world.LAND_Y
					if is_clear(world, tuft, 0.0):
						grass.append(Transform3D(Basis(Vector3.UP, rng.randf_range(0.0, TAU)).scaled_local(Vector3.ONE * rng.randf_range(0.7, 1.4)), tuft))
	for lot: Node3D in $Homes.get_children():
		rng.seed = hash(str(lot.name))
		for corner: Vector3 in [Vector3(-6.4, 0, 1.0), Vector3(6.6, 0, -1.5), Vector3(4.6, 0, -7.4)]:
			var base := lot.transform * corner
			if is_clear(world, base, 1.4):
				bananas.append(Transform3D(Basis(Vector3.UP, rng.randf_range(0.0, TAU)).scaled_local(Vector3.ONE * rng.randf_range(0.6, 0.9)), base))
	for shrub in garden_shrubs:
		if is_clear(world, shrub.origin, 0.0):
			shrubs.append(shrub)
	batch_plants(palms, canopy, shrubs)
	world.batch_groves("InlandBanana", preload("res://assets/environment/kanakaalipalam/banana01.obj"), world.foliage(preload("res://assets/environment/kanakaalipalam/banana01.png"), Color.WHITE, 0.16), bananas)
	world.batch_grass("InlandGrass", world.foliage(GRASS, Color("d0d5b4"), 0.42), grass)


func batch_plants(palms: Array[Transform3D], canopy: Array[Transform3D], shrubs: Array[Transform3D]) -> void:
	world.batch_groves("InlandPalms", preload("res://assets/environment/first_pickup/palm_tree.obj"), world.foliage(preload("res://assets/environment/first_pickup/palm_tree.png")), palms)
	world.batch_groves("InlandCanopy", preload("res://assets/environment/kanakaalipalam/ciaba_tree01.obj"), world.foliage(preload("res://assets/environment/kanakaalipalam/ciaba_tree01.png"), Color.WHITE, 0.39), canopy)
	world.batch_groves("InlandShrubs", preload("res://assets/environment/first_pickup/trop_shrub_05.obj"), world.foliage(preload("res://assets/environment/first_pickup/trop_shrub_05.png"), Color("b0c59c")), shrubs)
