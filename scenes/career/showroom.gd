extends Control

# The turntable. In the showroom it sells new cars; as a garage it shows the
# player's own. Both keep every car built, so changing between them is instant.
signal test_requested(choice: Dictionary)
signal bought(choice: Dictionary, deposit: int, offer: Dictionary)
signal chosen(index: int)
signal left

const Cars := preload("res://scenes/career/cars.gd")
const Bank := preload("res://scenes/career/bank.gd")
const Builder := preload("res://scenes/vehicle/car_builder.gd")
const Hud := preload("res://scenes/career/driving_hud.gd")
const Page := preload("res://scenes/career/settings_screen.gd")
const DEPOSIT_STEP := 5000

var profile: RefCounted
var selling := true # False shows the player's own cars.
var index := 0
var back_from_test := false
var version := 0
var paint := ""
var wanted := 60000 # What the player chose to put down.
var deposit := 0 # The same, within what this car allows.
var offer := 1
var models := {}
var table := Node3D.new()
var stage := SubViewport.new()
var frame := SubViewportContainer.new()
var heading: Label = Hud.label(15, Hud.GOLD)
var title: Label = Hud.label(28, Hud.INK)
var about: Label = Hud.label(16, Hud.INK)
var message: Label = Hud.label(15, Hud.SOFT)
var price: Label = Hud.label(16, Hud.INK)
var meters := {}
var version_row := HBoxContainer.new()
var paint_row := HBoxContainer.new()
var money_box := VBoxContainer.new()
var deposit_label: Label = Hud.label(17, Hud.INK)
var deposit_bar := HSlider.new()
var offer_row := HBoxContainer.new()
var main := Button.new()
var test := Button.new()
var sell := Button.new()
var leave := Button.new()
var previous := Button.new()
var next := Button.new()
var sure := ConfirmationDialog.new()
var waiting: Array[String] = []
var files: Array[String] = []
var asked := ""
var kept: Array[Resource] = []
var pause := 0.0


func _ready() -> void:
	name = "Showroom"
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var back := ColorRect.new()
	back.color = Color("131d1d")
	back.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(back)
	frame.stretch = true
	frame.mouse_filter = Control.MOUSE_FILTER_IGNORE
	frame.anchor_right = 0.58
	frame.anchor_bottom = 1.0
	add_child(frame)
	stage.own_world_3d = true
	stage.msaa_3d = Viewport.MSAA_4X
	frame.add_child(stage)
	light_stage()
	var column := VBoxContainer.new()
	column.anchor_left = 0.6
	column.anchor_right = 0.97
	column.anchor_top = 0.5
	column.anchor_bottom = 0.5
	column.grow_vertical = Control.GROW_DIRECTION_BOTH
	column.add_theme_constant_override("separation", 6)
	add_child(column)
	for line: Label in [heading, title, about]:
		column.add_child(line)
	about.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	message.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	price.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	for item: Array in [["top", "Top speed"], ["sprint", "0–60 km/h"], ["mileage", "Mileage"], ["comfort", "Comfort"]]:
		column.add_child(meter(item[0], item[1]))
	var steps := HBoxContainer.new()
	steps.add_theme_constant_override("separation", 10)
	for pair: Array in [[previous, "◀  Previous", -1], [next, "Next  ▶", 1]]:
		small(pair[0], pair[1], browse.bind(pair[2]))
		steps.add_child(pair[0])
	column.add_child(steps)
	version_row.add_theme_constant_override("separation", 8)
	paint_row.add_theme_constant_override("separation", 8)
	column.add_child(version_row)
	column.add_child(paint_row)
	column.add_child(price)
	money_box.add_theme_constant_override("separation", 6)
	column.add_child(money_box)
	money_box.add_child(deposit_label)
	deposit_bar.step = DEPOSIT_STEP
	deposit_bar.custom_minimum_size.y = 26.0
	deposit_bar.value_changed.connect(set_deposit)
	money_box.add_child(deposit_bar)
	offer_row.add_theme_constant_override("separation", 8)
	money_box.add_child(offer_row)
	column.add_child(message)
	Page.button(column, main, "", act)
	var others := HBoxContainer.new()
	others.add_theme_constant_override("separation", 10)
	column.add_child(others)
	Page.button(others, test, "Free test drive", func() -> void: test_requested.emit(choice()))
	Page.button(others, sell, "Sell this car", ask_sell)
	Page.button(others, leave, "Leave", left.emit)
	for item: Button in [test, sell, leave]:
		item.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	sure.confirmed.connect(sell_now)
	add_child(sure)
	hide()


func light_stage() -> void:
	var world := WorldEnvironment.new()
	world.environment = Environment.new()
	world.environment.background_mode = Environment.BG_COLOR
	world.environment.background_color = Color("1c2b2b")
	world.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	world.environment.ambient_light_color = Color("dbe8f0")
	world.environment.ambient_light_energy = 0.55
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
	camera.fov = 36.0
	stage.add_child(camera)
	camera.look_at_from_position(Vector3(0, 2.3, 10.2), Vector3(0, 0.6, 0))


