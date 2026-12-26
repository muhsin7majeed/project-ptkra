extends Control

const Minimap := preload("res://scenes/career/minimap.gd")
const Style := preload("res://scenes/career/style.gd")
const INK := Style.WHITE
const SOFT := Color("c9c5bd")
const GOLD := Style.AMBER

var world: Node3D
var car: RigidBody3D
var map: Minimap
# Everything lies straight on the picture: large where it matters, small else.
var speed: Label = Style.lift(Style.trim(Style.text("", 84, INK, 700, 75), 0.26, 0.34))
var gear: Label = Style.lift(Style.text("", 22, INK, 500))
var wallet: Label = Style.lift(Style.text("", 34, INK, 700, 85))
var clock: Label = Style.lift(Style.text("", 21, INK, 500))
var loan: Label = Style.lift(Style.text("", 19, INK, 400))
var heading: Label = Style.lift(Style.text("", 29, INK, 650))
var detail: Label = Style.lift(Style.text("", 21, INK, 450))
var notice: Label = Style.lift(Style.text("", 23, GOLD, 600))
var offer_route: Label = Style.text("", 28, INK, 650)
var offer_head: Label
var offer_price: Label = Style.text("", 42, GOLD, 700, 85)
var offer_distance: Label = Style.text("", 20, Style.SOFT, 450)
var accept := Button.new()
var decline := Button.new()
var card: PanelContainer
var trip: Control
var speed_box: Control
var pause: Control
var chart: Control
var edges: Array[TextureRect] = []
var notice_time := 0.0
var touch := false
var speech: Label = Style.text("", 24, INK, 450)
var speech_box: PanelContainer
var speech_time := 0.0
var ringer := AudioStreamPlayer.new()
var testing := "" # Name of the car on a test drive.
var action := {} # What the action key does here: text and a callable.
var prompt: Label = Style.lift(Style.text("", 25, INK, 600))
var prompt_box: Control
var prompt_key: Control
var fill_style := Style.box(INK, 0.0, 0.0, 2)
var low_fill := Style.box(Style.WARN, 0.0, 0.0, 2)
var tank := ProgressBar.new()
var tank_note: Label = Style.lift(Style.text("", 17, INK, 500))


static func label(size_px: int, color: Color) -> Label:
	return Style.text("", size_px, color)


static func rupees(amount: int) -> String:
	var digits := str(absi(amount))
	var tail := digits.right(3)
	var head := digits.left(-3)
	while not head.is_empty():
		tail = head.right(2) + "," + tail
		head = head.left(-2)
	return ("-₹" if amount < 0 else "₹") + tail


static func panel_style(color := Color(Style.DARK, 0.72), padding := 14.0) -> StyleBoxFlat:
	var style := StyleBoxFlat.new()
	style.bg_color = color
	style.set_corner_radius_all(4)
	style.set_content_margin_all(padding)
	return style


