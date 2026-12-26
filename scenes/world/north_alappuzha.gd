extends Node3D

signal registration_requested
signal fare_paid(amount: int)
signal loading(step: String, share: float)
signal built

const Weather := preload("res://scenes/world/career_weather.gd")
const Layout := preload("res://scenes/world/north_layout.gd")
const Fares := preload("res://scenes/world/north_fares.gd")
const Fare := preload("res://scenes/world/coast_fare.gd")
const PickupDetail := preload("res://scenes/world/north_pickup_detail.gd")
# Road samples for the pickup and drop-off of each fare, in travel order.
const FARE_STOPS := [35, 383, 742, 1919]
const CAREER_PICKUP := 78
const Stops := preload("res://scenes/world/career_stops.gd")
const RoadMap := preload("res://scenes/world/road_map.gd")
const COAST_DETAIL_END := 468
const POCKET_DROPOFF := 20
const POCKET_HALF_WIDTH := 2.05
const SPUR_HALF_WIDTH := 1.9
const BRANCH_INSET := 0.0
const WATER := preload("res://scenes/world/north_water.gdshader")
const GRAIN := preload("res://scenes/world/coast_grain.gdshader")
const LAND_Y := -0.18
const SECTION := 120.0
const SPLIT_ABOVE := 3000
# Streetlights shine on these, so they need small pieces. The rest is drawn in
# large ones, which costs less.
const LIT := ["NetworkRoad", "LaneRoads", "HighwayWorks"]
const SIGN_FONT := preload("res://assets/fonts/NotoSansMalayalam-Bold.ttf")
const WATER_Y := -0.07

var vehicle_scene := preload("res://scenes/vehicle/quickstep.tscn")
var profile: RefCounted # The player's career, for regulars and the ride app.
var car_choice := {} # What the player drives. Empty uses vehicle_scene.
var career_mode := false
# Set before adding to the tree to build over several frames behind a loading screen.
var staged := false
var complete := false
var weather: Weather
var needs_registration := false
var carless := false # The player has not bought a car yet.
var start_pose: Variant # Where to begin, if not the usual place.
var registration_bay: Transform3D
var registration_marker: Node3D
var registration_stop_time := 0.0
var layout := Layout.new()
var roads: RoadMap
var career_bays: Array[Transform3D] = []
var widened: Array[int] = []
var works: SurfaceTool
var cutter := preload("res://scenes/world/road_cutter.gd").new()
var road_count := 0
var skirts: Array[Array] = [] # Verges waiting until every road is down: mesh, road, corners, tints.
var mouths: Array[Array] = [] # Where roads join the loop: their first points and half width.
var sign_spots: Array[Transform3D] = [] # Inverse frames; +Z faces the driver.
var box := BoxMesh.new()
var random := RandomNumberGenerator.new()


func _enter_tree() -> void:
	# Only the career world is worn; other scenes share the drive script.
	preload("res://scenes/vehicle/quickstep_drive.gd").potholes = {}
	var car: Node3D = vehicle_scene.instantiate() if car_choice.is_empty() else preload("res://scenes/vehicle/car_builder.gd").build(car_choice)
	car.name = "Car"
	add_child(car)


func _ready() -> void:
	if staged:
		visible = false
		process_mode = Node.PROCESS_MODE_DISABLED
	random.seed = 447
	await breathe("Reading the map", 0.02)
	layout.load_network()
	widened.assign(FARE_STOPS)
	if career_mode:
		layout.load_surroundings()
		for stop in Stops.ring_stops():
			if not stop in widened:
				widened.append(stop)
		career_bays = Stops.bays(self)
	await breathe("Laying roads and water", 0.08)
	build_terrain()
	build_network()
	await breathe("Building bridges and houses", 0.2)
	build_bridge_edges()
	if career_mode:
		var detail := PickupDetail.new()
		detail.name = "FirstPickupDetail"
		add_child(detail)
		detail.decorate(bay_at(FARE_STOPS[0]), bay_at(CAREER_PICKUP), LAND_Y, layout)
		build_pickup_grass()
		build_coastal_banks()
		var village := preload("res://scenes/world/kanakaalipalam.gd").new()
		village.name = "Kanakaalipalam"
		add_child(village)
		village.build_connector(self)
	await breathe("Planting the coast", 0.28)
	build_scenery()
	if career_mode:
		await breathe("Opening the shops", 0.36)
		$Surroundings.build()
		var roadside := preload("res://scenes/world/roadside.gd").new()
		roadside.name = "Roadside"
		add_child(roadside)
		roadside.dress(self)
		var works_yard := preload("res://scenes/world/highway_works.gd").new()
		works_yard.name = "HighwaySite"
		add_child(works_yard)
		works_yard.build(self)
		await breathe("Growing the trees", 0.46)
		var grove := preload("res://scenes/world/grove.gd").new()
		grove.name = "Grove"
		add_child(grove)
		grove.dress(self)
		var worn := preload("res://scenes/world/potholes.gd").new()
		worn.name = "Worn"
		add_child(worn)
		worn.dig(self)
		var places := preload("res://scenes/world/places.gd").new()
		places.name = "Places"
		add_child(places)
		places.build(self, worn)
		worn.show_all(self)
		await breathe("Switching on the lights", 0.54)
		build_streetlights()
		var solids := preload("res://scenes/world/solids.gd").new()
		solids.name = "Solids"
		add_child(solids)
		solids.setup(self)
		weather = Weather.new(self)
	place_car()
	if career_mode:
		shade_car()
		if $Car.has_signal(&"refitted"):
			$Car.refitted.connect(shade_car)
		var crash := preload("res://scenes/vehicle/crash.gd").new()
		crash.name = "Crash"
		add_child(crash)
		crash.setup($Car, $Camera)
		if $Car.eased:
			var marks := preload("res://scenes/vehicle/tire_marks.gd").new()
			add_child(marks)
			marks.setup($Car)
			marks.layout = layout
			var motor := preload("res://scenes/vehicle/engine_sound.gd").new()
			add_child(motor)
			motor.setup($Car, $Camera)
			var tyres := preload("res://scenes/vehicle/road_sound.gd").new()
			add_child(tyres)
			tyres.setup($Car, $Camera)
		var nature := preload("res://scenes/world/nature_audio.gd").new()
		add_child(nature)
		nature.setup(self)
		var storm := preload("res://scenes/world/storm.gd").new()
		add_child(storm)
		storm.setup(weather)
	registration_bay = bay_at(FARE_STOPS[0])
	if needs_registration:
		require_registration()
	elif not carless:
		enable_fares()
	complete = true
	built.emit()


# Lets a frame pass so the loading screen can redraw.
func breathe(step: String, share: float) -> void:
	loading.emit(step, share)
	if staged:
		await get_tree().process_frame


func shade_car() -> void:
	var hull: Vector3 = $Car/ChassisCollision.shape.size
	preload("res://scenes/vehicle/contact_shadow.gd").add($Car, hull.x, hull.z)


# A car without taxi papers can't take fares.
func require_registration() -> void:
	needs_registration = true
	if has_node("TaxiFares"):
		var jobs := $TaxiFares
		remove_child(jobs)
		jobs.close()
		jobs.queue_free()
	if not is_instance_valid(registration_marker):
		registration_marker = Fare.make_marker(self, registration_bay, "REGISTRATION", Color("ffe09b"), -1.0)


