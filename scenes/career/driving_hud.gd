extends Control

const Minimap := preload("res://scenes/career/minimap.gd")
const INK := Color("f4f1e6")
const SOFT := Color("b9c4bd")
const GOLD := Color("ffc93c")

var world: Node3D
var car: RigidBody3D
var map: Minimap
var speed := label(40, INK)
var gear := label(16, SOFT)
var wallet := label(24, GOLD)
var clock := label(18, INK)
var loan := label(15, SOFT)
var heading := label(20, INK)
var detail := label(16, SOFT)
var notice := label(17, GOLD)
var offer_route := label(20, INK)
var offer_price := label(26, GOLD)
var offer_distance := label(15, SOFT)
var accept := Button.new()
var decline := Button.new()
var card: PanelContainer
var trip: PanelContainer
var speed_box: PanelContainer
var pause: Control
var chart: Control
var notice_time := 0.0
var touch := false


static func label(size_px: int, color: Color) -> Label:
	var result := Label.new()
	result.add_theme_font_size_override("font_size", size_px)
	result.add_theme_color_override("font_color", color)
	return result


static func rupees(amount: int) -> String:
	var digits := str(absi(amount))
	var tail := digits.right(3)
	var head := digits.left(-3)
	while not head.is_empty():
		tail = head.right(2) + "," + tail
		head = head.left(-2)
	return ("-₹" if amount < 0 else "₹") + tail


static func panel_style(color := Color("14201fd9"), padding := 14.0) -> StyleBoxFlat:
	var style := StyleBoxFlat.new()
	style.bg_color = color
	style.set_corner_radius_all(12)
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
	map = Minimap.new()
	map.name = "Map"
	add_child(map)
	map.position = Vector2(20, 20)
	map.setup(world)
	var purse := panel([wallet, clock, loan], Control.PRESET_TOP_RIGHT)
	for line: Label in purse.get_child(0).get_children():
		line.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	trip = panel([heading, detail], Control.PRESET_CENTER_TOP)
	for line: Label in [heading, detail, notice, speed, gear]:
		line.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	speed_box = panel([speed, gear], Control.PRESET_BOTTOM_RIGHT)
	speed_box.custom_minimum_size.x = 116.0
	notice.add_theme_constant_override("outline_size", 7)
	notice.add_theme_color_override("font_outline_color", Color("14201f"))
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
	card.add_theme_stylebox_override("panel", panel_style(Color("14201ff0"), 18.0))
	card.custom_minimum_size.x = 430.0
	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation", 5)
	card.add_child(column)
	column.add_child(label(15, SOFT))
	(column.get_child(0) as Label).text = "PASSENGER REQUEST  ·  MORE ON THE MAP (M)"
	column.add_child(offer_route)
	var facts := HBoxContainer.new()
	facts.add_theme_constant_override("separation", 14)
	facts.add_child(offer_price)
	facts.add_child(offer_distance)
	offer_distance.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	column.add_child(facts)
	var row := HBoxContainer.new()
	row.name = "Choices"
	row.add_theme_constant_override("separation", 12)
	for choice: Array in [[decline, "Decline  (X)", Color("55646b")], [accept, "Accept  (E)", Color("2f9e55")]]:
		var button: Button = choice[0]
		button.text = choice[1]
		button.focus_mode = Control.FOCUS_NONE
		button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		button.add_theme_font_size_override("font_size", 18)
		button.add_theme_stylebox_override("normal", panel_style(choice[2], 9.0))
		button.add_theme_stylebox_override("hover", panel_style(choice[2].lightened(0.15), 9.0))
		button.add_theme_stylebox_override("pressed", panel_style(choice[2].darkened(0.2), 9.0))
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
	pin(speed_box, Control.PRESET_TOP_LEFT)
	speed_box.grow_horizontal = Control.GROW_DIRECTION_END
	speed_box.offset_left = 236.0
	accept.get_parent().hide()
	pin(card, Control.PRESET_CENTER_BOTTOM)
	card.offset_bottom = -150.0
	card.offset_top = -150.0


func show_debug(shown: bool) -> void:
	world.get_node("HUD/Status").visible = shown
	world.get_node("HUD/TripStatus").visible = shown
	if shown:
		world.get_node("HUD/Status").position = Vector2(26, 240)
		world.get_node("HUD/TripStatus").position = Vector2(26, 330)


func say(text: String) -> void:
	notice.text = text
	notice_time = 5.0


func set_money(balance: int, debt: int) -> void:
	wallet.text = rupees(balance)
	loan.text = "Loan %s" % rupees(debt) if debt > 0 else "Loan paid"


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed(&"debug_readout"):
		show_debug(not world.get_node("HUD/Status").visible)


func _process(delta: float) -> void:
	notice_time = maxf(0.0, notice_time - delta)
	notice.visible = notice_time > 0.0
	# Leave the centre mirror clear from the driver's seat.
	map.scale = Vector2.ONE * (0.8 if world.get_node("Camera").cockpit else 1.0)
	speed.text = "%.0f" % (car.linear_velocity.length() * 3.6)
	gear.text = "km/h  ·  %s" % ("R" if car.reversing else str(car.gear))
	var fares := world.get_node_or_null("TaxiFares")
	card.visible = false
	if fares == null:
		var bay: Transform3D = world.registration_bay
		map.set_target(bay.origin, true)
		guide("Register your taxi", bay.origin, "Follow the coastal road", "Stop in the marked bay")
		return
	if fares.waiting_for_answer():
		card.visible = true
		trip.visible = false
		map.set_target(fares.trip.pickup_bay.origin, true)
		offer_route.text = "%s  →  %s" % [fares.place(true), fares.place(false)]
		offer_price.text = rupees(fares.trip.fare)
		offer_distance.text = "%s trip  ·  pickup %s away" % [distance(fares.jobs[fares.offer].metres), distance(map.route_length())]
		return
	if fares.trip.stage == 2:
		map.clear_target()
		heading.text = "Fare paid  %s" % rupees(fares.trip.fare)
		detail.text = "Smooth ride, %s tip" % rupees(fares.tip) if fares.tip > 0 else "Next request soon"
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
