extends Node3D

# The dealer and its test yard, petrol pumps and landmarks, on the plots in
# site_plan.gd. Each frame has +Z toward the road.
const Builder := preload("res://scenes/vehicle/car_builder.gd")
const Cars := preload("res://scenes/career/cars.gd")
const Fare := preload("res://scenes/world/coast_fare.gd")
const FOLDER := "res://assets/environment/%s.glb"
const DEALER := "Coast Road Motors"
const FLOOR := 0.05 # Paving above the ground.
const YARD_FRONT := -41.0
const YARD_BACK := -114.0
const YARD_HALF := 23.0
const RAMP_X := Vector2(11.0, 17.0)
const RAMP_HEIGHT := 1.3
const RAMP_STEPS := 28

var world: Node3D
var layout: RefCounted
var paving: SurfaceTool
var pumps: Array[Transform3D] = [] # Bays where a car can fill up.
var showroom_bay: Transform3D # Stop here to go in.
var delivery: Transform3D # Where a new car waits.
var yard_start: Transform3D
var cones: Array[RigidBody3D] = []
var cone_homes: Array[Transform3D] = []


func build(owner_world: Node3D, worn: Node3D) -> void:
	world = owner_world
	layout = world.layout
	paving = world.branch_surface(preload("res://assets/environment/first_pickup/concrete_floor_02_diff_1k.jpg"), Color("d9d2c3"), 3.0)
	for site: Dictionary in layout.sites:
		var plot := Node3D.new()
		plot.name = str(site.id).to_pascal_case()
		plot.transform = site.frame
		add_child(plot)
		match site.id:
			"dealer": build_dealer(plot, site, worn)
			"petrol_nh66_north", "petrol_nh66_south", "petrol_pallana": build_pump(plot, site)
			"restaurant": build_restaurant(plot, site)
			_: build_landmark(plot, site)
	world.finish(paving, "SitePaving", 0.9)


# Paving from the road's edge down to the plot, then flat to the given depth.
func pave(site: Dictionary, half: float, depth: float, from_x := 0.0) -> void:
	var frame: Transform3D = site.frame
	var rows: Array[Vector2] = [Vector2(1.0, 0.285), Vector2(-2.5, FLOOR), Vector2(-depth, FLOOR)]
	for k in 2:
		var a := rows[k]
		var b := rows[k + 1]
		slab(paving, frame, from_x - half, from_x + half, a, b)


# A strip between two rows, each a depth and a height. Its corners run so that
# it faces up: a surface facing down can be seen but not driven on.
func slab(mesh: SurfaceTool, frame: Transform3D, x0: float, x1: float, a: Vector2, b: Vector2) -> void:
	world.quad(mesh, frame * Vector3(x0, a.y, a.x), frame * Vector3(x0, b.y, b.x), frame * Vector3(x1, b.y, b.x), frame * Vector3(x1, a.y, a.x))


func put(plot: Node3D, file: String, at: Vector3, turn := 0.0, size := 1.0, solid := true, reach := 260.0) -> Node3D:
	var model := (load(FOLDER % file) as PackedScene).instantiate() as Node3D
	model.transform = Transform3D(Basis(Vector3.UP, turn).scaled(Vector3.ONE * size), at)
	plot.add_child(model)
	var bounds := AABB()
	var first := true
	for mesh: MeshInstance3D in model.find_children("*", "MeshInstance3D", true, false):
		mesh.visibility_range_end = reach
		var box := model.transform * mesh.transform * mesh.get_aabb()
		bounds = box if first else bounds.merge(box)
		first = false
	if solid:
		wall(plot, bounds.get_center(), bounds.size * Vector3(0.96, 1.0, 0.96))
	return model


func wall(plot: Node3D, at: Vector3, size: Vector3) -> void:
	var body := StaticBody3D.new()
	var shape := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = size
	shape.shape = box
	shape.position = at
	body.add_child(shape)
	plot.add_child(body)


# A lettered board, in the style of the shop signs.
func board(plot: Node3D, text: String, at: Vector3, size: Vector2, colour: Color, turn := 0.0, lit := true) -> void:
	var back := StandardMaterial3D.new()
	back.albedo_color = colour
	back.roughness = 0.8
	back.emission = colour.lightened(0.15)
	back.emission_energy_multiplier = 0.0
	back.emission_enabled = true
	if lit:
		world.get_node("Roadside").board_paints.append(back)
	var holder := Node3D.new()
	holder.transform = Transform3D(Basis(Vector3.UP, turn), at)
	plot.add_child(holder)
	world.local_box(holder, Vector3.ZERO, Vector3(size.x, size.y, 0.12), back)
	var label := Label3D.new()
	label.text = text
	label.font = world.SIGN_FONT
	label.font_size = 96
	label.outline_size = 0
	label.modulate = Color("f7f2e4")
	label.line_spacing = -26.0
	label.position.z = 0.07
	var widest := 1.0
	var lines := text.split("\n")
	for line in lines:
		widest = maxf(widest, world.SIGN_FONT.get_string_size(line, HORIZONTAL_ALIGNMENT_LEFT, -1, 96).x)
	label.pixel_size = minf(size.x * 0.9 / widest, size.y * 0.8 / (lines.size() * 118.0))
	label.visibility_range_end = 220.0
	holder.add_child(label)