func build_streetlights() -> void:
	var group := Node3D.new()
	group.name = "Streetlights"
	add_child(group)
	var sites: Array[Transform3D] = []
	for bay: Transform3D in [bay_at(FARE_STOPS[0]), bay_at(CAREER_PICKUP)]:
		sites.append(bay.translated_local(Vector3(-5.0, 0, 6.5)))
	var dropoff := pocket_dropoff_bay().translated_local(Vector3(7.0, 0, 0))
	dropoff.basis = dropoff.basis.rotated(Vector3.UP, PI)
	sites.append(dropoff)
	for index: int in layout.pocket_junctions:
		var frame := bay_at(index)
		var toward_lane: Vector3 = layout.coastal_pocket[POCKET_DROPOFF] - layout.ring[index]
		if frame.basis.x.dot(toward_lane) < 0.0:
			frame.basis = frame.basis.rotated(Vector3.UP, PI)
		frame.origin = layout.ring[index] - frame.basis.x * (layout.widths[index] + 1.5)
		sites.append(frame)
	sites.append_array($Roadside.lamp_sites())
	var steel := paint(Color("596565"))
	var bulb := paint(Color("ffdca0"))
	bulb.emission = Color("ffbc62")
	bulb.emission_energy_multiplier = 0.0
	bulb.emission_enabled = true
	for site in sites:
		var pole := Node3D.new()
		pole.transform = site
		pole.position.y = LAND_Y
		group.add_child(pole)
		var post := preload("res://assets/environment/props/street_light.glb").instantiate() as Node3D
		post.rotation.y = PI * 0.5
		post.scale = Vector3.ONE * 0.93
		pole.add_child(post)
		for part: MeshInstance3D in post.find_children("*", "MeshInstance3D", true, false):
			part.material_override = steel
			part.visibility_range_end = 220.0
		var lens := local_box(pole, Vector3(1.9, 5.9, 0), Vector3(0.68, 0.06, 0.32), bulb)
		lens.name = "Lens"
		var light := SpotLight3D.new()
		light.name = "Light"
		light.position = Vector3(1.9, 5.8, 0)
		light.basis = Basis.looking_at(Vector3(0.45, -1, 0))
		light.light_color = Color("ffbe72")
		light.light_energy = 7.0
		light.light_specular = 0.4
		light.distance_fade_enabled = true
		light.distance_fade_begin = 65.0
		light.distance_fade_length = 25.0
		light.spot_range = 17.0
		light.spot_angle = 62.0
		light.spot_attenuation = 0.55
		pole.add_child(light)


func bay_at(stop: int) -> Transform3D:
	var across := layout.lateral(layout.ring, stop, true)
	var point := layout.ring[stop] - across * (layout.widths[stop] + 1.9)
	return Transform3D(Basis(across, Vector3.UP, across.cross(Vector3.UP)), point)


func enable_fares() -> void:
	needs_registration = false
	carless = false
	if has_node("TaxiFares"):
		return
	if is_instance_valid(registration_marker):
		registration_marker.queue_free()
	if career_mode:
		var jobs := preload("res://scenes/world/career_fares.gd").new()
		jobs.name = "TaxiFares"
		jobs.fare_paid.connect(fare_paid.emit)
		add_child(jobs)
		jobs.open(self, profile)
		return
	var bays: Array[Transform3D] = []
	for stop: int in FARE_STOPS:
		bays.append(bay_at(stop))
	var fares := Fares.new()
	fares.name = "TaxiFares"
	fares.fare_paid.connect(fare_paid.emit)
	add_child(fares)
	fares.setup(bays, layout.ring, layout.connector, [layout.coastal_pocket, layout.gravel_spur])


func advance_registration(point: Vector3, speed: float, delta: float) -> void:
	if not needs_registration:
		return
	var local := registration_bay.affine_inverse() * point
	var metres := roundi(Vector2(local.x, local.z).length())
	var instruction := "Follow the coastal road" if metres > 25 else "Pull into the marked bay and stop"
	$HUD/TripStatus.text = "REGISTER YOUR TAXI  ·  %d m\n%s\nPaid fares unlock after registration" % [metres, instruction]
	var stopped_in_bay := absf(local.x) < 1.5 and absf(local.z) < Fare.BAY_HALF_LENGTH and absf(local.y) < 0.5 and speed <= Fare.STOP_SPEED
	registration_stop_time = registration_stop_time + delta if stopped_in_bay else 0.0
	if registration_stop_time >= Fare.STOP_SECONDS:
		registration_stop_time = 0.0
		registration_requested.emit()


func _physics_process(delta: float) -> void:
	var point: Vector3 = $Car.position
	if needs_registration:
		advance_registration(point, $Car.linear_velocity.length(), delta)
	var lost := point.y < -1.2 or (point.y < 0.015 and (point.x < shoreline(point.z) or layout.in_deep_water(Vector2(point.x, point.z))))
	if career_mode and (lost or Input.is_action_just_pressed(&"drive_reset")):
		# A test drive stays inside its yard.
		var yard := get_node_or_null("Places")
		if yard != null and yard.in_yard(point):
			$Car.spawn = yard.yard_start
		else:
			$Car.spawn = nearest_road_pose($Car.global_transform)
	if lost:
		$Car.reset_pending = true


# Where a stuck or sunken car is set down: the closest road, facing the way it went.
func nearest_road_pose(from: Transform3D) -> Transform3D:
	var best := Vector3.INF
	var along := Vector3.FORWARD
	var side := 0.0
	var roads_here: Array = [[layout.ring, true, 1.35], [layout.connector, false, 0.9], [layout.coastal_pocket, false, 0.0]]
	for lane: Dictionary in layout.lanes:
		roads_here.append([lane.points, false, 0.0])
	for road: Array in roads_here:
		var points: PackedVector3Array = road[0]
		var i: int = layout.closest_index(points, from.origin)
		var gap := Vector2(points[i].x - from.origin.x, points[i].z - from.origin.z).length_squared()
		if best == Vector3.INF or gap < Vector2(best.x - from.origin.x, best.z - from.origin.z).length_squared():
			best = points[i]
			along = layout.lateral(points, i, road[1]).cross(Vector3.UP)
			side = road[2]
	if along.dot(from.basis.z) < 0.0:
		along = -along
	return Transform3D(Basis(Vector3.UP, atan2(along.x, along.z)), best + Vector3.UP.cross(along) * side + Vector3.UP * 0.12)


func shoreline(z: float) -> float:
	return layout.shore_x(z)


func place_car() -> void:
	if start_pose is Transform3D:
		$Car.transform = start_pose
		$Car.spawn = start_pose
		$Car.reset_physics_interpolation()
		return
	var i: int = layout.junctions[0] + 19
	var forward := (layout.ring[i + 1] - layout.ring[i]).slide(Vector3.UP).normalized()
	var centre: Vector3 = layout.ring[i] + layout.lateral(layout.ring, i, true) * 1.35
	var pose := Transform3D(Basis(Vector3.UP, atan2(forward.x, forward.z)), centre + Vector3.UP * 0.07)
	$Car.transform = pose
	$Car.spawn = pose
	$Car.reset_physics_interpolation()


func build_terrain() -> void:
	var floor_plane := PlaneMesh.new()
	floor_plane.size = Vector2(4800, 5800)
	var ground := MeshInstance3D.new()
	ground.name = "Ground"
	ground.mesh = floor_plane
	if career_mode:
		var yard := ShaderMaterial.new()
		yard.shader = preload("res://scenes/world/thottappally_ground.gdshader")
		yard.set_shader_parameter("grass", preload("res://assets/environment/thottappally/Grass110.jpg"))
		yard.set_shader_parameter("soil", preload("res://assets/environment/first_pickup/gravel_road_diff_1k.jpg"))
		ground.material_override = yard
	else:
		ground.material_override = paint(Color("667a52"))
	ground.position = Vector3(850.0, LAND_Y, 290.0)
	ground.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(ground)
	var floor := StaticBody3D.new()
	var plane_shape := CollisionShape3D.new()
	plane_shape.shape = WorldBoundaryShape3D.new()
	floor.add_child(plane_shape)
	ground.add_child(floor)
	ground.set_meta(&"grip", 0.56)

	var deep := ShaderMaterial.new()
	deep.shader = WATER
	deep.set_shader_parameter("water_color", Color("477884"))
	var river_paint := ShaderMaterial.new()
	river_paint.shader = WATER
	river_paint.set_shader_parameter("water_color", Color("597c72"))

	var ocean := layout.shore.duplicate() as PackedVector2Array
	ocean.insert(0, Vector2(ocean[0].x, -2800.0))
	var south_end := maxf(3300.0, ocean[-1].y + 280.0)
	ocean.append(Vector2(ocean[-1].x, south_end))
	ocean.append(Vector2(-1850.0, south_end))
	ocean.append(Vector2(-1850.0, -2800.0))
	water_polygon(ocean, "ArabianSea", deep, WATER_Y)
	water_polygon(layout.river, "Pallanayaar", river_paint, WATER_Y - 0.006)

	var sand := surface(paint(Color("b7a37b")))
	for i in range(layout.shore.size() - 1):
		var a: Vector2 = layout.shore[i]
		var b: Vector2 = layout.shore[i + 1]
		var east := 8.0 + 3.5 * sin(a.y * 0.045)
		quad(sand, Vector3(a.x, LAND_Y + 0.013, a.y), Vector3(a.x + east, LAND_Y + 0.013, a.y),
			Vector3(b.x + east, LAND_Y + 0.013, b.y), Vector3(b.x, LAND_Y + 0.013, b.y))
	finish(sand, "BeachSand")