func small(button: Button, text: String, action: Callable) -> void:
	button.text = text
	button.custom_minimum_size.y = 40.0
	button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	button.add_theme_font_size_override("font_size", 16)
	button.pressed.connect(action)


func meter(key: String, text: String) -> Control:
	var row := HBoxContainer.new()
	var label: Label = Hud.label(16, Hud.SOFT)
	label.text = text
	label.custom_minimum_size.x = 118.0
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
	value.custom_minimum_size.x = 104.0
	value.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	row.add_child(value)
	meters[key] = [bar, value]
	return row


func fill(key: String, share: float, text: String) -> void:
	meters[key][0].value = 100.0 * clampf(share, 0.05, 1.0)
	meters[key][1].text = text


func open(owner_profile: RefCounted, to_sell: bool) -> void:
	profile = owner_profile
	selling = to_sell
	# After a test drive, the same car is still on the turntable.
	if not back_from_test:
		index = 0 if selling else profile.active
		version = 0
		paint = ""
	back_from_test = false
	show()
	refresh()
	(main if not main.disabled else next).grab_focus()


# What is on the turntable now.
func choice() -> Dictionary:
	if not selling:
		return profile.cars[index]
	var id: String = Cars.for_sale()[index]
	return {"id": id, "version": version, "colour": paint if paint else Cars.LIST[id].colour, "plate": "", "registered": false}


func browse(step: int) -> void:
	index = posmod(index + step, Cars.for_sale().size() if selling else profile.cars.size())
	paint = ""
	refresh()


func refresh() -> void:
	var now := choice()
	var id: String = now.id
	var spec: Dictionary = Cars.LIST[id]
	var extras: Dictionary = Cars.VERSIONS[now.version]
	heading.text = "%s  ·  CREDIT SCORE %d, %s" % ["COAST ROAD MOTORS" if selling else "YOUR CARS", profile.score, Bank.words(profile.score).to_upper()]
	title.text = Cars.full_name(id, now.version)
	about.text = "%s. %s %s" % [spec.kind, spec.about, extras.about if now.version > 0 else ""]
	fill("top", inverse_lerp(95.0, 170.0, spec.top * lerpf(1.0, extras.torque, 0.4)), "%d km/h" % (spec.top * lerpf(1.0, extras.torque, 0.4)))
	fill("sprint", inverse_lerp(9.0, 4.6, spec.sprint / extras.torque), "%.1f s" % (spec.sprint / extras.torque))
	# Shown at real scale, which the map isn't.
	var real := Cars.mileage(id, now.version) / 0.365
	fill("mileage", inverse_lerp(7.0, 19.0, real), "%.0f km/l" % real)
	fill("comfort", Cars.comfort(id, now.version) / 0.18, ["Plain", "Good", "Very good", "Excellent"][clampi(int(Cars.comfort(id, now.version) / 0.05), 0, 3)])
	show_model(now)
	for old in version_row.get_children() + paint_row.get_children() + offer_row.get_children():
		old.get_parent().remove_child(old)
		old.queue_free()
	version_row.visible = selling
	paint_row.visible = selling
	money_box.visible = selling
	test.visible = selling
	sell.visible = not selling
	if selling:
		offer_terms(id)
	else:
		show_owned()


func offer_terms(id: String) -> void:
	for i in Cars.VERSIONS.size():
		var pick := Button.new()
		small(pick, Cars.VERSIONS[i].name, set_version.bind(i))
		pick.disabled = i == version
		version_row.add_child(pick)
	for tone: String in Cars.COLOURS:
		var dot := Button.new()
		dot.tooltip_text = tone.capitalize()
		dot.custom_minimum_size = Vector2(34, 30)
		for state in ["normal", "hover", "pressed"]:
			var look: StyleBoxFlat = Hud.panel_style(Cars.COLOURS[tone], 2.0)
			look.set_border_width_all(3 if choice().colour == tone else 0)
			look.border_color = Hud.GOLD
			dot.add_theme_stylebox_override(state, look)
		dot.pressed.connect(set_paint.bind(tone))
		paint_row.add_child(dot)
	var cost := Cars.price(id, version)
	price.text = "%s on the road: %s for the car, %s for registration, taxi permit and insurance" % [Hud.rupees(cost), Hud.rupees(cost - Cars.REGISTRATION), Hud.rupees(Cars.REGISTRATION)]
	var least := Bank.least_deposit(cost)
	deposit_bar.set_block_signals(true)
	deposit_bar.min_value = ceili(float(least) / DEPOSIT_STEP) * DEPOSIT_STEP
	deposit_bar.max_value = maxi(int(deposit_bar.min_value), mini(profile.balance / DEPOSIT_STEP * DEPOSIT_STEP, cost))
	deposit = clampi(wanted, int(deposit_bar.min_value), int(deposit_bar.max_value))
	deposit_bar.value = deposit
	deposit_bar.set_block_signals(false)
	if cost - deposit < DEPOSIT_STEP and profile.balance >= cost:
		deposit = cost
	deposit_label.text = "You pay now  %s   of your %s" % [Hud.rupees(deposit), Hud.rupees(profile.balance)]
	var terms := Bank.offers(cost, deposit, profile.score)
	for i in terms.size():
		var pick := Button.new()
		small(pick, "%s a day\n%d days  ·  %.1f%%" % [Hud.rupees(terms[i].payment), terms[i].days, terms[i].rate * 100.0], set_offer.bind(i))
		pick.custom_minimum_size = Vector2(0, 50)
		pick.add_theme_font_size_override("font_size", 14)
		pick.disabled = i == offer
		offer_row.add_child(pick)
	offer_row.visible = cost > deposit
	var refusal := Bank.refusal(profile, cost, deposit)
	if "%s" in refusal:
		refusal = refusal % Hud.rupees(Bank.available(profile))
	main.disabled = refusal != ""
	main.text = "Buy for %s" % Hud.rupees(cost) if cost <= deposit else "Sign: %s now, then %s a day" % [Hud.rupees(deposit), Hud.rupees(terms[offer].payment)]
	message.text = refusal if refusal else "A steady day’s work brings in about ₹12,000. Missing a payment adds a small fee. The bank never takes the car."


