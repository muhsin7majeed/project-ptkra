extends Control

# Four looks for the same car page, to try and choose from. Keys 1 to 4, or the
# buttons at the top, change the look; left and right change the car.
# godot --path . res://scenes/career/samples/styles.tscn
const Cars := preload("res://scenes/career/cars.gd")
const Hud := preload("res://scenes/career/driving_hud.gd")
const Bank := preload("res://scenes/career/bank.gd")
const Builder := preload("res://scenes/vehicle/car_builder.gd")
const Kit := preload("res://scenes/world/plant_kit.gd")
const ANEK := preload("res://scenes/career/samples/fonts/Anek.ttf")
const SERIF := preload("res://scenes/career/samples/fonts/DMSerif.ttf")
const LOOKS := ["Open road", "Night garage", "Brochure", "Sunset"]

var look := 0
var index := 1
var page: Control
var stage: SubViewport
var table: Node3D
var car: Node3D
var turning := 0.3
var bar := HBoxContainer.new()


func _ready() -> void:
	set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	add_child(preload("res://scenes/career/menu_sounds.gd").new())
	bar.set_anchors_and_offsets_preset(PRESET_CENTER_TOP)
	bar.grow_horizontal = GROW_DIRECTION_BOTH
	bar.offset_top = 8.0
	bar.add_theme_constant_override("separation", 6)
	add_child(bar)
	for i in LOOKS.size():
		var tab := Button.new()
		tab.text = "%d  %s" % [i + 1, LOOKS[i]]
		tab.focus_mode = FOCUS_NONE
		tab.pressed.connect(show_look.bind(i))
		bar.add_child(tab)
	show_look(0)


func _input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo:
		if event.keycode >= KEY_1 and event.keycode <= KEY_4:
			show_look(event.keycode - KEY_1)
		elif event.keycode == KEY_RIGHT or event.keycode == KEY_LEFT:
			browse(1 if event.keycode == KEY_RIGHT else -1)
		else:
			return
		get_viewport().set_input_as_handled()


func browse(step: int) -> void:
	index = posmod(index + step, Cars.for_sale().size())
	if look == 3:
		page.choose(index)
	else:
		show_look(look)


func show_look(which: int) -> void:
	look = which
	if page != null:
		remove_child(page)
		page.queue_free()
	if look == 3:
		page = load("res://scenes/career/samples/car_page.gd").new()
		add_child(page)
		page.choose(index)
		page.offset_top = 34.0
	else:
		page = Control.new()
		page.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
		add_child(page)
		[open_road, night_garage, brochure][look].call()
	move_child(page, 0)
	for i in bar.get_child_count():
		bar.get_child(i).modulate.a = 1.0 if i == look else 0.55


# --- What the page says ----------------------------------------------------

func spec() -> Dictionary:
	return Cars.LIST[Cars.for_sale()[index]]


func facts() -> Array[Array]:
	var id: String = Cars.for_sale()[index]
	return [["Top speed", "%d" % spec().top, "km/h", inverse_lerp(90.0, 160.0, spec().top)], ["0 to 60 km/h", "%.1f" % spec().sprint, "seconds", inverse_lerp(9.0, 5.0, spec().sprint)], ["Mileage", "%.0f" % (Cars.mileage(id, 0) / 0.365), "km/l", inverse_lerp(6.0, 18.0, Cars.mileage(id, 0) / 0.365)], ["Comfort", ["Plain", "Good", "Very good", "Excellent"][clampi(int(Cars.comfort(id, 0) / 0.05), 0, 3)], "", 0.25 + Cars.comfort(id, 0) / 0.16]]


func cost() -> int:
	return Cars.price(Cars.for_sale()[index], 0)


func a_day() -> String:
	var least := Bank.least_deposit(cost())
	return "%s now, %s a day" % [Hud.rupees(least), Hud.rupees(Bank.offers(cost(), least, 600)[1].payment)]


# --- Tools -----------------------------------------------------------------

func face(source: Font, weight := 500, width := 100) -> Font:
	var result := FontVariation.new()
	result.base_font = source
	var names := TextServerManager.get_primary_interface()
	result.variation_opentype = {names.name_to_tag("wght"): weight, names.name_to_tag("wdth"): width}
	return result