func water_polygon(outline: PackedVector2Array, part_name: String, color: Material, y: float) -> void:
	var mesh := surface(color)
	for index in Geometry2D.triangulate_polygon(outline):
		var point := outline[index]
		mesh.add_vertex(Vector3(point.x, y, point.y))
	finish(mesh, part_name)


func build_network() -> void:
	var road_paint := ShaderMaterial.new()
	road_paint.shader = GRAIN
	road_paint.set_shader_parameter("surface_color", Color("5d625e"))
	road_paint.set_shader_parameter("grain_strength", 0.16)
	var shoulder_paint: Material = paint(Color("968669"))
	if career_mode:
		road_paint.set_shader_parameter("pickup_detail", true)
		road_paint.set_shader_parameter("detail_albedo", preload("res://assets/environment/first_pickup/clean_asphalt_diff_1k.jpg"))
		road_paint.set_shader_parameter("detail_patch", preload("res://assets/environment/first_pickup/asphalt_02_diff_1k.jpg"))
		road_paint.set_shader_parameter("detail_normal", preload("res://assets/environment/first_pickup/asphalt_02_nor_gl_1k.jpg"))
		var textured_shoulder := ShaderMaterial.new()
		textured_shoulder.shader = GRAIN
		textured_shoulder.set_shader_parameter("surface_color", Color("968669"))
		textured_shoulder.set_shader_parameter("grain_strength", 0.0)
		textured_shoulder.set_shader_parameter("pickup_detail", true)
		textured_shoulder.set_shader_parameter("gravel", true)
		textured_shoulder.set_shader_parameter("detail_tile_metres", 2.0)
		textured_shoulder.set_shader_parameter("detail_albedo", preload("res://assets/environment/first_pickup/gravel_road_diff_1k.jpg"))
		shoulder_paint = textured_shoulder
	var asphalt := surface(road_paint)
	var shoulders := surface(shoulder_paint)
	var markings := surface(paint(Color("e8dcbf"), true))
	find_mouths()
	add_road_strip(layout.ring, true, asphalt, shoulders, markings)
	var edge: Node3D
	if career_mode:
		edge = preload("res://scenes/world/surroundings.gd").new()
		edge.name = "Surroundings"
		add_child(edge)
		edge.pave(self, asphalt, shoulders, markings)
	add_road_strip(layout.connector, false, asphalt, shoulders, markings)
	build_pocket_roads()
	if career_mode:
		var lane_network := preload("res://scenes/world/lanes.gd").new()
		lane_network.name = "Lanes"
		add_child(lane_network)
		lane_network.build(self)
		var humps := preload("res://scenes/world/speed_humps.gd").new()
		humps.name = "Humps"
		add_child(humps)
		humps.build(self)
	lay_skirts(shoulders)
	finish(asphalt, "NetworkRoad", 1.0)
	finish(shoulders, "Verge", 0.64)
	finish(markings, "RoadMarkings")
	if works != null:
		finish(works, "HighwayWorks", 0.66)
		works = null


func find_mouths() -> void:
	var back := layout.connector.duplicate()
	back.reverse()
	var roads_in: Array[Array] = [[layout.connector, Layout.CONNECTOR_HALF_WIDTH], [back, Layout.CONNECTOR_HALF_WIDTH]]
	if career_mode:
		for road: Dictionary in layout.exits + layout.side_roads:
			roads_in.append([road.points, road.half_width])
	for road in roads_in:
		mouths.append([road[0].slice(0, 12), road[1] + 1.2])


# Whether another road opens here, so the loop shows no worn edge or white line.
func at_mouth(point: Vector3) -> bool:
	for mouth in mouths:
		if mouth[0][0].distance_squared_to(point) > 900.0:
			continue
		for i in range(1, mouth[0].size()):
			if Geometry3D.get_closest_point_to_segment(point, mouth[0][i - 1], mouth[0][i]).distance_to(point) < mouth[1]:
				return true
	return false


# Verges go under everything, so they are cut by every road.
func lay_skirts(mesh: SurfaceTool) -> void:
	var waiting: Array[Array] = []
	for skirt in skirts:
		if skirt[0] != mesh:
			waiting.append(skirt)
			continue
		var tints: Array[Color] = []
		if skirt.size() > 3:
			tints.assign(skirt[3])
		cutter.lay(mesh, skirt[1], skirt[2], tints)
	skirts = waiting


# Side roads open out where they meet the loop.
func flare(points: PackedVector3Array, index: int, half_width: float) -> float:
	if not career_mode or half_width > 3.3:
		return 0.0
	var walked := mini(index, points.size() - 1 - index if points == layout.connector else index) * 2.2
	var tip := points[0] if walked == index * 2.2 else points[-1]
	var room: float = layout.widths[layout.nearest_index(tip)]
	return 1.5 * (1.0 - smoothstep(room - 0.5, room + 6.0, walked))