func setup(owner_world: Node3D) -> void:
	world = owner_world
	car = world.get_node("Car")
	name = "Driving"
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	show_debug(false)
	var credit: Label = world.get_node("HUD/Attribution")
	credit.label_settings = null
	credit.add_theme_font_size_override("font_size", 12)
	credit.modulate = Color(1, 1, 1, 0.65)
	credit.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_LEFT, Control.PRESET_MODE_MINSIZE, 10)
	# A bright sky swallows small light text, so the edges darken a little.
	edge(Rect2(0, 0, 1, 0), Rect2(0, 0, 0, 170), Vector2(0, 0), Vector2(0, 1), 0.5)
	edge(Rect2(1, 1, 0, 0), Rect2(-420, -260, 420, 260), Vector2(1, 1), Vector2(0.15, 0.1), 0.6)
	map = Minimap.new()
	map.name = "Map"
	add_child(map)
	map.position = Vector2(20, 20)
	map.setup(world)
	var purse := stack([wallet, clock, loan], Control.PRESET_TOP_RIGHT)
	for line: Label in [wallet, clock, loan, speed, gear, tank_note]:
		line.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	purse.add_theme_constant_override("separation", -7)
	trip = stack([heading, detail], Control.PRESET_CENTER_TOP)
	for line: Label in [heading, detail, notice]:
		line.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	speed_box = stack([speed, gear, tank, tank_note], Control.PRESET_BOTTOM_RIGHT)
	speed_box.custom_minimum_size.x = 150.0
	# The digits are cut tall and narrow; their font box is taller still.
	speed.custom_minimum_size.y = 1.0
	speed_box.add_theme_constant_override("separation", 3)
	speed.add_theme_constant_override("line_spacing", 0)
	tank.show_percentage = false
	tank.custom_minimum_size.y = 4.0
	tank.add_theme_stylebox_override("background", Style.box(Color(Style.DARK, 0.45), 0.0, 0.0, 2))
	prompt_box = HBoxContainer.new()
	prompt_box.add_theme_constant_override("separation", 14)
	prompt_key = keycap("E")
	prompt_box.add_child(prompt_key)
	prompt_box.add_child(prompt)
	add_child(prompt_box)
	pin(prompt_box, Control.PRESET_CENTER_BOTTOM)
	prompt_box.offset_top = -120.0
	prompt_box.offset_bottom = -120.0
	prompt_box.hide()
	speech.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	speech.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	speech.custom_minimum_size.x = 640.0
	speech_box = panel([speech], Control.PRESET_CENTER_BOTTOM)
	speech_box.offset_top = -34.0
	speech_box.offset_bottom = -34.0
	speech_box.hide()
	ringer.stream = preload("res://assets/audio/car/phone_ring.ogg")
	ringer.volume_db = -14.0
	add_child(ringer)
	add_child(notice)
	notice.set_anchors_and_offsets_preset(Control.PRESET_CENTER_TOP)
	notice.grow_horizontal = Control.GROW_DIRECTION_BOTH
	notice.offset_top = 104.0
	build_card()
	pause = preload("res://scenes/career/pause_menu.gd").new()
	add_child(pause)
	# Added last, so Escape closes the map before it can pause.
	chart = preload("res://scenes/career/map_screen.gd").new()
	add_child(chart)
	chart.setup(world)
	map.opened.connect(chart.toggle)


func edge(anchors: Rect2, offsets: Rect2, from: Vector2, to: Vector2, strength: float) -> void:
	var shadow := TextureRect.new()
	var ramp := GradientTexture2D.new()
	ramp.width = 64
	ramp.height = 64
	ramp.fill_from = from
	ramp.fill_to = to
	ramp.gradient = Gradient.new()
	ramp.gradient.offsets = PackedFloat32Array([0.0, 0.5, 1.0])
	ramp.gradient.colors = PackedColorArray([Color(Style.DARK, strength), Color(Style.DARK, strength * 0.36), Color(Style.DARK, 0.0)])
	shadow.texture = ramp
	shadow.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	shadow.mouse_filter = Control.MOUSE_FILTER_IGNORE
	Style.place(shadow, anchors, offsets)
	add_child(shadow)
	edges.append(shadow)


# Lines of text with nothing behind them.
func stack(lines: Array, corner: Control.LayoutPreset) -> VBoxContainer:
	var column := VBoxContainer.new()
	column.mouse_filter = Control.MOUSE_FILTER_IGNORE
	column.add_theme_constant_override("separation", -4)
	for line: Control in lines:
		column.add_child(line)
	add_child(column)
	pin(column, corner)
	return column


# The key to press, drawn as a small key.
static func keycap(words: String) -> PanelContainer:
	var cap := PanelContainer.new()
	var face := Style.box(GOLD, 11.0, 0.0, 5)
	cap.add_theme_stylebox_override("panel", face)
	cap.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	cap.mouse_filter = Control.MOUSE_FILTER_IGNORE
	cap.add_child(Style.text(words, 22, Style.COAL, 700))
	return cap


func panel(lines: Array, corner: Control.LayoutPreset) -> PanelContainer:
	var box := PanelContainer.new()
	box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	box.add_theme_stylebox_override("panel", panel_style())
	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation", 0)
	for line: Label in lines:
		column.add_child(line)
	box.add_child(column)
	add_child(box)
	pin(box, corner)
	return box