func posts(plot: Node3D, spots: Array[Vector3], height: float) -> void:
	for spot in spots:
		world.local_box(plot, spot + Vector3.UP * height * 0.5, Vector3(0.12, height, 0.12), world.paint(Color("6e7062")))


func build_dealer(plot: Node3D, site: Dictionary, worn: Node3D) -> void:
	pave(site, 24.0, 38.0)
	put(plot, "places/showroom", Vector3(11.5, FLOOR, -24.0), PI, 1.15)
	board(plot, DEALER + "\nNILA  ·  KIRI  ·  MALABAR", Vector3(11.5, 8.4, -17.0), Vector2(12.0, 1.7), Color("1d4e6b"))
	# A tall board by the road.
	posts(plot, [Vector3(-21.6, 0, -4.0), Vector3(-17.6, 0, -4.0)], 5.2)
	board(plot, "NEW\nCARS", Vector3(-19.6, 5.0, -3.9), Vector2(4.6, 2.4), Color("1d4e6b"))
	var white: StandardMaterial3D = world.paint(Color("ece8dc"))
	# Parking bays with this year's cars.
	for k in 6:
		world.local_box(plot, Vector3(-22.0 + k * 3.2, FLOOR + 0.006, -29.5), Vector3(0.1, 0.012, 5.2), white)
	var shown := ["kiri", "urban", "eugene", "carter", "ace"]
	for k in shown.size():
		show_car(plot, shown[k], Vector3(-20.4 + k * 3.2, FLOOR, -29.5))
	showroom_bay = site.frame * Transform3D(Basis.IDENTITY, Vector3(3.0, FLOOR + 0.02, -10.5))
	delivery = site.frame * Transform3D(Basis.IDENTITY, Vector3(-4.0, FLOOR + 0.1, -13.0))
	Fare.make_marker(self, showroom_bay, "SHOWROOM", Color("a9d8ff"), -1.0)
	build_yard(plot, site, worn)


func show_car(plot: Node3D, id: String, at: Vector3) -> void:
	var spec: Dictionary = Cars.LIST[id]
	var model := (load("res://assets/vehicles/%s.glb" % spec.model) as PackedScene).instantiate() as Node3D
	model.transform = Transform3D(Basis(Vector3.UP, -PI * 0.5), at)
	plot.add_child(model)
	Builder.repaint(model, Cars.COLOURS[spec.colour])
	for mesh: MeshInstance3D in model.find_children("*", "MeshInstance3D", true, false):
		mesh.visibility_range_end = 120.0
	wall(plot, at + Vector3.UP * 0.7, Vector3(1.8, 1.4, 4.2))