func add_road_strip(points: PackedVector3Array, closed: bool, asphalt: SurfaceTool, shoulders: SurfaceTool, markings: SurfaceTool, half_width := Layout.CONNECTOR_HALF_WIDTH) -> void:
	var road := road_count
	road_count += 1
	var strips: Array[Array] = []
	for i in range(points.size() - (0 if closed else 1)):
		var j := (i + 1) % points.size()
		var a := points[i]
		var b := points[j]
		var ai := layout.lateral(points, i, closed)
		var bi := layout.lateral(points, j, closed)
		var wi: float = layout.widths[i] if closed else half_width + flare(points, i, half_width)
		var wj: float = layout.widths[j] if closed else half_width + flare(points, j, half_width)
		var junction := near_intersection(i) if closed else (i < 4 or i > points.size() - 5)
		var roadside_tint := Color.WHITE
		if closed and not junction:
			roadside_tint = Color("e4e0cf") if layout.kind[i] == 1 else Color.WHITE
		var detail := road_surface_weight(i) if closed else float(career_mode)
		var next_detail := road_surface_weight(j) if closed else detail
		var left_width_a := wi + (fare_extension(i) if closed else 0.0)
		var left_width_b := wj + (fare_extension(j) if closed else 0.0)
		var left_a := a - ai * left_width_a
		var left_b := b - bi * left_width_b
		var right_a := a + ai * wi
		var right_b := b + bi * wj
		if closed and career_mode and layout.paved[i] < wi - 0.05 or closed and career_mode and layout.paved[j] < wj - 0.05:
			lay_works([a, b], [ai, bi], [layout.paved[i], layout.paved[j]], [wi, wj], [left_width_a, left_width_b], asphalt, detail, next_detail)
		else:
			# Moving an edge further off in the texture leaves no wear along it.
			var open := [Vector2.ZERO, Vector2.ZERO]
			if closed and junction or closed and career_mode and layout.kind[i] == 2:
				open = [Vector2(3.0 * float(at_mouth(right_a)), 3.0 * float(at_mouth(left_a))), Vector2(3.0 * float(at_mouth(right_b)), 3.0 * float(at_mouth(left_b)))]
			var from := Color(roadside_tint, detail)
			var to := Color(roadside_tint, next_detail)
			cutter.lay(asphalt, road, [left_a, right_a, right_b, left_b], [from, from, to, to],
				[Vector2(wi + left_width_a, 0.0) + open[0], Vector2(0.0, wi + left_width_a) + open[0], Vector2(0.0, wj + left_width_b) + open[1], Vector2(wj + left_width_b, 0.0) + open[1]])
		strips.append([left_a, right_a, right_b, left_b] as Array[Vector3])
		if maxf(a.y, b.y) < 0.25:
			var drop := Vector3.UP * 0.24
			var tints: Array[Color] = [Color(Color.WHITE, detail), Color(Color.WHITE, detail), Color(Color.WHITE, next_detail), Color(Color.WHITE, next_detail)]
			# At a sharp corner the loop's own asphalt cuts its verge too.
			var holder := -1 if junction else road
			skirts.append([shoulders, holder, [left_a - ai * 0.9 - drop, left_a, left_b, left_b - bi * 0.9 - drop] as Array[Vector3], tints])
			skirts.append([shoulders, holder, [right_a, right_a + ai * 0.9 - drop, right_b + bi * 0.9 - drop, right_b] as Array[Vector3], tints])
		if career_mode and closed and absi(i - layout.bridges[0].index) <= 32:
			for side: float in [-1.0, 1.0]:
				var edge_a := a + side * ai * (wi - 0.34) + Vector3.UP * 0.013
				var edge_b := b + side * bi * (wj - 0.34) + Vector3.UP * 0.013
				quad(markings, edge_a - ai * 0.05, edge_a + ai * 0.05, edge_b + bi * 0.05, edge_b - bi * 0.05)
		if closed and wi > 7.0 and career_mode:
			if not junction:
				mark_old_highway(markings, a, b, ai, bi, layout.paved[i], layout.paved[j], i)
		elif closed and wi > 7.0:
			if not junction:
				mark_highway(markings, a, b, ai, bi, wi, wj, i)
		elif closed and not junction and (layout.kind[i] != 1 or a.y > 0.8) and i % 5 == 2 or not closed and half_width > 3.0 and i % 5 == 2 and i > 6:
			var rise := Vector3.UP * 0.013
			quad(markings, a - ai * 0.06 + rise, a + ai * 0.06 + rise, b + bi * 0.06 + rise, b - bi * 0.06 + rise)
	for strip: Array[Vector3] in strips:
		cutter.claim(road, strip)


# Through the works: old asphalt in the middle, red earth on both sides, and
# proper asphalt out to the taxi stops.
func lay_works(at: Array, across: Array, tar: Array, wide: Array, left: Array, asphalt: SurfaceTool, detail: float, next_detail: float) -> void:
	if works == null:
		works = branch_surface(preload("res://assets/environment/first_pickup/gravel_road_diff_1k.jpg"), Color("f7c9a0"), 3.2)
	var ends: Array[Array] = []
	for k in 2:
		# A stop's bay is paved, and so is the way in to it.
		var bay := smoothstep(0.4, 3.0, left[k] - wide[k])
		var left_tar := lerpf(tar[k], left[k], bay)
		ends.append([at[k] - across[k] * left[k], at[k] - across[k] * left_tar, at[k] + across[k] * tar[k], at[k] + across[k] * wide[k], left_tar + tar[k]])
	var a: Array = ends[0]
	var b: Array = ends[1]
	road_quad(asphalt, [a[1], a[2], b[2], b[1]], Color.WHITE, detail, next_detail, [Vector2(a[4], 0.0), Vector2(0.0, a[4]), Vector2(0.0, b[4]), Vector2(b[4], 0.0)])
	quad(works, a[0], a[1], b[1], b[0])
	quad(works, a[2], a[3], b[3], b[2])


func mark_old_highway(markings: SurfaceTool, a: Vector3, b: Vector3, ai: Vector3, bi: Vector3, wi: float, wj: float, index: int) -> void:
	var rise := Vector3.UP * 0.013
	for side: float in [-1.0, 1.0]:
		var p := a + ai * side * (wi - 0.3) + rise
		var q := b + bi * side * (wj - 0.3) + rise
		if not at_mouth(p) and not at_mouth(q):
			quad(markings, p - ai * 0.06, p + ai * 0.06, q + bi * 0.06, q - bi * 0.06)
	if index % 5 < 2:
		quad(markings, a - ai * 0.07 + rise, a + ai * 0.07 + rise, b + bi * 0.07 + rise, b - bi * 0.07 + rise)


func mark_highway(markings: SurfaceTool, a: Vector3, b: Vector3, ai: Vector3, bi: Vector3, wi: float, wj: float, index: int) -> void:
	var rise := Vector3.UP * 0.013
	for side: float in [-1.0, 1.0]:
		var lines: Array[Vector2] = [Vector2(wi - 0.3, wj - 0.3), Vector2(1.0, 1.0)]
		if index % 5 < 2:
			lines.append(Vector2.ONE * (wi * 0.5 + 0.35))
		for line in lines:
			var p := a + ai * side * line.x + rise
			var q := b + bi * side * line.y + rise
			quad(markings, p - ai * 0.06, p + ai * 0.06, q + bi * 0.06, q - bi * 0.06)


func pocket_dropoff_bay() -> Transform3D:
	var across := layout.lateral(layout.coastal_pocket, POCKET_DROPOFF, false)
	var position_at: Vector3 = layout.coastal_pocket[POCKET_DROPOFF] - across * (POCKET_HALF_WIDTH + 1.55) - Vector3.UP * BRANCH_INSET
	return Transform3D(Basis(across, Vector3.UP, across.cross(Vector3.UP)), position_at)


func build_pocket_roads() -> void:
	var asphalt := branch_surface(preload("res://assets/environment/first_pickup/asphalt_02_diff_1k.jpg"), Color("c0b9af"), 3.0)
	var gravel := branch_surface(preload("res://assets/environment/first_pickup/gravel_road_diff_1k.jpg"), Color.WHITE, 2.0)
	build_branch_strip(layout.coastal_pocket, asphalt, false)
	build_branch_strip(layout.gravel_spur, gravel, true)
	var end: Vector3 = layout.gravel_spur[-1] - Vector3.UP * BRANCH_INSET
	for side in 24:
		var a := side * TAU / 24.0
		var b := (side + 1) * TAU / 24.0
		var from := end + Vector3(cos(a), 0.0, sin(a)) * 7.25
		var to := end + Vector3(cos(b), 0.0, sin(b)) * 7.25
		cutter.lay(gravel, -1, [end, from, to, to])
		cutter.claim(road_count, [end, from, to, to])
	road_count += 1
	finish(asphalt, "CoastalPocketRoad", 0.9)
	finish(gravel, "GravelSpur", 0.64)
	branch_sign(layout.coastal_pocket, 3, 1.0, "THOTTAPPALLY LANE")
	branch_sign(layout.coastal_pocket, layout.coastal_pocket.size() - 4, -1.0, "THOTTAPPALLY LANE")
	branch_sign(layout.gravel_spur, 3, 1.0, "GRAVEL LANE\nNO THROUGH ROAD")


func branch_surface(texture: Texture2D, tint: Color, tile_metres: float) -> SurfaceTool:
	var material := paint(tint)
	material.albedo_texture = texture
	material.uv1_triplanar = true
	material.uv1_world_triplanar = true
	material.uv1_scale = Vector3.ONE / tile_metres
	material.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
	return surface(material)