func pin(box: Control, corner: Control.LayoutPreset) -> void:
	box.set_anchors_and_offsets_preset(corner, Control.PRESET_MODE_MINSIZE, 20)
	box.grow_horizontal = Control.GROW_DIRECTION_BEGIN if corner in [Control.PRESET_TOP_RIGHT, Control.PRESET_BOTTOM_RIGHT] else (Control.GROW_DIRECTION_END if corner == Control.PRESET_BOTTOM_LEFT else Control.GROW_DIRECTION_BOTH)
	box.grow_vertical = Control.GROW_DIRECTION_BEGIN if corner in [Control.PRESET_BOTTOM_LEFT, Control.PRESET_BOTTOM_RIGHT, Control.PRESET_CENTER_BOTTOM] else Control.GROW_DIRECTION_END


func build_card() -> void:
	card = PanelContainer.new()
	card.name = "Offer"
	card.add_theme_stylebox_override("panel", Style.box(Color(Style.DARK, 0.78), 22.0, 14.0, 4))
	card.custom_minimum_size.x = 460.0
	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation", 0)
	card.add_child(column)
	offer_head = Style.text("", 19, GOLD, 600, 85)
	column.add_child(offer_head)
	column.add_child(offer_route)
	var facts := HBoxContainer.new()
	facts.add_theme_constant_override("separation", 16)
	facts.add_child(offer_price)
	facts.add_child(offer_distance)
	offer_distance.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	column.add_child(facts)
	var row := HBoxContainer.new()
	row.name = "Choices"
	row.add_theme_constant_override("separation", 12)
	for choice: Array in [[decline, "Pass  (X)"], [accept, "Accept  (E)"]]:
		var button: Button = choice[0]
		button.text = choice[1]
		Style.dress(button, button == accept, 21)
		button.focus_mode = Control.FOCUS_NONE
		button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		row.add_child(button)
	column.add_child(row)
	accept.pressed.connect(func() -> void: world.get_node("TaxiFares").accept_offer())
	decline.pressed.connect(func() -> void: world.get_node("TaxiFares").switch_offer())
	add_child(card)
	pin(card, Control.PRESET_BOTTOM_LEFT)
	card.offset_bottom = -40.0
	card.offset_top = -40.0
	card.hide()


func use_touch() -> void:
	touch = true
	# The right thumb is on the pedals, so speed moves beside the small map.
	pin(speed_box, Control.PRESET_TOP_LEFT)
	speed_box.grow_horizontal = Control.GROW_DIRECTION_END
	speed_box.offset_left = 240.0
	speed_box.custom_minimum_size.x = 110.0
	for line: Label in [speed, gear, tank_note]:
		line.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	prompt_key.hide()
	edges[1].hide()
	accept.get_parent().hide()
	# Both thumbs need the bottom, so requests and talk go to the top.
	pin(card, Control.PRESET_CENTER_TOP)
	speech.custom_minimum_size.x = 440.0
	Style.style(speech, 21)
	speech_box.size = Vector2.ZERO
	pin(speech_box, Control.PRESET_CENTER_TOP)
	speech_box.offset_top = 92.0
	speech_box.offset_bottom = 92.0
	notice.offset_top = 170.0


func show_debug(shown: bool) -> void:
	world.get_node("HUD/Status").visible = shown
	world.get_node("HUD/TripStatus").visible = shown
	if shown:
		world.get_node("HUD/Status").position = Vector2(26, 240)
		world.get_node("HUD/TripStatus").position = Vector2(26, 330)


func say(text: String) -> void:
	notice.text = text
	notice_time = 5.0


# What a passenger says. It stays up long enough to read while driving.
func speak(who: String, words: String) -> void:
	speech.text = "%s:  “%s”" % [who, words]
	speech_time = 4.5 + words.length() * 0.055
	speech_box.show()


func ring(_caller: String) -> void:
	if DisplayServer.get_name() != "headless":
		ringer.play()


func set_money(balance: int, daily: int, owed: int) -> void:
	wallet.text = rupees(balance)
	loan.text = "Pays %s a day" % rupees(daily) if owed > 0 else "No loans"


