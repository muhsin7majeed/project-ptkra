extends Control

# A sample of the new look, to approve before the other screens follow. It shows
# real cars and prices but buys nothing. Run it with:
# godot --path . res://scenes/career/samples/car_page.tscn
const Style := preload("res://scenes/career/style.gd")
const Cars := preload("res://scenes/career/cars.gd")
const Hud := preload("res://scenes/career/driving_hud.gd")
const Builder := preload("res://scenes/vehicle/car_builder.gd")
const Bank := preload("res://scenes/career/bank.gd")
const Kit := preload("res://scenes/world/plant_kit.gd")
const STEPS := ["Car", "Style", "Payment"]

var index := 0
var stage := SubViewport.new()
var table := Node3D.new()
var models := {}
var maker := Style.text("", 24, Style.CORAL, 700)
var title := Style.text("", 64, Style.NIGHT, 800)
var about := Style.text("", 23, Style.INK, 500)
var price := Style.text("", 44, Style.NIGHT, 800)
var daily := Style.text("", 21, Style.QUIET, 500)
var facts := {}
var tiles: Array[Button] = []
var next := Button.new()


func _ready() -> void:
	set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	add_child(preload("res://scenes/career/menu_sounds.gd").new())
	build_scene()
	build_top()
	build_facts()
	build_tiles()
	choose(1)
	tiles[1].grab_focus()


# --- The coast at sunset, with the car on a round stand --------------------

func build_scene() -> void:
	var frame := SubViewportContainer.new()
	frame.stretch = true
	frame.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	frame.mouse_filter = MOUSE_FILTER_IGNORE
	add_child(frame)
	stage.own_world_3d = true
	stage.msaa_3d = Viewport.MSAA_4X
	frame.add_child(stage)
	var world := WorldEnvironment.new()
	world.environment = Environment.new()
	world.environment.background_mode = Environment.BG_SKY
	world.environment.sky = Sky.new()
	var paint := ShaderMaterial.new()
	paint.shader = preload("res://scenes/career/samples/sunset.gdshader")
	world.environment.sky.sky_material = paint
	world.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	world.environment.ambient_light_color = Color("ffd9b8")
	world.environment.ambient_light_energy = 0.5
	stage.add_child(world)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-34, 40, 0)
	sun.light_color = Color("ffdfae")
	sun.light_energy = 0.62
	sun.shadow_enabled = true
	sun.directional_shadow_max_distance = 40.0
	stage.add_child(sun)
	add_floor(60.0, -0.3, Color("358d89"), Vector3(0, 0, -34))
	add_floor(13.0, -0.12, Color("dcae80"), Vector3(-2, 0, -2))
	add_floor(3.7, 0.0, Color("fff4dc"), Vector3.ZERO)
	add_floor(3.4, 0.012, Color("f2735c"), Vector3.ZERO)
	for place: Array in [[Vector3(-7.4, -0.1, -5.5), 7.2, 0.4], [Vector3(-5.2, -0.1, -8.0), 5.6, 2.1], [Vector3(7.8, -0.1, -7.5), 6.6, 4.0]]:
		var palm := MeshInstance3D.new()
		palm.mesh = near_palm()
		palm.transform = Transform3D(Basis(Vector3.UP, place[2]).scaled(Vector3.ONE * place[1]), place[0])
		stage.add_child(palm)
	stage.add_child(table)
	var camera := Camera3D.new()
	camera.fov = 30.0
	stage.add_child(camera)
	# The car stands left of the middle, clear of the facts on the right.
	camera.look_at_from_position(Vector3(1.5, 2.0, 12.4), Vector3(1.5, 0.95, 0))


func near_palm() -> Mesh:
	var mesh: ArrayMesh = Kit.mesh("palm").duplicate()
	for i in mesh.get_surface_count():
		var look: ShaderMaterial = mesh.surface_get_material(i).duplicate()
		look.set_shader_parameter("reach_mode", 0)
		mesh.surface_set_material(i, look)
	return mesh


func add_floor(radius: float, y: float, color: Color, at: Vector3) -> void:
	var part := MeshInstance3D.new()
	var disc := CylinderMesh.new()
	disc.top_radius = radius
	disc.bottom_radius = radius
	disc.height = 0.12
	disc.radial_segments = 96
	part.mesh = disc
	part.position = at + Vector3.UP * (y - 0.06)
	var look := StandardMaterial3D.new()
	look.albedo_color = color
	look.roughness = 0.9
	part.material_override = look
	stage.add_child(part)