func text(parent: Node, words: String, font: Font, size: int, color: Color) -> Label:
	var label := Label.new()
	label.text = words
	label.add_theme_font_override("font", font)
	label.add_theme_font_size_override("font_size", size)
	label.add_theme_color_override("font_color", color)
	parent.add_child(label)
	return label


func flat(color: Color, side := 0.0, up := 0.0, radius := 0) -> StyleBoxFlat:
	var box := StyleBoxFlat.new()
	box.bg_color = color
	box.set_corner_radius_all(radius)
	box.content_margin_left = side
	box.content_margin_right = side
	box.content_margin_top = up
	box.content_margin_bottom = up
	return box


func button(parent: Node, words: String, font: Font, size: int, color: Color, ink: Color, action := Callable()) -> Button:
	var result := Button.new()
	result.text = words
	result.add_theme_font_override("font", font)
	result.add_theme_font_size_override("font_size", size)
	for state in ["font_color", "font_hover_color", "font_pressed_color", "font_focus_color"]:
		result.add_theme_color_override(state, ink)
	for state: String in ["normal", "hover", "pressed"]:
		var tone := color.lightened(0.1) if state == "hover" and color.a > 0.0 else color
		result.add_theme_stylebox_override(state, flat(tone, 26.0, 13.0, 3))
	var ring := flat(Color.TRANSPARENT, 26.0, 13.0, 4)
	ring.set_border_width_all(2)
	ring.border_color = ink if color.a < 0.1 else color.lightened(0.45)
	ring.set_expand_margin_all(4.0)
	result.add_theme_stylebox_override("focus", ring)
	if action.is_valid():
		result.pressed.connect(action)
	parent.add_child(result)
	return result


func place(node: Control, left: float, top: float, right: float, bottom: float, x := 0.0, y := 0.0, x2 := 0.0, y2 := 0.0) -> void:
	node.anchor_left = left
	node.anchor_top = top
	node.anchor_right = right
	node.anchor_bottom = bottom
	node.offset_left = x
	node.offset_top = y
	node.offset_right = x2
	node.offset_bottom = y2


func shade(from: Vector2, to: Vector2, color: Color, end := 0.6) -> void:
	var cover := ColorRect.new()
	var fade := ShaderMaterial.new()
	fade.shader = preload("res://scenes/career/samples/fade.gdshader")
	fade.set_shader_parameter("tone", color)
	fade.set_shader_parameter("from", from)
	fade.set_shader_parameter("to", to)
	fade.set_shader_parameter("end", end)
	cover.material = fade
	cover.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	cover.mouse_filter = MOUSE_FILTER_IGNORE
	page.add_child(cover)


func begin_stage(area := Rect2(0, 0, 1, 1)) -> Environment:
	var frame := SubViewportContainer.new()
	frame.stretch = true
	place(frame, area.position.x, area.position.y, area.end.x, area.end.y)
	frame.mouse_filter = MOUSE_FILTER_IGNORE
	page.add_child(frame)
	stage = SubViewport.new()
	stage.own_world_3d = true
	stage.msaa_3d = Viewport.MSAA_4X
	frame.add_child(stage)
	table = Node3D.new()
	stage.add_child(table)
	var id: String = Cars.for_sale()[index]
	car = Builder.build({"id": id, "colour": Cars.LIST[id].colour, "plate": "KL 04|AB 1986", "registered": true})
	car.freeze = true
	car.process_mode = PROCESS_MODE_DISABLED
	table.add_child(car)
	var world := WorldEnvironment.new()
	world.environment = Environment.new()
	world.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	world.environment.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	stage.add_child(world)
	return world.environment


func lens(from: Vector3, to: Vector3, fov: float) -> void:
	var camera := Camera3D.new()
	camera.fov = fov
	camera.near = 0.1
	stage.add_child(camera)
	camera.look_at_from_position(from, to)