# A fenced yard behind the showroom: asphalt, cones, a slope and a rough patch.
func build_yard(plot: Node3D, site: Dictionary, worn: Node3D) -> void:
	var frame: Transform3D = site.frame
	var tar: SurfaceTool = world.branch_surface(preload("res://assets/environment/first_pickup/asphalt_02_diff_1k.jpg"), Color("b5b0a8"), 3.0)
	var dirt: SurfaceTool = world.branch_surface(preload("res://assets/environment/first_pickup/gravel_road_diff_1k.jpg"), Color.WHITE, 2.0)
	slab(tar, frame, -YARD_HALF, YARD_HALF, Vector2(YARD_FRONT, FLOOR), Vector2(-92.0, FLOOR))
	slab(tar, frame, -YARD_HALF, 0.0, Vector2(-92.0, FLOOR), Vector2(YARD_BACK, FLOOR))
	slab(dirt, frame, 0.0, YARD_HALF, Vector2(-92.0, FLOOR), Vector2(YARD_BACK, FLOOR))
	# The slope: up, a flat top and down again, eased where they meet.
	for k in RAMP_STEPS:
		var a := ramp_row(k)
		var b := ramp_row(k + 1)
		slab(tar, frame, RAMP_X.x, RAMP_X.y, a, b)
		# Sides face outward.
		world.quad(tar, frame * Vector3(RAMP_X.x, 0.0, a.x), frame * Vector3(RAMP_X.x, 0.0, b.x), frame * Vector3(RAMP_X.x, b.y, b.x), frame * Vector3(RAMP_X.x, a.y, a.x))
		world.quad(tar, frame * Vector3(RAMP_X.y, 0.0, b.x), frame * Vector3(RAMP_X.y, 0.0, a.x), frame * Vector3(RAMP_X.y, a.y, a.x), frame * Vector3(RAMP_X.y, b.y, b.x))
	# White edges and yellow bars, so the slope stands out from the yard.
	var white_paint: SurfaceTool = world.surface(world.paint(Color("ece8dc"), true))
	var yellow_paint: SurfaceTool = world.surface(world.paint(Color("e8b32a"), true))
	var rise := Vector2(0.0, 0.012)
	for k in RAMP_STEPS:
		var a := ramp_row(k) + rise
		var b := ramp_row(k + 1) + rise
		slab(white_paint, frame, RAMP_X.x, RAMP_X.x + 0.18, a, b)
		slab(white_paint, frame, RAMP_X.y - 0.18, RAMP_X.y, a, b)
		if k in [1, 3, 5, RAMP_STEPS - 2, RAMP_STEPS - 4, RAMP_STEPS - 6]:
			slab(yellow_paint, frame, RAMP_X.x + 0.5, RAMP_X.y - 0.5, a, a.lerp(b, 0.4))
	world.finish(white_paint, "SlopeEdges")
	world.finish(yellow_paint, "SlopeBars")
	world.finish(tar, "YardAsphalt", 0.98)
	world.finish(dirt, "YardDirt", 0.62)
	var holes: Array[Transform3D] = []
	var rng := RandomNumberGenerator.new()
	rng.seed = 50
	for k in 16:
		worn.add_hole(holes, frame * Vector3(rng.randf_range(3.0, 20.0), FLOOR, rng.randf_range(-111.0, -95.0)), rng)
	var plane := PlaneMesh.new()
	plane.size = Vector2(2, 2)
	var broken := ShaderMaterial.new()
	broken.shader = preload("res://scenes/world/potholes.gdshader")
	world.batch_groves("YardHoles", plane, broken, holes)
	for k in 6:
		add_cone(plot, Vector3(-12.0, FLOOR, -54.0 - k * 9.0))
	var white: StandardMaterial3D = world.paint(Color("ece8dc"))
	for x: float in [-1.6, 1.6]:
		world.local_box(plot, Vector3(x, FLOOR + 0.006, -86.0), Vector3(0.1, 0.012, 5.4), white)
	world.local_box(plot, Vector3(0, FLOOR + 0.006, -88.7), Vector3(3.3, 0.012, 0.1), white)
	# Wire fence, with walls a little inside it that a bumper slides along.
	var rail: StandardMaterial3D = world.paint(Color("8a8f88"))
	var sides: Array[Array] = [[Vector3(-YARD_HALF, 0, YARD_FRONT), Vector3(YARD_HALF, 0, YARD_FRONT)], [Vector3(-YARD_HALF, 0, YARD_BACK), Vector3(YARD_HALF, 0, YARD_BACK)], [Vector3(-YARD_HALF, 0, YARD_FRONT), Vector3(-YARD_HALF, 0, YARD_BACK)], [Vector3(YARD_HALF, 0, YARD_FRONT), Vector3(YARD_HALF, 0, YARD_BACK)]]
	for side in sides:
		var a: Vector3 = side[0]
		var b: Vector3 = side[1]
		var run := b - a
		var along := Vector3(absf(run.x) + 0.05, 0.05, absf(run.z) + 0.05)
		for y: float in [0.4, 0.8, 1.2]:
			world.local_box(plot, (a + b) * 0.5 + Vector3.UP * y, along, rail)
		var count := roundi(run.length() / 4.0)
		for k in count + 1:
			world.local_box(plot, a.lerp(b, float(k) / count) + Vector3.UP * 0.65, Vector3(0.09, 1.3, 0.09), rail)
		wall(plot, (a + b) * 0.5 + Vector3.UP * 1.0, Vector3(absf(run.x) + 0.4, 2.6, absf(run.z) + 0.4))
	board(plot, "TEST YARD", Vector3(0, 2.1, YARD_FRONT - 0.2), Vector2(6.0, 1.0), Color("2f7a4a"), PI)
	yard_start = frame * Transform3D(Basis(Vector3.UP, PI), Vector3(0, FLOOR + 0.1, -52.0))


# For the big map: where, a letter and a colour.
func marks() -> Array[Array]:
	var result: Array[Array] = [[showroom_bay.origin, "C", Color("2f6f9e")]]
	for bay in pumps:
		result.append([bay.origin, "P", Color("2f8a4c")])
	return result