func build_branch_strip(points: PackedVector3Array, mesh: SurfaceTool, loose: bool) -> void:
	var left_edge := PackedVector3Array()
	var right_edge := PackedVector3Array()
	for i in points.size():
		var centre := points[i] - Vector3.UP * BRANCH_INSET
		var across := layout.lateral(points, i, false)
		var distance_from_junction := i if loose else mini(i, points.size() - 1 - i)
		var flare := 1.45 * (1.0 - smoothstep(1.0, 5.0, distance_from_junction))
		var turnaround_flare := 2.85 * smoothstep(float(points.size() - 9), float(points.size() - 3), i) if loose else 0.0
		var width := (SPUR_HALF_WIDTH if loose else POCKET_HALF_WIDTH) + flare + turnaround_flare
		var parking := 0.0 if loose else 5.55 * (1.0 - smoothstep(1.7, 4.4, absf(i - POCKET_DROPOFF)))
		left_edge.append(centre - across * (width + parking))
		right_edge.append(centre + across * width)
	var road := road_count
	road_count += 1
	for i in range(points.size() - 1):
		cutter.lay(mesh, road, [left_edge[i], right_edge[i], right_edge[i + 1], left_edge[i + 1]])
	for i in range(points.size() - 1):
		cutter.claim(road, [left_edge[i], right_edge[i], right_edge[i + 1], left_edge[i + 1]])


func branch_sign(points: PackedVector3Array, index: int, side: float, text: String) -> void:
	var marker := Node3D.new()
	marker.position = points[index] + layout.lateral(points, index, false) * side * 3.8
	marker.position.y = LAND_Y
	add_child(marker)
	local_box(marker, Vector3(0.0, 0.85, 0.0), Vector3(0.1, 1.7, 0.1), paint(Color("726d5f")))
	var label := Label3D.new()
	label.text = text
	label.position.y = 1.78
	label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	label.font_size = 56
	label.pixel_size = 0.008
	label.outline_size = 14
	label.modulate = Color("fff1c8")
	label.outline_modulate = Color("304840")
	marker.add_child(label)


func road_surface_weight(_index: int) -> float:
	return float(career_mode)


func pickup_surface_weight(index: int) -> float:
	return smoothstep(10.0, 21.0, index) * (1.0 - smoothstep(COAST_DETAIL_END - 12.0, COAST_DETAIL_END, index)) if career_mode else 0.0


func road_quad(mesh: SurfaceTool, vertices: Array[Vector3], tint: Color, start: float, end: float, uv: Array[Vector2] = []) -> void:
	for corner: int in [0, 1, 2, 0, 2, 3]:
		mesh.set_color(Color(tint, start if corner < 2 else end))
		if not uv.is_empty():
			mesh.set_uv(uv[corner])
		mesh.add_vertex(vertices[corner])


func road_map() -> RoadMap:
	if roads == null:
		roads = RoadMap.new(layout)
	return roads


func fare_extension(index: int) -> float:
	for stop in widened:
		var distance := layout.wrapped_distance(stop, index)
		if distance < 16.0:
			return 5.9 * (1.0 - smoothstep(5.0, 16.0, distance))
	return 0.0


func near_fare_stop(index: int) -> bool:
	for stop in widened:
		if layout.wrapped_distance(stop, index) < 19.0:
			return true
	return false


func near_intersection(index: int) -> bool:
	for i: int in layout.connector_junctions:
		if layout.wrapped_distance(i, index) < 11.0:
			return true
	for i: int in layout.junctions:
		if layout.wrapped_distance(i, index) < 9.0:
			return true
	return false


func build_bridge_edges() -> void:
	var rail_paint := paint(Color("c0b59e"))
	var metal := paint(Color("7e8279"))
	var rails := surface(rail_paint)
	var posts: Array[Transform3D] = []
	var guard := PackedVector3Array()
	for bridge: Dictionary in layout.bridges:
		var index: int = bridge.index
		var centre: Vector3 = layout.ring[index]
		var support_width: float = layout.widths[index] * 1.65
		var pier := box_at(Vector3(centre.x, centre.y * 0.40 - 0.3, centre.z), Vector3(support_width, centre.y * 1.04, 1.4), rail_paint)
		pier.rotation.y = yaw_at(index)
		if career_mode and index == layout.bridges[0].index:
			build_kumarakodi(index, ceili((float(bridge.half_span) + 36.0) / layout.spacing))
			continue
		var span := ceili((float(bridge.half_span) + 12.0) / layout.spacing)
		for i in range(index - span, index + span):
			var j := (i + 1) % layout.ring.size()
			var side_i := layout.lateral(layout.ring, i, true)
			var side_j := layout.lateral(layout.ring, j, true)
			for side: float in [-1.0, 1.0]:
				var a: Vector3 = layout.ring[i] + side * side_i * (layout.widths[i] - 0.10)
				var b: Vector3 = layout.ring[j] + side * side_j * (layout.widths[j] - 0.10)
				quad(rails, a + Vector3.UP * 0.56, b + Vector3.UP * 0.56, b + Vector3.UP * 0.78, a + Vector3.UP * 0.78)
				var up := Vector3.UP * 1.02
				guard.append_array([a, b, b + up, a, b + up, a + up])
				if i % 2 == 0:
					posts.append(Transform3D(Basis.from_scale(Vector3(0.14, 0.79, 0.16)), a + Vector3.UP * 0.37))
	finish(rails, "BridgeRails", 0.64)
	batch(box, metal, posts)
	if career_mode:
		# The rail is a thin strip that a bumper can hook over.
		for body: StaticBody3D in $BridgeRails.find_children("*", "StaticBody3D", true, false):
			body.free()
		add_barrier("BridgeBarrier", guard)


# A smooth wall along the inside of the railings. Cars slide along it.
func add_barrier(label: String, faces: PackedVector3Array) -> void:
	var barrier := StaticBody3D.new()
	barrier.name = label
	barrier.physics_material_override = PhysicsMaterial.new()
	barrier.physics_material_override.friction = 0.08
	var collision := CollisionShape3D.new()
	var shape := ConcavePolygonShape3D.new()
	shape.backface_collision = true
	shape.set_faces(faces)
	collision.shape = shape
	barrier.add_child(collision)
	add_child(barrier)


func build_kumarakodi(middle: int, span: int) -> void:
	var concrete: Array[Transform3D] = []
	var dark: Array[Transform3D] = []
	var reflectors: Array[Transform3D] = []
	var faces := PackedVector3Array()
	for side: float in [-1.0, 1.0]:
		var previous := Vector3.ZERO
		for i in range(middle - span, middle + span + 1):
			var across := layout.lateral(layout.ring, i, true)
			var outward := across * side
			var edge := layout.ring[i] + outward * (layout.widths[i] - 0.10)
			var axis := Basis(across, Vector3.UP, across.cross(Vector3.UP))
			var end := absi(i - middle) == span
			if end or (i - middle) % 2 == 0:
				var size := Vector3(0.32, 1.28, 0.42) if end else Vector3(0.24, 1.02, 0.23)
				var post := edge + outward * size.x * 0.5
				concrete.append(Transform3D(axis.scaled_local(size), post + Vector3.UP * size.y * 0.5))
				var patch := Vector3(0.34, 0.18, 0.44) if end else Vector3(0.25, 0.09, 0.25)
				reflectors.append(Transform3D(axis.scaled_local(patch), post + Vector3.UP * 0.76))
				if end:
					dark.append(Transform3D(axis.scaled_local(Vector3(0.33, 0.20, 0.43)), post + Vector3.UP * 1.0))
			if i != middle - span:
				var up := Vector3.UP * 1.02
				faces.append_array([previous, edge, edge + up, previous, edge + up, previous + up])
				var run := edge - previous
				var basis := Basis(Vector3.UP.cross(run).normalized(), Vector3.UP, run * 1.01)
				var centre := previous.lerp(edge, 0.5) + basis.x * side * 0.15
				var kerb := Transform3D(basis.scaled_local(Vector3(0.30, 0.40, 1.0)), centre)
				if (i - middle) % 2 == 0:
					concrete.append(kerb)
				else:
					dark.append(kerb)
				for height: float in [0.49, 0.94]:
					concrete.append(Transform3D(basis.scaled_local(Vector3(0.16, 0.14, 1.0)), centre + Vector3.UP * height))
			previous = edge
	batch(box, paint(Color("d6cdb6")), concrete)
	batch(box, paint(Color("e3b022")), dark)
	batch(box, paint(Color("ffb841"), true), reflectors)
	add_barrier("KumarakodiBarrier", faces)
	for direction: int in [-1, 1]:
		if not career_mode:
			add_sign(middle - direction * (span + 3), "KUMARAKODI BRIDGE\nകുമാരകോടി പാലം", direction)