func show_owned() -> void:
	var now: Dictionary = profile.cars[index]
	var loan: Dictionary = profile.loan_for(now.plate)
	price.text = "%s  ·  %s km  ·  worth %s" % [now.plate.replace("|", " ") if now.registered else "Not registered yet", Hud.rupees(int(now.km)).trim_prefix("₹"), Hud.rupees(profile.worth(index))]
	message.text = "Loan: %s left, %s a day." % [Hud.rupees(loan.left), Hud.rupees(loan.payment)] if not loan.is_empty() else "No loan on this car."
	main.disabled = false
	main.text = "Drive this car"
	sell.disabled = profile.cars.size() < 2 or profile.worth(index) < loan.get("left", 0) or Cars.LIST[now.id].has("story")
	if profile.cars.size() < 2:
		message.text += " You can sell it once you have another."
	elif sell.disabled and not loan.is_empty():
		message.text += " It is worth less than its loan, so it can’t be sold yet."


func set_version(i: int) -> void:
	version = i
	refresh()


func set_paint(tone: String) -> void:
	paint = tone
	refresh()


func set_offer(i: int) -> void:
	offer = i
	refresh()


func set_deposit(value: float) -> void:
	wanted = int(value)
	refresh()


func act() -> void:
	if not selling:
		chosen.emit(index)
		return
	var cost := Cars.price(choice().id, version)
	bought.emit(choice(), deposit, Bank.offers(cost, deposit, profile.score)[offer] if cost > deposit else {})


func ask_sell() -> void:
	sure.title = "Sell this car"
	sure.dialog_text = "Sell the %s for %s?\nIts loan is paid off first." % [title.text, Hud.rupees(profile.worth(index))]
	sure.ok_button_text = "Sell"
	sure.popup_centered()


func sell_now() -> void:
	if profile.sell(index):
		index = profile.active
		refresh()
		chosen.emit(-1)


func show_model(now: Dictionary) -> void:
	build(now.id)
	for id: String in models:
		models[id].visible = id == now.id
	var model: Node3D = models[now.id]
	model.scale = Vector3.ONE
	model.position.y = 0.0
	Builder.repaint(model.get_node("Model"), Cars.COLOURS[now.colour])
	model.get_node("Plates").show_plate(now.plate, now.registered)


func build(id: String) -> void:
	if models.has(id):
		return
	var model := Builder.build({"id": id})
	model.freeze = true
	table.add_child(model)
	model.process_mode = Node.PROCESS_MODE_DISABLED
	models[id] = model


# Before the first visit: build each car once, hidden inside the turntable, and
# read the drive's other models from disk, one at a time.
func prepare_ahead(paths: Array[String]) -> void:
	waiting.assign(Cars.LIST.keys())
	files.append_array(paths)


func fetched(path: String) -> bool:
	if asked != path:
		asked = path
		ResourceLoader.load_threaded_request(path)
		return false
	if ResourceLoader.load_threaded_get_status(path) == ResourceLoader.THREAD_LOAD_IN_PROGRESS:
		return false
	kept.append(ResourceLoader.load_threaded_get(path))
	return true


func _process(delta: float) -> void:
	if is_visible_in_tree():
		table.rotation.y += delta * 0.45
	pause -= delta
	if pause > 0.0:
		return
	pause = 0.1
	if not waiting.is_empty():
		var id: String = waiting[0]
		if fetched("res://assets/vehicles/%s.glb" % Cars.LIST[id].model):
			waiting.pop_front()
	elif not files.is_empty() and fetched(files[0]):
		files.pop_front()