func slab(size: Vector3, at: Vector3, color: Color, picture: Texture2D = null, tile := 4.0, rough := 0.95) -> StandardMaterial3D:
	var part := MeshInstance3D.new()
	var box := BoxMesh.new()
	box.size = size
	part.mesh = box
	part.position = at
	var paint := StandardMaterial3D.new()
	paint.albedo_color = color
	paint.roughness = rough
	if picture != null:
		paint.albedo_texture = picture
		paint.uv1_triplanar = true
		paint.uv1_world_triplanar = true
		paint.uv1_scale = Vector3.ONE / tile
	part.material_override = paint
	stage.add_child(part)
	return paint


func plant(kind: String, at: Vector3, tall: float, turn: float) -> void:
	var mesh: ArrayMesh = Kit.mesh(kind).duplicate()
	for i in mesh.get_surface_count():
		var paint: ShaderMaterial = mesh.surface_get_material(i).duplicate()
		paint.set_shader_parameter("reach_mode", 0)
		mesh.surface_set_material(i, paint)
	var part := MeshInstance3D.new()
	part.mesh = mesh
	part.transform = Transform3D(Basis(Vector3.UP, turn).scaled(Vector3.ONE * tall), at)
	stage.add_child(part)


# --- 1. Open road: the game's own world, and as little on top as possible ---

func open_road() -> void:
	turning = 0.0
	var world := begin_stage()
	world.background_mode = Environment.BG_SKY
	world.sky = Sky.new()
	var sky := ShaderMaterial.new()
	sky.shader = preload("res://scenes/world/career_sky.gdshader")
	var way := Vector3(0.86, 0.34, 0.40).normalized()
	for pair: Array in [["horizon", Color("f2a878")], ["zenith", Color("41618f")], ["sun_direction", way], ["overcast", 0.18], ["drift", 1.3], ["daylight", 0.85], ["flash", 0.0]]:
		sky.set_shader_parameter(pair[0], pair[1])
	world.sky.sky_material = sky
	world.ambient_light_color = Color("a8b4d6")
	world.ambient_light_energy = 0.42
	world.fog_enabled = true
	world.fog_light_color = Color("f3b98a")
	world.fog_density = 0.0045
	world.fog_sun_scatter = 0.05
	var sun := DirectionalLight3D.new()
	sun.light_color = Color("ffbd7a")
	sun.light_energy = 1.05
	sun.shadow_enabled = true
	sun.directional_shadow_max_distance = 45.0
	stage.add_child(sun)
	sun.look_at_from_position(way, Vector3.ZERO)
	slab(Vector3(160, 0.1, 160), Vector3(0, -0.12, -30), Color("b9c27a"), preload("res://assets/environment/thottappally/Grass110.jpg"), 4.5)
	slab(Vector3(9.4, 0.1, 160), Vector3(0, -0.09, -30), Color("c98f63"), preload("res://assets/environment/first_pickup/gravel_road_diff_1k.jpg"), 2.4)
	slab(Vector3(7.0, 0.1, 160), Vector3(0, -0.05, -30), Color("b9b6b0"), preload("res://assets/environment/first_pickup/clean_asphalt_diff_1k.jpg"), 3.0)
	for k in 12:
		slab(Vector3(0.13, 0.01, 2.2), Vector3(0, 0.005, 6.0 - k * 6.0), Color("e8dcbf"))
	var rng := RandomNumberGenerator.new()
	rng.seed = 12
	for k in 34:
		var side := -1.0 if k % 2 == 0 else 1.0
		var far := 3.0 - k * 2.1
		plant(["palm", "shade", "tall", "palm"][k % 4], Vector3(side * rng.randf_range(8.0, 15.0), -0.1, far), rng.randf_range(8.0, 12.0), rng.randf() * TAU)
		plant(["shrub", "bush", "flowers", "broadleaf"][rng.randi() % 4], Vector3(side * rng.randf_range(5.6, 7.4), -0.1, far + rng.randf()), rng.randf_range(1.0, 1.7), rng.randf() * TAU)
	table.position = Vector3(1.75, 0, 0)
	table.rotation.y = 0.5
	lens(Vector3(0.3, 1.0, 7.4), Vector3(0.35, 1.15, 0), 40.0)
	shade(Vector2(0, 0), Vector2(1, 0), Color(0.05, 0.05, 0.09, 0.86), 0.62)
	shade(Vector2(0, 1), Vector2(0, 0), Color(0.05, 0.05, 0.08, 0.6), 0.32)
	var white := Color("fbf6ec")
	var soft := Color(white, 0.68)
	var column := VBoxContainer.new()
	place(column, 0, 0, 0, 1, 64, 120, 520, -40)
	column.add_theme_constant_override("separation", 0)
	page.add_child(column)
	text(column, spec().maker.to_upper(), face(ANEK, 600, 75), 26, Color("ffc46b"))
	text(column, spec().name, face(ANEK, 700, 75), 118, white).add_theme_constant_override("line_spacing", 0)
	var about := text(column, spec().about, face(ANEK, 400), 24, soft)
	about.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	about.custom_minimum_size.x = 400.0
	space(column, 22)
	for fact in facts():
		var row := HBoxContainer.new()
		row.custom_minimum_size = Vector2(400, 40)
		column.add_child(row)
		text(row, fact[0], face(ANEK, 400), 22, soft).size_flags_horizontal = SIZE_EXPAND_FILL
		text(row, "%s %s" % [fact[1], fact[2]], face(ANEK, 600), 24, white)
		var line := ColorRect.new()
		line.color = Color(white, 0.16)
		line.custom_minimum_size.y = 1.0
		column.add_child(line)
	space(column, 20)
	text(column, Hud.rupees(cost()), face(ANEK, 700, 85), 46, white)
	text(column, "or " + a_day(), face(ANEK, 400), 21, soft)
	var foot := HBoxContainer.new()
	place(foot, 1, 1, 1, 1, -520, -92, -56, -34)
	foot.alignment = BoxContainer.ALIGNMENT_END
	foot.add_theme_constant_override("separation", 14)
	page.add_child(foot)
	button(foot, "‹", face(ANEK, 500), 28, Color(0, 0, 0, 0.35), white, browse.bind(-1))
	button(foot, "›", face(ANEK, 500), 28, Color(0, 0, 0, 0.35), white, browse.bind(1))
	button(foot, "Test drive", face(ANEK, 600), 24, Color(0, 0, 0, 0.35), white)
	button(foot, "Choose", face(ANEK, 700), 24, Color("ffc046"), Color("1d1a14")).grab_focus()