func build_scenery() -> void:
	var green := paint(Color("416548"))
	var wood := paint(Color("785d45"))
	var leaves := PlaneMesh.new()
	var trunks: Array[Transform3D] = []
	var fronds: Array[Transform3D] = []
	var hedges: Array[Transform3D] = []
	var pickup_palms: Array[Transform3D] = []
	var shrub := SphereMesh.new()
	shrub.radial_segments = 8
	shrub.rings = 4
	for i in range(10, layout.ring.size(), 8):
		if near_intersection(i) or near_fare_stop(i) or layout.ring[i].y > 0.3:
			continue
		var point: Vector3 = layout.ring[i]
		var side := -1.0 if random.randf() < 0.47 else 1.0
		var offset := layout.lateral(layout.ring, i, true) * side
		var base := point + offset * (layout.widths[i] + random.randf_range(3.5, 10.0))
		if base.x < shoreline(base.z) + 1.0 or layout.is_wet(Vector2(base.x, base.z)):
			continue
		var height := random.randf_range(4.8, 8.1)
		var tilt := Basis(Vector3.FORWARD, random.randf_range(-0.12, 0.12))
		base.y = LAND_Y
		var scale := random.randf_range(0.55, 1.2)
		if reserved_for_branch(base, 1.0) or reserved_for_branch(base + offset * 1.4, 1.0) or on_exit(base, 2.0):
			continue
		if pickup_surface_weight(i) > 0.0:
			if near_coastal_lot(base) or open_coast(base):
				continue
			var palm_basis := (tilt * Basis(Vector3.UP, i * 2.4)).scaled_local(Vector3.ONE * (height / 439.74))
			pickup_palms.append(Transform3D(palm_basis, base))
			var back := base + offset * 3.2 + offset.cross(Vector3.UP) * 3.6
			if back.x > shoreline(back.z) + 1.0 and not open_coast(back) and not near_coastal_lot(back) and not reserved_for_branch(back, 1.0) and not on_exit(back, 2.0):
				pickup_palms.append(Transform3D(palm_basis.rotated(Vector3.UP, 2.8).scaled_local(Vector3.ONE * scale), back))
			continue
		if career_mode:
			continue
		trunks.append(Transform3D(tilt.scaled_local(Vector3(0.24, height, 0.22)), base + tilt.y * height * 0.5))
		for j in 6:
			var swing := Basis(Vector3.UP, TAU * j / 6.0 + height)
			var blade := swing * Basis(Vector3.RIGHT, 0.25 + 0.1 * (j % 2))
			fronds.append(Transform3D(blade.scaled_local(Vector3(0.56, 1.0, 2.5)), base + tilt.y * height + swing.z * 0.91))
		hedges.append(Transform3D(Basis.from_scale(Vector3(1.7, 0.83, 1.1) * scale), base + offset * 1.4 + Vector3.UP * 0.2))
	batch(box, wood, trunks)
	batch(leaves, green, fronds)
	batch(shrub, green, hedges)
	if career_mode:
		plant_coastal_groves(pickup_palms)
		var palm_paint := foliage(preload("res://assets/environment/first_pickup/palm_tree.png"))
		batch_groves("PickupPalms", preload("res://assets/environment/first_pickup/palm_tree.obj"), palm_paint, pickup_palms)

	for i in range(32, layout.ring.size() - 20, 32):
		if near_intersection(i) or near_fare_stop(i) or layout.ring[i].y > 0.3 or (layout.kind[i] == 1 and i % 3 != 0):
			continue
		var verge := layout.lateral(layout.ring, i, true)
		var site: Vector3 = layout.ring[i] + verge * (13.0 if i % 3 == 0 else -13.0)
		if site.x < shoreline(site.z) + 4.0 or layout.is_wet(Vector2(site.x, site.z)):
			continue
		build_house(site, yaw_at(i) + PI * 0.5, i)

	build_field_banks()
	for junction: int in [layout.junctions[1], layout.junctions[2]]:
		for offset: int in [-31, -20, -9, 9, 20, 31]:
			var i := posmod(junction + offset, layout.ring.size())
			if near_fare_stop(i):
				continue
			var across := layout.lateral(layout.ring, i, true)
			var site: Vector3 = layout.ring[i] + across * (8.7 if offset % 2 == 0 else -9.8)
			if site.x < shoreline(site.z) + 4.0 or layout.is_wet(Vector2(site.x, site.z)):
				continue
			var closest: Vector3 = layout.ring[layout.nearest_index(site)]
			if site.distance_to(closest) > 7.6:
				build_house(site, yaw_at(i) + PI * 0.5, i)

	if career_mode:
		return
	add_sign(layout.junctions[0] + 30, "THOTTAPPALLY\nCoastal road")
	add_sign(layout.junctions[1] - 12, "PALLANA / KUMARAKODI\nBridge ahead")
	add_sign(layout.bridges[0].index - 12, "KUMARAKODI BRIDGE")
	add_sign(layout.junctions[2] - 12, "KARUVATTA\nNH66 return")
	for i: int in layout.connector_junctions:
		add_sign(i - 9, "KANAKAALIPALAM\nLocal connector")


func open_coast(point: Vector3) -> bool:
	return point.x < 34.0 and point.z > 592.0 and point.z < 691.0


func plant_coastal_groves(palms: Array[Transform3D]) -> void:
	var shrubs: Array[Transform3D] = []
	var rng := RandomNumberGenerator.new()
	for i in range(20, COAST_DETAIL_END, 4):
		var across := layout.lateral(layout.ring, i, true)
		for side: int in [-1, 1]:
			if side < 0 and ((i >= 108 and i <= 136) or (i >= 310 and i <= 352)):
				continue
			rng.seed = 447 + 3 * i + side
			var anchor := layout.ring[i] + across * side * rng.randf_range(13.0, 42.0)
			anchor.y = LAND_Y
			for j in 4:
				var base := anchor + Vector3(rng.randf_range(-5, 5), 0, rng.randf_range(-5, 5))
				var height := rng.randf_range(6.0, 12.0)
				var angle := rng.randf_range(0, TAU)
				var nearest := layout.nearest_index(base)
				if base.distance_to(layout.ring[nearest]) < layout.widths[nearest] + fare_extension(nearest) + 3.0:
					continue
				if open_coast(base) or layout.is_wet(Vector2(base.x, base.z)):
					continue
				if base.x < shoreline(base.z) + 2.0 or reserved_for_branch(base, 2.0) or near_coastal_lot(base) or on_exit(base, 3.0):
					continue
				var tilt := Basis(Vector3.FORWARD, 0.12 * sin(angle))
				palms.append(Transform3D((Basis(Vector3.UP, angle) * tilt).scaled_local(Vector3.ONE * (height / 439.74)), base))
				for k in 3:
					var turn := Basis(Vector3.UP, angle + k * 2.1)
					shrubs.append(Transform3D(turn.scaled_local(Vector3.ONE * (0.009 + 0.002 * k)), base + turn.z * 1.1))
	shrubs.append_array($FirstPickupDetail.garden_shrubs)
	for i in [258, 264, 317, 320, 336, 345]:
		var side := layout.lateral(layout.ring, i, true)
		for j in 7:
			var base := layout.ring[i] - side * (12.5 + 1.4 * cos(j + i)) + side.cross(Vector3.UP) * (j - 3)
			base.y = LAND_Y
			var size := 0.011 + 0.004 * sin(i + j)
			shrubs.append(Transform3D(Basis(Vector3.UP, j * 1.4).scaled_local(Vector3.ONE * size), base))
	var leaves := foliage(preload("res://assets/environment/first_pickup/trop_shrub_05.png"), Color("b0c59c"))
	batch_groves("CoastalShrubs", preload("res://assets/environment/first_pickup/trop_shrub_05.obj"), leaves, shrubs)