# Depth and height along the slope.
static func ramp_row(k: int) -> Vector2:
	var z := lerpf(-52.0, -80.0, float(k) / RAMP_STEPS)
	return Vector2(z, FLOOR + RAMP_HEIGHT * smoothstep(-52.0, -63.0, z) * (1.0 - smoothstep(-69.0, -80.0, z)))


func in_yard(point: Vector3) -> bool:
	var local: Vector3 = layout.sites[0].inverse * point
	return absf(local.x) < YARD_HALF + 1.0 and local.z < YARD_FRONT and local.z > YARD_BACK - 1.0


# Light enough to be knocked over. They share the poles' layer, so wheels and
# the chase camera don't react to them.
func add_cone(plot: Node3D, at: Vector3) -> void:
	var cone := RigidBody3D.new()
	cone.mass = 3.0
	cone.collision_layer = 2
	cone.collision_mask = 3
	cone.position = at + Vector3.UP * 0.02
	cone.sleeping = true
	var shape := CollisionShape3D.new()
	var body := CylinderShape3D.new()
	body.radius = 0.2
	body.height = 0.7
	shape.shape = body
	shape.position.y = 0.35
	cone.add_child(shape)
	plot.add_child(cone)
	put(cone, "works/cone", Vector3.ZERO, 0.0, 1.0, false, 120.0)
	cones.append(cone)
	cone_homes.append(cone.transform)


func stand_cones() -> void:
	for k in cones.size():
		cones[k].linear_velocity = Vector3.ZERO
		cones[k].angular_velocity = Vector3.ZERO
		cones[k].transform = cone_homes[k]
		cones[k].reset_physics_interpolation()


# Solid in its real shape, so cars pass between pillars but not through them.
func solidify(model: Node3D) -> void:
	for mesh: MeshInstance3D in model.find_children("*", "MeshInstance3D", true, false):
		mesh.set_meta(&"grip", 0.9)
		mesh.create_trimesh_collision()


func build_pump(plot: Node3D, site: Dictionary) -> void:
	pave(site, 13.5, site.depth - 1.0)
	solidify(put(plot, "places/petrol_station", Vector3(0, FLOOR, -11.0), 0.0, 1.0, false))
	board(plot, "THEERAM PETROL\nതീരം", Vector3(10.6, 3.4, -1.2), Vector2(3.6, 1.6), Color("1f6b3c"))
	posts(plot, [Vector3(9.2, 0, -1.3), Vector3(12.0, 0, -1.3)], 3.4)
	var bay: Transform3D = site.frame * Transform3D(Basis(Vector3.UP, PI * 0.5), Vector3(4.6, FLOOR + 0.02, -4.4))
	pumps.append(bay)
	Fare.make_marker(self, bay, "PETROL", Color("ffd98a"), -1.0)


func build_restaurant(plot: Node3D, site: Dictionary) -> void:
	pave(site, 14.0, 9.0)
	put(plot, "thottappally/indian_house_2_game_asset", Vector3(-5.0, 0.0, -15.0), PI, 1.25)
	board(plot, "ഹോട്ടൽ മലയോരം\nMalayoram Family Restaurant", Vector3(-5.0, 4.4, -9.6), Vector2(8.6, 1.7), Color("8c2f22"))
	put(plot, "places/market_stall", Vector3(8.0, 0.0, -13.0), 0.0, 1.0)


func build_landmark(plot: Node3D, site: Dictionary) -> void:
	pave(site, 4.0, 5.0)
	match site.id:
		"memorial":
			solidify(put(plot, "places/pavilion", Vector3(0, FLOOR, -12.0), 0.0, 1.0, false))
			board(plot, "കുമാരനാശാൻ സ്മാരകം\nKumaranasan Memorial", Vector3(-6.6, 1.7, -2.4), Vector2(5.2, 1.4), Color("7a3b1e"))
			posts(plot, [Vector3(-8.6, 0, -2.5), Vector3(-4.6, 0, -2.5)], 1.6)
		"church":
			put(plot, "places/church", Vector3(0, 0, -13.0), 0.0, 1.0)
		"mosque":
			put(plot, "places/mosque", Vector3(0, -0.02, -13.5), 0.0, 1.45)
		"temple":
			put(plot, "places/temple", Vector3(0, 0, -14.5), 0.0, 1.0)
		"fish_market":
			for k in 5:
				put(plot, "places/fish_stall", Vector3(-7.4 + k * 3.7, 0, -6.5), 0.0, 1.15)
			board(plot, "മീൻ ചന്ത\nFish Market", Vector3(0, 3.3, -9.0), Vector2(5.4, 1.4), Color("1d5f8a"))
			posts(plot, [Vector3(-2.2, 0, -9.1), Vector3(2.2, 0, -9.1)], 3.0)