func offer_action(offered: Dictionary) -> void:
	action = offered
	prompt_box.visible = not offered.is_empty()
	if not offered.is_empty():
		prompt.text = offered.text


func act() -> bool:
	if action.is_empty():
		return false
	var todo: Callable = action.do
	action = {}
	todo.call()
	return true


func show_tank() -> void:
	tank.visible = car.fuel != INF
	tank_note.visible = tank.visible
	if not tank.visible:
		return
	var full: float = preload("res://scenes/career/cars.gd").LIST[car.get_meta(&"choice").id].tank
	tank.value = 100.0 * car.fuel / full
	var low: bool = car.fuel < full * 0.12
	tank.add_theme_stylebox_override("fill", low_fill if low else fill_style)
	tank_note.text = "Empty: find a pump" if car.fuel <= 0.0 else ("Low petrol" if low else "Petrol")


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed(&"debug_readout"):
		show_debug(not world.get_node("HUD/Status").visible)


func _process(delta: float) -> void:
	notice_time = maxf(0.0, notice_time - delta)
	notice.visible = notice_time > 0.0
	speech_time = maxf(0.0, speech_time - delta)
	speech_box.visible = speech_time > 0.0 and prompt_box.visible == false
	# Leave the centre mirror clear from the driver's seat.
	map.scale = Vector2.ONE * (0.8 if world.get_node("Camera").cockpit else 1.0)
	speed.text = "%.0f" % (car.linear_velocity.length() * 3.6)
	gear.text = "km/h  ·  %s" % ("R" if car.reversing else str(car.gear))
	show_tank()
	var fares := world.get_node_or_null("TaxiFares")
	card.visible = false
	if testing:
		map.clear_target()
		trip.visible = true
		heading.text = "Test drive  ·  %s" % testing
		detail.text = "Drive as long as you like. X to go back inside"
		return
	if fares == null and not world.needs_registration:
		trip.visible = false
		return
	if fares == null:
		var bay: Transform3D = world.registration_bay
		map.set_target(bay.origin, true)
		guide("Register your taxi", bay.origin, "Follow the marked route", "Stop in the marked bay")
		return
	if fares.waiting_for_answer():
		card.visible = true
		trip.visible = false
		map.set_target(fares.bays[fares.jobs[fares.offer].from].origin, true)
		var told: Dictionary = fares.card()
		offer_head.text = told.heading
		offer_route.text = "%s  →  %s" % [fares.place(true), fares.place(false)]
		offer_price.text = rupees(fares.jobs[fares.offer].fare)
		offer_distance.text = "%s  ·  %s trip%s" % [told.hint, distance(fares.jobs[fares.offer].metres), "  ·  %s away  ·  %d s" % [distance(map.route_length()), told.left] if is_finite(told.left) else ""]
		return
	if not fares.accepted:
		map.clear_target()
		trip.visible = false
		return
	if fares.trip.stage == 2:
		map.clear_target()
		heading.text = "Fare paid  %s" % rupees(fares.trip.fare)
		detail.text = "%.1f stars%s" % [fares.stars, "  ·  %s tip" % rupees(fares.tip) if fares.tip > 0 else ""]
		trip.visible = true
		return
	var pickup: bool = fares.trip.stage == 0
	var target: Vector3 = fares.trip.pickup_bay.origin if pickup else fares.trip.dropoff_bay.origin
	map.set_target(target, pickup)
	guide(("Pick up at %s" if pickup else "Drop off at %s") % fares.place(pickup), target, "Follow the marked route", "Stop in the marked bay")
	if fares.trip.boarding:
		detail.text = "Passenger boarding, keep still"


func guide(title: String, target: Vector3, far: String, near: String) -> void:
	trip.visible = true
	heading.text = title
	var gap := Vector2(target.x - car.position.x, target.z - car.position.z).length()
	detail.text = near if gap < 28.0 else "%s  ·  %s" % [far, distance(maxf(gap, map.route_length()))]


static func distance(metres: float) -> String:
	return "%.1f km" % (metres / 1000.0) if metres >= 950.0 else "%d m" % (roundi(metres / 10.0) * 10)