func batch_groves(label: String, mesh: Mesh, material: Material, transforms: Array[Transform3D]) -> void:
	var cells := {}
	for pose in transforms:
		var cell := Vector2i(floori(pose.origin.x / 60.0), floori(pose.origin.z / 60.0))
		if not cells.has(cell):
			var group: Array[Transform3D] = []
			cells[cell] = group
		cells[cell].append(pose)
	for cell in cells:
		var section := batch(mesh, material, cells[cell])
		section.name = "%s%d_%d" % [label, cell.x, cell.y]
		var palms := label in ["PickupPalms", "InlandPalms", "InlandCanopy"]
		section.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON if palms or mesh is BoxMesh or label.begins_with("Coastal") or label.begins_with("Inland") and not "Rice" in label else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		# Plain posts and stones cost almost nothing, so they start far away.
		var plain := mesh is BoxMesh
		section.visibility_range_end = 280.0 if plain else (200.0 if palms else (75.0 if label.ends_with("Grass") else (90.0 if label == "InlandShrubs" else 135.0)))
		section.visibility_range_end_margin = 12.0


func near_coastal_lot(point: Vector3) -> bool:
	if $FirstPickupDetail.on_driveway(point):
		return true
	for landmark: Node3D in [$FirstPickupDetail/RegistrationOffice, $FirstPickupDetail/TeaShop]:
		if landmark.position.distance_squared_to(point) < 49.0:
			return true
	for lot: Node3D in $FirstPickupDetail/CoastalLots.get_children():
		if lot.position.distance_squared_to(point) < 49.0:
			return true
	return false


func build_coastal_banks() -> void:
	var banks := surface($Ground.material_override)
	for span: Vector2i in [Vector2i(255, 268), Vector2i(312, 347)]:
		var last := PackedVector3Array()
		for i in range(span.x, span.y + 1):
			var side := layout.lateral(layout.ring, i, true)
			var anchor := layout.ring[i] - side * (9.0 + 1.6 * sin(i * 0.32))
			anchor.y = LAND_Y - 0.04
			var crest := anchor + Vector3.UP * (0.25 + 0.14 * sin(i * 0.56)) * smoothstep(0.0, 4.0, mini(i - span.x, span.y - i))
			var row := PackedVector3Array([anchor - side * 3.0, crest, anchor + side * 2.4])
			if not last.is_empty():
				for j in 2:
					quad(banks, last[j], last[j + 1], row[j + 1], row[j])
			last = row
	finish(banks, "CoastalBanks")


func build_pickup_grass() -> void:
	batch_grass("PickupGrass", foliage(preload("res://assets/environment/first_pickup/grass_05.png"), Color("d0d5b4"), 0.42), pickup_grass_transforms())


func batch_grass(label: String, grass_paint: Material, clumps: Array[Transform3D]) -> void:
	var grass := surface(grass_paint)
	for blade in 3:
		var turn := Basis(Vector3.UP, blade * PI / 3.0)
		var tips: Array[Vector3] = [turn * Vector3(-0.23, 0, 0), turn * Vector3(0.23, 0, 0), turn * Vector3(0.23, 0.37, 0), turn * Vector3(-0.23, 0.37, 0)]
		var uvs: Array[Vector2] = [Vector2(0, 1), Vector2(1, 1), Vector2(1, 0), Vector2(0, 0)]
		for corner: int in [0, 1, 2, 0, 2, 3]:
			grass.set_uv(uvs[corner])
			grass.add_vertex(tips[corner])
	grass.generate_normals()
	batch_groves(label, grass.commit(), grass_paint, clumps)


func pickup_grass_transforms() -> Array[Transform3D]:
	var rng := RandomNumberGenerator.new()
	rng.seed = 183
	var clumps: Array[Transform3D] = []
	for i in range(15, COAST_DETAIL_END, 2):
		if near_intersection(i):
			continue
		var centre: Vector3 = layout.ring[i]
		var side := layout.lateral(layout.ring, i, true)
		for direction: float in [-1.0, 1.0]:
			if direction < 0.0 and (layout.wrapped_distance(i, FARE_STOPS[0]) < 12.0 or layout.wrapped_distance(i, CAREER_PICKUP) < 12.0 or layout.wrapped_distance(i, FARE_STOPS[1]) < 12.0):
				continue
			var edge: float = layout.widths[i] + (fare_extension(i) if direction < 0.0 else 0.0)
			for s in 4:
				if rng.randf() > pickup_surface_weight(i):
					continue
				var site := centre + side * direction * (edge + rng.randf_range(1.15, 3.35)) + side.cross(Vector3.UP) * rng.randf_range(-1.6, 1.6)
				if site.x < shoreline(site.z) or reserved_for_branch(site, 0.0) or on_exit(site, 0.0):
					continue
				site.y = LAND_Y
				var size := rng.randf_range(0.68, 1.36)
				var angle := rng.randf_range(0.0, TAU)
				if not $FirstPickupDetail.on_driveway(site):
					clumps.append(Transform3D(Basis(Vector3.UP, angle).scaled_local(Vector3.ONE * size), site))
	return clumps


func build_field_banks() -> void:
	if career_mode:
		return
	var paddies: Array[Transform3D] = []
	var plots: Array[Transform3D] = []
	for z in range(145, 615, 44):
		for x in range(600, 1430, 78):
			var site := Vector3(x + 0.13 * z, LAND_Y + 0.006, z)
			if layout.is_wet(Vector2(site.x, site.z)):
				continue
			var closest: Vector3 = layout.ring[layout.nearest_index(site)]
			if site.distance_to(closest) < 48.0:
				continue
			var width := random.randf_range(58.0, 72.0)
			if career_mode and site.distance_to(layout.connector[layout.closest_index(layout.connector, site)]) < 95.0:
				continue
			var transform_at := Transform3D(Basis(Vector3.UP, -0.13).scaled_local(Vector3(width, 0.012, 40.0)), site)
			if (x + z) % 3 == 0:
				paddies.append(transform_at)
			else:
				plots.append(transform_at)
	var rice: Material = paint(Color("718858"))
	var fallow: Material = paint(Color("7a804e"))
	if career_mode:
		rice = field_paint(Color("8fc24c"))
		fallow = field_paint(Color("b9c46e"))
	batch(box, rice, paddies)
	batch(box, fallow, plots)


func field_paint(tint: Color) -> StandardMaterial3D:
	var material := paint(tint)
	material.albedo_texture = preload("res://assets/environment/thottappally/Grass110.jpg")
	material.uv1_triplanar = true
	material.uv1_world_triplanar = true
	material.uv1_scale = Vector3.ONE / 5.0
	return material


# Roads that carry on past the loop.
func on_exit(site: Vector3, padding: float) -> bool:
	for road: Dictionary in layout.exits + layout.side_roads:
		var i := layout.closest_index(road.points, site)
		if Vector2(road.points[i].x - site.x, road.points[i].z - site.z).length() < road.half_width + 1.0 + padding:
			return true
	return layout.on_site(site, padding)


# Boards need clear ground around them and toward the driver who reads them.
func in_sight_of_sign(site: Vector3, padding: float) -> bool:
	for board in sign_spots:
		var local := board * site
		if absf(local.x) < 2.6 + padding and local.z > -1.6 - padding and local.z < 30.0:
			return true
	return false