func space(parent: Node, tall: float) -> void:
	var gap := Control.new()
	gap.custom_minimum_size.y = tall
	parent.add_child(gap)


# --- 2. Night garage: one warm lamp, dark walls and dials -------------------

func night_garage() -> void:
	turning = 0.12
	var world := begin_stage()
	world.background_mode = Environment.BG_COLOR
	world.background_color = Color("08090b")
	world.ambient_light_color = Color("5b6c8c")
	world.ambient_light_energy = 0.62
	slab(Vector3(40, 0.1, 40), Vector3(0, -0.05, 0), Color("6b6660"), preload("res://assets/environment/first_pickup/concrete_floor_02_diff_1k.jpg"), 3.0, 0.42)
	slab(Vector3(40, 9, 0.3), Vector3(0, 4.5, -5.4), Color("4c5450"), preload("res://assets/environment/first_pickup/concrete_floor_02_diff_1k.jpg"), 4.0)
	# A tube of warm light over the car, and its glow on wall and floor.
	var tube := slab(Vector3(2.4, 0.05, 0.1), Vector3(2.6, 2.75, -3.2), Color("ffdba0"))
	tube.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	for place_: Array in [[Vector3(0.6, 4.6, 1.2), Vector3(0.6, 0, 0), 15.0, 56.0, true], [Vector3(-3.6, 3.2, 3.4), Vector3(0, 0.5, 0), 7.0, 46.0, false], [Vector3(4.5, 3.0, -3.2), Vector3(2.4, 1.6, -5.3), 11.0, 66.0, false]]:
		var lamp := SpotLight3D.new()
		lamp.light_color = Color("ffb964")
		lamp.light_energy = place_[2]
		lamp.spot_angle = place_[3]
		lamp.spot_range = 13.0
		lamp.shadow_enabled = place_[4]
		stage.add_child(lamp)
		lamp.look_at_from_position(place_[0], place_[1], Vector3.FORWARD)
	table.rotation.y = 0.65
	lens(Vector3(0.6, 1.2, 8.2), Vector3(0.45, 0.72, 0), 36.0)
	shade(Vector2(0, 1), Vector2(0, 0), Color(0.02, 0.02, 0.03, 0.92), 0.5)
	var amber := Color("ffb454")
	var white := Color("efe9dd")
	var soft := Color("9b968c")
	var top := VBoxContainer.new()
	place(top, 0, 0, 0, 0, 60, 74, 700, 260)
	top.add_theme_constant_override("separation", -14)
	page.add_child(top)
	text(top, "%s  %s" % [spec().maker, spec().name], face(ANEK, 300, 100), 62, white)
	text(top, spec().kind, face(ANEK, 400), 24, amber)
	var row := HBoxContainer.new()
	place(row, 0, 1, 0, 1, 52, -196, 760, -36)
	row.add_theme_constant_override("separation", 30)
	page.add_child(row)
	for fact in facts():
		var dial := Control.new()
		dial.custom_minimum_size = Vector2(142, 150)
		dial.draw.connect(draw_dial.bind(dial, clampf(fact[3], 0.06, 1.0), amber, white))
		row.add_child(dial)
		var value := text(dial, fact[1], face(ANEK, 600, 85), 34 if fact[2] else 22, white)
		value.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		place(value, 0, 0, 1, 0, 0, 32 if fact[2] else 42, 0, 80)
		var unit := text(dial, fact[2], face(ANEK, 400), 16, soft)
		unit.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		place(unit, 0, 0, 1, 0, 0, 70, 0, 96)
		var name_ := text(dial, fact[0], face(ANEK, 400), 19, soft)
		name_.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		place(name_, 0, 0, 1, 0, 0, 122, 0, 150)
	var deal := VBoxContainer.new()
	place(deal, 1, 1, 1, 1, -480, -206, -56, -36)
	deal.alignment = BoxContainer.ALIGNMENT_END
	deal.add_theme_constant_override("separation", 2)
	page.add_child(deal)
	text(deal, Hud.rupees(cost()), face(ANEK, 500, 90), 44, white).horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	text(deal, a_day(), face(ANEK, 400), 21, soft).horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	var foot := HBoxContainer.new()
	foot.alignment = BoxContainer.ALIGNMENT_END
	foot.add_theme_constant_override("separation", 12)
	deal.add_child(foot)
	button(foot, "‹", face(ANEK, 500), 26, Color("ffffff12"), white, browse.bind(-1))
	button(foot, "›", face(ANEK, 500), 26, Color("ffffff12"), white, browse.bind(1))
	button(foot, "Test drive", face(ANEK, 500), 23, Color("ffffff12"), white)
	button(foot, "Choose", face(ANEK, 600), 23, amber, Color("1a140a")).grab_focus()