# --- Around it -------------------------------------------------------------

func build_top() -> void:
	var bar := HBoxContainer.new()
	bar.set_anchors_and_offsets_preset(PRESET_TOP_WIDE)
	bar.offset_left = 34.0
	bar.offset_right = -34.0
	bar.offset_top = 24.0
	bar.add_theme_constant_override("separation", 12)
	add_child(bar)
	var back := Button.new()
	back.text = "Back"
	back.icon = load(Style.ICONS % "caret-left-bold")
	Style.dress(back, Style.CREAM, Style.NIGHT, 22, 56.0)
	bar.add_child(back)
	var gap := Control.new()
	gap.size_flags_horizontal = SIZE_EXPAND_FILL
	bar.add_child(gap)
	for i in STEPS.size():
		var chip := PanelContainer.new()
		chip.add_theme_stylebox_override("panel", Style.card(Style.NIGHT if i == 0 else Color(Style.CREAM, 0.72), 28, 8.0))
		(chip.get_theme_stylebox("panel") as StyleBoxFlat).content_margin_left = 20.0
		(chip.get_theme_stylebox("panel") as StyleBoxFlat).content_margin_right = 20.0
		chip.add_child(Style.text("%d  %s" % [i + 1, STEPS[i]], 22, Style.CREAM if i == 0 else Style.QUIET, 700))
		bar.add_child(chip)
	var other := Control.new()
	other.size_flags_horizontal = SIZE_EXPAND_FILL
	bar.add_child(other)
	var purse := PanelContainer.new()
	purse.add_theme_stylebox_override("panel", Style.card(Style.CREAM, 28, 8.0))
	(purse.get_theme_stylebox("panel") as StyleBoxFlat).content_margin_left = 18.0
	(purse.get_theme_stylebox("panel") as StyleBoxFlat).content_margin_right = 22.0
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 10)
	row.add_child(Style.icon("wallet-fill", 28, Style.CORAL))
	row.add_child(Style.text("₹75,000", 25, Style.NIGHT, 700))
	purse.add_child(row)
	bar.add_child(purse)


func build_facts() -> void:
	var board := PanelContainer.new()
	board.add_theme_stylebox_override("panel", Style.card(Style.CREAM, 30, 28.0))
	board.anchor_left = 1.0
	board.anchor_right = 1.0
	board.offset_left = -470.0
	board.offset_right = -34.0
	board.offset_top = 100.0
	add_child(board)
	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation", 2)
	board.add_child(column)
	column.add_child(maker)
	column.add_child(title)
	title.custom_minimum_size.y = 74.0
	title.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	about.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	about.custom_minimum_size = Vector2(380, 74)
	column.add_child(about)
	var grid := GridContainer.new()
	grid.columns = 2
	grid.add_theme_constant_override("h_separation", 14)
	grid.add_theme_constant_override("v_separation", 10)
	column.add_child(grid)
	for item: Array in [["top", "gauge-fill", "Top speed"], ["sprint", "timer-fill", "0 to 60"], ["mileage", "gas-pump-fill", "Mileage"], ["comfort", "armchair-fill", "Comfort"]]:
		var row := HBoxContainer.new()
		row.custom_minimum_size.x = 180.0
		row.add_theme_constant_override("separation", 10)
		row.add_child(Style.icon(item[1], 34, Style.SEA))
		var words := VBoxContainer.new()
		words.add_theme_constant_override("separation", -4)
		var value := Style.text("", 24, Style.NIGHT, 700)
		words.add_child(value)
		words.add_child(Style.text(item[2], 17, Style.QUIET, 500))
		row.add_child(words)
		grid.add_child(row)
		facts[item[0]] = value
	column.add_child(price)
	column.add_child(daily)
	var space := Control.new()
	space.custom_minimum_size.y = 10.0
	column.add_child(space)
	var buttons := HBoxContainer.new()
	buttons.add_theme_constant_override("separation", 12)
	column.add_child(buttons)
	var test := Button.new()
	test.text = "Test"
	test.icon = load(Style.ICONS % "steering-wheel-fill")
	Style.dress(test, Style.SEA, Style.CREAM, 24)
	buttons.add_child(test)
	next.text = "Choose"
	next.icon = load(Style.ICONS % "arrow-right-bold")
	next.icon_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	next.size_flags_horizontal = SIZE_EXPAND_FILL
	Style.dress(next, Style.TAXI, Style.INK, 28)
	buttons.add_child(next)