func reserved_for_branch(site: Vector3, padding: float) -> bool:
	if career_mode and (layout.lane_gap(site) < Layout.LANE_HALF_WIDTH + 0.9 + padding or layout.at_lane_mouth(site, padding)):
		return true
	var point := Vector2(site.x, site.z)
	var bay := pocket_dropoff_bay()
	var bay_offset := bay.affine_inverse() * site
	if Vector2(bay_offset.x, bay_offset.z).length() < 7.2 + padding:
		return true
	var end: Vector3 = layout.gravel_spur[-1]
	if point.distance_to(Vector2(end.x, end.z)) < 8.0 + padding:
		return true
	for branch: PackedVector3Array in [layout.coastal_pocket, layout.gravel_spur]:
		if site.distance_squared_to(branch[0]) > 90.0 * 90.0:
			continue
		for i in range(branch.size() - 1):
			var a := Vector2(branch[i].x, branch[i].z)
			var b := Vector2(branch[i + 1].x, branch[i + 1].z)
			if point.distance_to(Geometry2D.get_closest_point_to_segment(point, a, b)) < 3.6 + padding:
				return true
	return false


func build_house(site: Vector3, yaw: float, index: int) -> void:
	if career_mode or pickup_surface_weight(index) > 0.5 or reserved_for_branch(site, 3.6):
		return
	var house := Node3D.new()
	house.position = Vector3(site.x, LAND_Y, site.z)
	house.rotation.y = yaw
	add_child(house)
	var wall := paint([Color("d2b887"), Color("a3aea0"), Color("bf986b")][index % 3])
	var roof := PrismMesh.new()
	var plaster := local_box(house, Vector3(0, 1.15, 0), Vector3(5.4, 2.3, 4.0), wall)
	var top := MeshInstance3D.new()
	top.mesh = roof
	top.material_override = paint(Color("965f4b"))
	top.position = Vector3(0, 2.82, 0)
	top.scale = Vector3(5.9, 1.3, 4.6)
	house.add_child(top)
	var trim := paint(Color("3b5350"))
	local_box(house, Vector3(-1.28, 1.38, 2.015), Vector3(0.95, 0.68, 0.05), trim)
	local_box(house, Vector3(1.38, 0.92, 2.015), Vector3(0.87, 1.8, 0.05), trim)
	var base := StaticBody3D.new()
	var shape := CollisionShape3D.new()
	var bounds := BoxShape3D.new()
	bounds.size = plaster.scale
	shape.shape = bounds
	shape.position = plaster.position
	base.add_child(shape)
	house.add_child(base)


func add_sign(index: int, text: String, bridge_direction := 0) -> void:
	var marker := Node3D.new()
	var across := layout.lateral(layout.ring, index, true)
	marker.position = layout.ring[index] + across * (layout.widths[index] + 1.4)
	marker.rotation.y = yaw_at(index) + PI
	if bridge_direction != 0:
		marker.position = layout.ring[index] + across * bridge_direction * (layout.widths[index] + 2.6)
		marker.position.y = LAND_Y
		if bridge_direction < 0:
			marker.rotation.y = yaw_at(index)
	add_child(marker)
	var green := paint(Color("294f49"), true)
	local_box(marker, Vector3(0.0, 0.97, 0.0), Vector3(0.1, 2.1, 0.1), paint(Color("6e7062")))
	local_box(marker, Vector3(0.0, 2.28, 0.0), Vector3(4.15, 0.98, 0.08), green)
	var label := Label3D.new()
	label.text = text
	label.position = Vector3(0.0, 2.31, 0.049)
	label.font_size = 74
	label.font = SIGN_FONT
	label.outline_size = 0
	var widest := 1.0
	for line in text.split("\n"):
		widest = maxf(widest, SIGN_FONT.get_string_size(line, HORIZONTAL_ALIGNMENT_LEFT, -1, 74).x)
	label.line_spacing = -18.0
	label.pixel_size = minf(0.0055, 3.9 / widest)
	label.modulate = Color("ffefd7")
	marker.add_to_group(&"road_signs")
	marker.add_child(label)


func yaw_at(i: int) -> float:
	var forward: Vector3 = layout.ring[(i + 1) % layout.ring.size()] - layout.ring[i]
	return atan2(forward.x, forward.z)


func surface(material: Material) -> SurfaceTool:
	var mesh := SurfaceTool.new()
	mesh.begin(Mesh.PRIMITIVE_TRIANGLES)
	mesh.set_material(material)
	return mesh


func quad(mesh: SurfaceTool, a: Vector3, b: Vector3, c: Vector3, d: Vector3) -> void:
	for p in [a, b, c, a, c, d]:
		mesh.add_vertex(p)


func finish(mesh: SurfaceTool, part_name: String, grip: float = -1.0) -> void:
	mesh.generate_normals()
	var part := MeshInstance3D.new()
	part.name = part_name
	part.mesh = mesh.commit()
	part.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(part)
	if grip >= 0.0:
		part.set_meta(&"grip", grip)
		part.create_trimesh_collision()
	if career_mode:
		split(part, SECTION if part_name in LIT else SECTION * 3.0)


# Long meshes are drawn as squares, so the ones out of view cost nothing and
# each gets its own eight lamps. The whole mesh stays for collision and lookups.
func split(part: MeshInstance3D, size: float) -> void:
	var arrays := part.mesh.surface_get_arrays(0)
	var points: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
	if points.size() < SPLIT_ABOVE or arrays[Mesh.ARRAY_INDEX] != null:
		return
	var cells := {}
	for i in range(0, points.size(), 3):
		var middle := (points[i] + points[i + 1] + points[i + 2]) / 3.0
		cells.get_or_add(Vector2i(floori(middle.x / size), floori(middle.z / size)), PackedInt32Array()).append(i)
	for cell: Vector2i in cells:
		var piece := []
		piece.resize(Mesh.ARRAY_MAX)
		for kind in [Mesh.ARRAY_VERTEX, Mesh.ARRAY_NORMAL, Mesh.ARRAY_COLOR, Mesh.ARRAY_TEX_UV]:
			if arrays[kind] == null:
				continue
			var from: Variant = arrays[kind]
			var to: Variant = from.duplicate()
			to.resize(cells[cell].size() * 3)
			var k := 0
			for i: int in cells[cell]:
				to[k] = from[i]
				to[k + 1] = from[i + 1]
				to[k + 2] = from[i + 2]
				k += 3
			piece[kind] = to
		var mesh := ArrayMesh.new()
		mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, piece)
		var section := MeshInstance3D.new()
		section.mesh = mesh
		section.material_override = part.mesh.surface_get_material(0)
		section.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		part.add_child(section)
	part.layers = 0


func paint(color: Color, unshaded: bool = false) -> StandardMaterial3D:
	var material := StandardMaterial3D.new()
	material.albedo_color = color
	material.roughness = 0.93
	material.cull_mode = BaseMaterial3D.CULL_DISABLED
	if unshaded:
		material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	return material


func foliage(texture: Texture2D, tint := Color.WHITE, cutoff := 0.45) -> StandardMaterial3D:
	var material := paint(tint)
	material.albedo_texture = texture
	material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR
	material.alpha_scissor_threshold = cutoff
	return material


func batch(mesh: Mesh, color: Material, transforms: Array[Transform3D]) -> MultiMeshInstance3D:
	var parts := MultiMesh.new()
	parts.transform_format = MultiMesh.TRANSFORM_3D
	parts.mesh = mesh
	parts.instance_count = transforms.size()
	for i in transforms.size():
		parts.set_instance_transform(i, transforms[i])
	var group := MultiMeshInstance3D.new()
	group.multimesh = parts
	group.material_override = color
	add_child(group)
	return group


func box_at(point: Vector3, size: Vector3, material: Material) -> MeshInstance3D:
	return local_box(self, point, size, material)


func local_box(parent: Node3D, point: Vector3, size: Vector3, material: Material) -> MeshInstance3D:
	var mesh := MeshInstance3D.new()
	mesh.mesh = box
	mesh.position = point
	mesh.scale = size
	mesh.material_override = material
	parent.add_child(mesh)
	return mesh
