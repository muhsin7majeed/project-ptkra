extends Control

# Turntable preview and measured figures beside the menu's buttons.
const Cars := preload("res://scenes/career/cars.gd")
const Hud := preload("res://scenes/career/driving_hud.gd")

signal changed(id: String)

var selected := Cars.FIRST
var table := Node3D.new()
var title: Label = Hud.label(30, Hud.INK)
var kind: Label = Hud.label(16, Hud.SOFT)
var about: Label = Hud.label(17, Hud.INK)
var meters := {}
var stage := SubViewport.new()
var frame := SubViewportContainer.new()
# Every car stays built once shown, so changing between them is instant.
var models := {}
var waiting: Array[String] = []
var files: Array[String] = []
var asked := ""
var kept: Array[Resource] = []
var pause := 0.0


func setup(options: VBoxContainer) -> void:
	name = "Garage"
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	frame.stretch = true
	frame.mouse_filter = Control.MOUSE_FILTER_IGNORE
	frame.anchor_right = 0.58
	frame.anchor_bottom = 1.0
	add_child(frame)
	stage.own_world_3d = true
	stage.msaa_3d = Viewport.MSAA_4X
	frame.add_child(stage)
	light_stage()
	var details := VBoxContainer.new()
	details.name = "Details"
	details.add_theme_constant_override("separation", 6)
	about.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	for line: Label in [title, kind, about]:
		details.add_child(line)
	for item: Array in [["top", "Top speed"], ["sprint", "0–60 km/h"], ["stop", "Stop from 60"]]:
		details.add_child(meter(item[0], item[1]))
	var pick := HBoxContainer.new()
	pick.name = "Pick"
	pick.add_theme_constant_override("separation", 12)
	for step: Array in [["Previous", -1], ["Next", 1]]:
		var button := Button.new()
		button.name = step[0]
		button.text = "◀  Previous car" if step[1] < 0 else "Next car  ▶"
		button.custom_minimum_size.y = 44.0
		button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		button.add_theme_font_size_override("font_size", 17)
		button.pressed.connect(browse.bind(step[1]))
		pick.add_child(button)
	details.add_child(pick)
	options.add_child(details)
	options.move_child(details, 1)
	show_car(selected)
	if DisplayServer.get_name() != "headless":
		waiting.assign(Cars.LIST.keys())


func light_stage() -> void:
	var world := WorldEnvironment.new()
	world.environment = Environment.new()
	world.environment.background_mode = Environment.BG_COLOR
	world.environment.background_color = Color("1c2b2b")
	world.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	world.environment.ambient_light_color = Color("dbe8f0")
	world.environment.ambient_light_energy = 0.5
	stage.add_child(world)
	var key := DirectionalLight3D.new()
	key.rotation_degrees = Vector3(-42, 38, 0)
	key.light_energy = 0.95
	key.shadow_enabled = true
	stage.add_child(key)
	var floor := MeshInstance3D.new()
	var disc := CylinderMesh.new()
	disc.top_radius = 3.4
	disc.bottom_radius = 3.4
	disc.height = 0.08
	floor.mesh = disc
	floor.position.y = -0.04
	var paving := StandardMaterial3D.new()
	paving.albedo_color = Color("59645f")
	paving.roughness = 0.9
	floor.material_override = paving
	stage.add_child(floor)
	stage.add_child(table)
	var camera := Camera3D.new()
	camera.fov = 34.0
	stage.add_child(camera)
	camera.look_at_from_position(Vector3(0, 2.3, 9.6), Vector3(0, 0.55, 0))


func meter(key: String, text: String) -> Control:
	var row := HBoxContainer.new()
	var label: Label = Hud.label(16, Hud.SOFT)
	label.text = text
	label.custom_minimum_size.x = 128.0
	row.add_child(label)
	var bar := ProgressBar.new()
	bar.show_percentage = false
	bar.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	bar.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	bar.custom_minimum_size.y = 9.0
	bar.add_theme_stylebox_override("background", Hud.panel_style(Color("2c3a3a"), 0.0))
	bar.add_theme_stylebox_override("fill", Hud.panel_style(Color("4fa8d8"), 0.0))
	row.add_child(bar)
	var value: Label = Hud.label(16, Hud.INK)
	value.custom_minimum_size.x = 92.0
	value.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	row.add_child(value)
	meters[key] = [bar, value]
	return row


func browse(step: int) -> void:
	var ids := Cars.LIST.keys()
	show_car(ids[posmod(ids.find(selected) + step, ids.size())])


func show_car(id: String) -> void:
	selected = id
	var car: Dictionary = Cars.LIST[id]
	title.text = car.name
	kind.text = car.kind
	about.text = car.about
	fill("top", inverse_lerp(90.0, 155.0, car.top), "%d km/h" % car.top)
	fill("sprint", inverse_lerp(9.0, 5.8, car.sprint), "%.1f s" % car.sprint)
	fill("stop", inverse_lerp(19.0, 13.0, car.stop), "%.0f m" % car.stop)
	build(id)
	for other: String in models:
		models[other].visible = other == id
	models[id].scale = Vector3.ONE
	models[id].position.y = 0.0
	changed.emit(id)


func build(id: String) -> void:
	if models.has(id):
		return
	var model := (load(Cars.LIST[id].scene) as PackedScene).instantiate() as RigidBody3D
	model.freeze = true
	table.add_child(model)
	model.process_mode = Node.PROCESS_MODE_DISABLED
	models[id] = model


# Builds the other cars one at a time, each drawn once out of sight inside the
# turntable, so the first look at each is quick too.
func prepare(delta: float) -> void:
	pause -= delta
	if pause > 0.0:
		return
	pause = 0.1
	if waiting.is_empty():
		if not files.is_empty() and fetched(files[0]):
			files.pop_front()
		return
	var id: String = waiting[0]
	if not models.has(id):
		if not fetched(Cars.LIST[id].scene):
			return
		build(id)
		if id != selected:
			# Inside the turntable, where it can't be seen.
			models[id].scale = Vector3.ONE * 0.01
			models[id].position.y = -0.05
		return
	waiting.pop_front()
	models[id].scale = Vector3.ONE
	models[id].position.y = 0.0
	models[id].visible = id == selected


# Models the drive will need, read from disk while the player looks at the menu.
func queue_files(paths: Array[String]) -> void:
	files.append_array(paths)


# One file at a time, or their textures all reach the graphics card at once.
func fetched(path: String) -> bool:
	if asked != path:
		asked = path
		ResourceLoader.load_threaded_request(path)
		return false
	if ResourceLoader.load_threaded_get_status(path) == ResourceLoader.THREAD_LOAD_IN_PROGRESS:
		return false
	kept.append(ResourceLoader.load_threaded_get(path))
	return true


func fill(key: String, share: float, text: String) -> void:
	meters[key][0].value = 100.0 * clampf(share, 0.05, 1.0)
	meters[key][1].text = text


func _process(delta: float) -> void:
	if is_visible_in_tree():
		prepare(delta)
		table.rotation.y += delta * 0.45