func build_tiles() -> void:
	var strip := HBoxContainer.new()
	strip.add_theme_constant_override("separation", 14)
	strip.anchor_top = 1.0
	strip.anchor_bottom = 1.0
	strip.offset_left = 34.0
	strip.offset_top = -150.0
	strip.offset_bottom = -30.0
	add_child(strip)
	for i in Cars.for_sale().size():
		var id: String = Cars.for_sale()[i]
		var tile := Button.new()
		tile.custom_minimum_size = Vector2(140, 120)
		tile.pressed.connect(choose.bind(i))
		tile.focus_entered.connect(choose.bind(i))
		var column := VBoxContainer.new()
		column.set_anchors_and_offsets_preset(PRESET_FULL_RECT, PRESET_MODE_MINSIZE, 6)
		column.mouse_filter = MOUSE_FILTER_IGNORE
		column.add_theme_constant_override("separation", -2)
		tile.add_child(column)
		var picture := TextureRect.new()
		picture.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		picture.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		picture.size_flags_vertical = SIZE_EXPAND_FILL
		picture.mouse_filter = MOUSE_FILTER_IGNORE
		column.add_child(picture)
		var name_line := Style.text(Cars.LIST[id].name, 21, Style.NIGHT, 700)
		name_line.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		column.add_child(name_line)
		strip.add_child(tile)
		tiles.append(tile)
		photograph(id, picture)


# A small picture of each car, taken once.
func photograph(id: String, picture: TextureRect) -> void:
	var room := SubViewport.new()
	room.size = Vector2i(300, 190)
	room.own_world_3d = true
	room.transparent_bg = true
	room.msaa_3d = Viewport.MSAA_4X
	room.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	add_child(room)
	var light := DirectionalLight3D.new()
	light.rotation_degrees = Vector3(-40, 35, 0)
	room.add_child(light)
	var world := WorldEnvironment.new()
	world.environment = Environment.new()
	world.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	world.environment.ambient_light_color = Color.WHITE
	world.environment.ambient_light_energy = 0.7
	room.add_child(world)
	var car := make(id)
	car.rotation.y = 0.75
	room.add_child(car)
	var camera := Camera3D.new()
	camera.fov = 15.5
	room.add_child(camera)
	camera.look_at_from_position(Vector3(0, 2.4, 15.0), Vector3(0, 0.74, 0))
	for i in 3:
		await RenderingServer.frame_post_draw
	picture.texture = ImageTexture.create_from_image(room.get_texture().get_image())
	room.queue_free()


func make(id: String) -> Node3D:
	var car := Builder.build({"id": id, "colour": Cars.LIST[id].colour, "plate": "", "registered": false})
	car.freeze = true
	car.process_mode = PROCESS_MODE_DISABLED
	return car


func choose(which: int) -> void:
	index = which
	var id: String = Cars.for_sale()[index]
	var spec: Dictionary = Cars.LIST[id]
	maker.text = "%s  ·  %s" % [spec.maker, spec.kind]
	title.text = spec.name
	about.text = spec.about
	facts.top.text = "%d km/h" % spec.top
	facts.sprint.text = "%.1f seconds" % spec.sprint
	facts.mileage.text = "%.0f km/l" % (Cars.mileage(id, 0) / 0.365)
	facts.comfort.text = ["Plain", "Good", "Very good", "Excellent"][clampi(int(Cars.comfort(id, 0) / 0.05), 0, 3)]
	var cost := Cars.price(id, 0)
	price.text = Hud.rupees(cost)
	var terms := Bank.offers(cost, Bank.least_deposit(cost), 600)
	daily.text = "or %s now and %s a day" % [Hud.rupees(Bank.least_deposit(cost)), Hud.rupees(terms[1].payment)]
	if not models.has(id):
		models[id] = make(id)
		table.add_child(models[id])
	for each: String in models:
		models[each].visible = each == id
	for i in tiles.size():
		for state in ["normal", "hover", "pressed"]:
			var box := Style.card(Style.TAXI if i == index else Color(Style.CREAM, 0.86), 22, 0.0)
			box.border_width_bottom = 6
			box.border_color = (Style.TAXI if i == index else Style.CREAM).darkened(0.22)
			tiles[i].add_theme_stylebox_override(state, box)
		var ring := Style.card(Color.TRANSPARENT, 25, 0.0)
		tiles[i].add_theme_stylebox_override("focus", ring)


func _process(delta: float) -> void:
	table.rotation.y += delta * 0.35