func draw_dial(dial: Control, share: float, amber: Color, white: Color) -> void:
	var middle := Vector2(71, 62)
	dial.draw_arc(middle, 56, deg_to_rad(140), deg_to_rad(400), 48, Color(white, 0.14), 3.0, true)
	dial.draw_arc(middle, 56, deg_to_rad(140), deg_to_rad(140 + 260 * share), 48, amber, 4.0, true)
	for k in 11:
		var way := Vector2.from_angle(deg_to_rad(140 + 26 * k))
		dial.draw_line(middle + way * 47, middle + way * (51 if k % 5 else 43), Color(white, 0.5), 1.5, true)


# --- 3. Brochure: a printed page from the dealer's counter ------------------

func brochure() -> void:
	turning = 0.0
	var paper := ColorRect.new()
	paper.color = Color("efe6d2")
	paper.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	page.add_child(paper)
	var red := Color("b5382a")
	var ink := Color("2a2521")
	var soft := Color("6f665b")
	var world := begin_stage(Rect2(0.045, 0.10, 0.56, 0.62))
	world.background_mode = Environment.BG_COLOR
	world.background_color = Color("c9973f")
	world.ambient_light_color = Color("fff0d8")
	world.ambient_light_energy = 0.42
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-46, 34, 0)
	sun.light_energy = 0.55
	sun.shadow_enabled = true
	stage.add_child(sun)
	slab(Vector3(60, 0.1, 60), Vector3(0, -0.05, 0), Color("8a6a35"))
	slab(Vector3(60, 0.012, 1.5), Vector3(0, 0.002, -2.4), Color("b5382a"))
	slab(Vector3(60, 0.012, 0.5), Vector3(0, 0.002, -3.8), Color("efe6d2"))
	table.rotation.y = 0.72
	lens(Vector3(0, 1.6, 9.0), Vector3(0, 0.72, 0), 25.0)
	# Print dots and a little wear over the photograph and the paper.
	var print_ := ColorRect.new()
	var dots := ShaderMaterial.new()
	dots.shader = preload("res://scenes/career/samples/print.gdshader")
	print_.material = dots
	print_.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	print_.mouse_filter = MOUSE_FILTER_IGNORE
	page.add_child(print_)
	var head := VBoxContainer.new()
	place(head, 0.045, 0.72, 0.60, 1.0, 0, 12, 0, 0)
	head.add_theme_constant_override("separation", -10)
	page.add_child(head)
	text(head, "The %s %s." % [spec().maker, spec().name], face(SERIF), 70, ink)
	var about := text(head, spec().about, face(ANEK, 400), 25, soft)
	about.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	var side := VBoxContainer.new()
	place(side, 0.645, 0.10, 0.955, 0.95)
	side.add_theme_constant_override("separation", 4)
	page.add_child(side)
	var stamp := HBoxContainer.new()
	side.add_child(stamp)
	text(stamp, "Coast Road Motors", face(SERIF), 27, red).size_flags_horizontal = SIZE_EXPAND_FILL
	text(stamp, "Page %d of %d" % [index + 1, Cars.for_sale().size()], face(ANEK, 400), 19, soft)
	rule(side, red, 3)
	space(side, 8)
	text(side, spec().kind, face(ANEK, 600), 24, ink)
	for fact in facts():
		var row := HBoxContainer.new()
		row.custom_minimum_size.y = 44.0
		side.add_child(row)
		text(row, fact[0], face(ANEK, 400), 22, soft).size_flags_horizontal = SIZE_EXPAND_FILL
		text(row, "%s %s" % [fact[1], fact[2]], face(ANEK, 600), 23, ink)
		rule(side, Color(ink, 0.22), 1)
	space(side, 14)
	text(side, "On the road", face(ANEK, 400), 21, soft)
	var price := text(side, Hud.rupees(cost()), face(SERIF), 54, red)
	price.add_theme_font_override("font", face(ANEK, 700, 85))
	text(side, "Or on loan: " + a_day(), face(ANEK, 400), 20, soft)
	var gap := Control.new()
	gap.size_flags_vertical = SIZE_EXPAND_FILL
	side.add_child(gap)
	var foot := HBoxContainer.new()
	foot.add_theme_constant_override("separation", 12)
	side.add_child(foot)
	var drive := button(foot, "Test drive", face(ANEK, 600), 23, Color("e3d7bd"), ink)
	drive.size_flags_horizontal = SIZE_EXPAND_FILL
	var pick := button(foot, "Choose", face(ANEK, 700), 23, red, Color("fbf3e2"))
	pick.size_flags_horizontal = SIZE_EXPAND_FILL
	pick.grab_focus()
	var turn := HBoxContainer.new()
	side.add_child(turn)
	button(turn, "‹ Last page", face(ANEK, 500), 20, Color.TRANSPARENT, soft, browse.bind(-1))
	var push := Control.new()
	push.size_flags_horizontal = SIZE_EXPAND_FILL
	turn.add_child(push)
	button(turn, "Next page ›", face(ANEK, 500), 20, Color.TRANSPARENT, soft, browse.bind(1))


func rule(parent: Node, color: Color, thick: float) -> void:
	var line := ColorRect.new()
	line.color = color
	line.custom_minimum_size.y = thick
	parent.add_child(line)


func _process(delta: float) -> void:
	if look != 3 and is_instance_valid(table):
		table.rotation.y += delta * turning
