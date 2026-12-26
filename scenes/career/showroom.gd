extends Control

# Buying a car, one question at a time: which car, which colour and version, and
# how to pay. As a garage it shows the player's own cars on the same road.
signal test_requested(choice: Dictionary)
signal bought(choice: Dictionary, deposit: int, offer: Dictionary)
signal chosen(index: int)
signal left

const Cars := preload("res://scenes/career/cars.gd")
const Bank := preload("res://scenes/career/bank.gd")
const Builder := preload("res://scenes/vehicle/car_builder.gd")
const Hud := preload("res://scenes/career/driving_hud.gd")
const Style := preload("res://scenes/career/style.gd")
const Stage := preload("res://scenes/career/road_stage.gd")
const PAGES := ["Car", "Colour", "Payment"]
const DEPOSIT_STEP := 5000

var profile: RefCounted
var selling := true # False shows the player's own cars.
var page := 0
var index := 0
var back_from_test := false
var version := 0
var paint := ""
var wanted := 60000 # What the player chose to put down.
var deposit := 0 # The same, within what this car allows.
var offer := 1
var models := {}
var stage: Stage
var backdrop := ColorRect.new()
var body := VBoxContainer.new() # The words on the left, made anew for each page.
var steps := HBoxContainer.new()
var purse: Label = Style.text("", 26, Style.WHITE, 600)
var credit: Label = Style.text("", 20, Style.WHITE, 500)
var message: Label = Style.text("", 21, Style.SOFT, 400)
var deposit_label: Label
var offer_rows: Array[Button] = []
var foot := HBoxContainer.new()
var total: Label = Style.lift(Style.text("", 36, Style.WHITE, 700, 85))
var main := Button.new()
var test := Button.new()
var sell := Button.new()
var previous := Button.new()
var next := Button.new()
var retreat := Button.new()
var sure := ConfirmationDialog.new()
var waiting: Array[String] = []
var files: Array[String] = []
var asked := ""
var kept: Array[Resource] = []
var pause := 0.0


func _ready() -> void:
	name = "Showroom"
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	backdrop.color = Style.DARK
	backdrop.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(backdrop)
	Style.shade(self, Vector2.ZERO, Vector2.RIGHT, 0.88, 0.62)
	Style.shade(self, Vector2.DOWN, Vector2.ZERO, 0.62, 0.34)
	Style.shade(self, Vector2.ZERO, Vector2.DOWN, 0.42, 0.24)
	body.add_theme_constant_override("separation", 0)
	Style.place(body, Rect2(0, 0, 0, 1), Rect2(60, 92, 440, -116))
	add_child(body)
	steps.add_theme_constant_override("separation", 26)
	steps.set_anchors_and_offsets_preset(Control.PRESET_CENTER_TOP)
	steps.grow_horizontal = Control.GROW_DIRECTION_BOTH
	steps.offset_top = 26.0
	add_child(steps)
	var money := VBoxContainer.new()
	money.add_theme_constant_override("separation", -6)
	Style.place(money, Rect2(1, 0, 0, 0), Rect2(-420, 20, 364, 70))
	for line: Label in [purse, credit]:
		line.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		Style.lift(line)
		money.add_child(line)
	add_child(money)
	Style.dress(retreat, false, 20)
	retreat.pressed.connect(back)
	Style.place(retreat, Rect2(0, 0, 0, 0), Rect2(56, 24, 0, 0))
	add_child(retreat)
	foot.alignment = BoxContainer.ALIGNMENT_END
	Style.place(foot, Rect2(1, 1, 0, 0), Rect2(-760, -98, 704, 60))
	add_child(foot)
	foot.add_child(total)
	foot.add_theme_constant_override("separation", 12)
	for item: Array in [[previous, "", browse.bind(-1)], [next, "", browse.bind(1)], [test, "Test drive", func() -> void: test_requested.emit(choice())], [sell, "Sell", ask_sell], [main, "", forward]]:
		var button: Button = item[0]
		button.text = item[1]
		Style.dress(button, button == main)
		button.pressed.connect(item[2])
		foot.add_child(button)
	previous.icon = Style.icon("caret-left-bold")
	next.icon = Style.icon("caret-right-bold")
	for arrow: Button in [previous, next]:
		arrow.add_theme_constant_override("icon_max_width", 26)
	message.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	sure.confirmed.connect(sell_now)
	add_child(sure)
	hide()


func open(owner_profile: RefCounted, to_sell: bool) -> void:
	profile = owner_profile
	selling = to_sell
	if stage == null:
		stage = Stage.new()
		add_child(stage)
		move_child(stage, 1)
	# After a test drive, the same car and page are still there.
	if not back_from_test:
		index = 0 if selling else profile.active
		version = 0
		paint = ""
		page = 0
	back_from_test = false
	show()
	refresh()
	(main if not main.disabled else next).grab_focus()


# What is on the road now.
func choice() -> Dictionary:
	if not selling:
		return profile.cars[index]
	var id: String = Cars.for_sale()[index]
	return {"id": id, "version": version, "colour": paint if paint else Cars.LIST[id].colour, "plate": "", "registered": false}


func browse(step: int) -> void:
	index = posmod(index + step, Cars.for_sale().size() if selling else profile.cars.size())
	paint = ""
	version = 0
	page = 0
	refresh()


# The amber button: on to the next page, and from the last one, the deal.
func forward() -> void:
	if selling and page < PAGES.size() - 1:
		turn_to(page + 1)
	else:
		act()


func back() -> void:
	if selling and page > 0:
		turn_to(page - 1)
	else:
		left.emit()


func turn_to(which: int) -> void:
	var way := 1.0 if which > page else -1.0
	page = which
	refresh()
	Style.arrive(body, Vector2(34.0 * way, 0))
	if not main.disabled:
		main.grab_focus()
	else:
		retreat.grab_focus()


func _unhandled_input(event: InputEvent) -> void:
	if is_visible_in_tree() and selling and page > 0 and event.is_action_pressed(&"ui_cancel"):
		back()
		get_viewport().set_input_as_handled()


func refresh() -> void:
	var now := choice()
	show_model(now)
	purse.text = Hud.rupees(profile.balance)
	credit.text = "Credit score %d  ·  %s" % [profile.score, Bank.words(profile.score).to_lower()]
	message.text = ""
	total.hide()
	if message.get_parent() != null:
		message.get_parent().remove_child(message)
	clear(body)
	clear(steps)
	offer_rows.clear()
	if selling:
		for i in PAGES.size():
			steps.add_child(Style.text(PAGES[i], 22, Style.AMBER if i == page else Style.SOFT, 650 if i == page else 400))
	retreat.text = "Leave" if page == 0 or not selling else "Back"
	var many: int = Cars.for_sale().size() if selling else profile.cars.size()
	for arrow: Button in [previous, next]:
		arrow.visible = page == 0 and many > 1
	test.visible = selling and page == 0
	sell.visible = not selling
	settle_deposit(now.id)
	if selling:
		[show_car, show_colours, show_payment][page].call(now)
	else:
		show_owned()
	Style.space(body, 14)
	body.add_child(message)


func clear(box: Container) -> void:
	for old in box.get_children():
		box.remove_child(old)
		old.queue_free()


func heading(above: String, words: String, below := "") -> void:
	body.add_child(Style.text(above, 25, Style.AMBER, 600, 80))
	var big := Style.text(words, 92 if words.length() < 9 else 66, Style.WHITE, 700, 75)
	# The font leaves tall gaps; pull the lines together.
	big.custom_minimum_size.y = 96.0
	big.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	big.clip_text = true
	body.add_child(big)
	if below:
		var about := Style.text(below, 22, Style.SOFT, 400)
		about.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		body.add_child(about)
	Style.space(body, 12)


# --- Page 1: which car -----------------------------------------------------

func show_car(now: Dictionary) -> void:
	var spec: Dictionary = Cars.LIST[now.id]
	heading("%s  ·  %s" % [spec.maker, spec.kind], spec.name, spec.about)
	add_facts(now)
	var cost := Cars.price(now.id, version)
	Style.space(body, 12)
	body.add_child(Style.text(Hud.rupees(cost), 42, Style.WHITE, 700, 85))
	body.add_child(Style.text("or %s now, %s a day" % [Hud.rupees(deposit), Hud.rupees(terms()[offer].payment)] if cost > deposit else "You can pay for it in full", 21, Style.SOFT, 400))
	main.text = "Choose"
	main.disabled = refusal() != ""
	message.text = refusal()


func add_facts(now: Dictionary) -> void:
	var spec: Dictionary = Cars.LIST[now.id]
	var extras: Dictionary = Cars.VERSIONS[now.version]
	Style.fact(body, "Top speed", "%d km/h" % (spec.top * lerpf(1.0, extras.torque, 0.4)))
	Style.fact(body, "0 to 60 km/h", "%.1f seconds" % (spec.sprint / extras.torque))
	# Shown at real scale, which the map isn't.
	Style.fact(body, "Mileage", "%.0f km/l" % (Cars.mileage(now.id, now.version) / 0.365))
	Style.fact(body, "Comfort", ["Plain", "Good", "Very good", "Excellent"][clampi(int(Cars.comfort(now.id, now.version) / 0.05), 0, 3)])


# --- Page 2: colour and version --------------------------------------------

func show_colours(now: Dictionary) -> void:
	heading(Cars.LIST[now.id].name, "Colour", "")
	var dots := GridContainer.new()
	dots.columns = 5
	dots.add_theme_constant_override("h_separation", 14)
	dots.add_theme_constant_override("v_separation", 14)
	body.add_child(dots)
	for tone: String in Cars.COLOURS:
		var dot := Button.new()
		dot.tooltip_text = tone.capitalize()
		dot.custom_minimum_size = Vector2(56, 56)
		for state in ["normal", "hover", "pressed"]:
			var look := Style.box(Cars.COLOURS[tone], 0.0, 0.0, 28)
			look.set_border_width_all(4 if now.colour == tone else 1)
			look.border_color = Style.AMBER if now.colour == tone else Color(Style.WHITE, 0.35)
			dot.add_theme_stylebox_override(state, look)
		var ring := Style.ring()
		ring.set_corner_radius_all(33)
		dot.add_theme_stylebox_override("focus", ring)
		dot.pressed.connect(set_paint.bind(tone))
		dots.add_child(dot)
	Style.space(body, 22)
	body.add_child(Style.text("Version", 22, Style.SOFT, 400))
	Style.space(body, 6)
	for i in Cars.VERSIONS.size():
		var extra := Cars.price(now.id, i) - Cars.price(now.id, 0)
		row(Cars.VERSIONS[i].name, "included" if extra == 0 else "+ " + Hud.rupees(extra), Cars.VERSIONS[i].about, i == version, set_version.bind(i))
	total.text = Hud.rupees(Cars.price(now.id, version))
	total.show()
	main.text = "Payment"
	main.disabled = false


# A choice that fills the column: a name, a figure on the right and a note below.
func row(name_: String, figure: String, note: String, picked: bool, action: Callable) -> Button:
	var pick := Button.new()
	pick.custom_minimum_size.y = 64.0
	for state: String in ["normal", "hover", "pressed"]:
		var look := Style.box(Color(Style.WHITE, 0.13 if picked else (0.09 if state == "hover" else 0.04)), 0.0, 0.0, 3)
		look.border_width_left = 4 if picked else 0
		look.border_color = Style.AMBER
		pick.add_theme_stylebox_override(state, look)
	pick.add_theme_stylebox_override("focus", Style.ring())
	pick.pressed.connect(action)
	var top := HBoxContainer.new()
	top.mouse_filter = Control.MOUSE_FILTER_IGNORE
	Style.place(top, Rect2(0, 0, 1, 0), Rect2(16, 3, -30, 32))
	pick.add_child(top)
	var title := Style.text(name_, 24, Style.WHITE, 650)
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	top.add_child(title)
	top.add_child(Style.text(figure, 22, Style.AMBER if picked else Style.WHITE, 600))
	var small := Style.text(note, 16, Style.SOFT, 400)
	small.clip_text = true
	Style.place(small, Rect2(0, 1, 1, 0), Rect2(16, -28, -26, 24))
	pick.add_child(small)
	body.add_child(pick)
	Style.space(body, 6)
	return pick


# --- Page 3: paying --------------------------------------------------------

func show_payment(now: Dictionary) -> void:
	var cost := Cars.price(now.id, version)
	heading(Cars.full_name(now.id, version), Hud.rupees(cost), "%s for the car, %s for registration, permit and insurance." % [Hud.rupees(cost - Cars.REGISTRATION), Hud.rupees(Cars.REGISTRATION)])
	var line := HBoxContainer.new()
	body.add_child(line)
	var words := Style.text("You pay now", 22, Style.SOFT, 400)
	words.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	line.add_child(words)
	deposit_label = Style.text(Hud.rupees(deposit), 28, Style.WHITE, 700)
	line.add_child(deposit_label)
	var bar := HSlider.new()
	Style.dress_slider(bar)
	bar.custom_minimum_size.y = 44.0
	bar.step = DEPOSIT_STEP
	bar.min_value = least(cost)
	bar.max_value = maxi(least(cost), most(cost))
	bar.value = deposit
	bar.editable = bar.max_value > bar.min_value
	# Only the figures change while it moves, so the handle stays in hand.
	bar.value_changed.connect(func(value: float) -> void:
		set_deposit(value)
		deposit_label.text = Hud.rupees(deposit)
		fill_offers())
	body.add_child(bar)
	Style.space(body, 10)
	for i in Bank.TERMS.size():
		offer_rows.append(row("", "", "", i == offer, set_offer.bind(i)))
	fill_offers()


# Writes the loan figures into the three rows and onto the amber button.
func fill_offers() -> void:
	var cost := Cars.price(choice().id, version)
	var loans := terms()
	for i in offer_rows.size():
		var pick := offer_rows[i]
		pick.visible = cost > deposit
		pick.get_child(0).get_child(0).text = "%s a day" % Hud.rupees(loans[i].payment)
		pick.get_child(0).get_child(1).text = "%d days" % loans[i].days
		pick.get_child(1).text = "%.1f%% interest, %s in all" % [loans[i].rate * 100.0, Hud.rupees(loans[i].total + deposit)]
	var no := refusal()
	main.disabled = no != ""
	main.text = "Buy for %s" % Hud.rupees(cost) if cost <= deposit else "Sign for %s now" % Hud.rupees(deposit)
	message.text = no if no else "A steady day brings in about ₹12,000. The bank never takes the car."


func least(cost: int) -> int:
	return ceili(float(Bank.least_deposit(cost)) / DEPOSIT_STEP) * DEPOSIT_STEP


func most(cost: int) -> int:
	return mini(profile.balance / DEPOSIT_STEP * DEPOSIT_STEP, cost)


func settle_deposit(id: String) -> void:
	if not selling:
		return
	var cost := Cars.price(id, version)
	deposit = clampi(wanted, least(cost), maxi(least(cost), most(cost)))
	if cost - deposit < DEPOSIT_STEP and profile.balance >= cost:
		deposit = cost


func terms() -> Array[Dictionary]:
	return Bank.offers(Cars.price(choice().id, version), deposit, profile.score)


func refusal() -> String:
	if deposit > profile.balance:
		return "You need %s for the deposit. Take a few more rides first." % Hud.rupees(deposit) if profile.has_car() else "You need %s for the deposit. Start with a smaller car." % Hud.rupees(deposit)
	var no := Bank.refusal(profile, Cars.price(choice().id, version), deposit)
	return no % Hud.rupees(Bank.available(profile)) if "%s" in no else no


# --- The garage ------------------------------------------------------------

func show_owned() -> void:
	var now: Dictionary = profile.cars[index]
	var loan: Dictionary = profile.loan_for(now.plate)
	heading("Your cars  ·  %d of %d" % [index + 1, profile.cars.size()], Cars.full_name(now.id, now.version).trim_prefix(Cars.LIST[now.id].maker + " "))
	Style.fact(body, "Number", now.plate.replace("|", " ") if now.registered else "Not registered yet")
	Style.fact(body, "Driven", "%s km" % Hud.rupees(int(now.km)).trim_prefix("₹"))
	Style.fact(body, "Worth", Hud.rupees(profile.worth(index)))
	Style.fact(body, "Loan", "%s left, %s a day" % [Hud.rupees(loan.left), Hud.rupees(loan.payment)] if not loan.is_empty() else "None")
	add_facts(now)
	message.text = ""
	main.disabled = false
	main.text = "Drive"
	sell.disabled = profile.cars.size() < 2 or profile.worth(index) < loan.get("left", 0) or Cars.LIST[now.id].has("story")
	if profile.cars.size() < 2:
		message.text = "You can sell it once you have another."
	elif sell.disabled and not loan.is_empty():
		message.text = "It is worth less than its loan, so it can’t be sold yet."


# Picking something makes the page anew; the pad or keyboard stays where it was.
func pick_again(change: Callable) -> void:
	var held := get_viewport().gui_get_focus_owner()
	var spot := held.get_parent().get_path_to(held) if held != null and body.is_ancestor_of(held) else NodePath()
	var place := held.get_index() if held != null else -1
	var home := body.get_path_to(held.get_parent()) if not spot.is_empty() else NodePath()
	var row_of := body.get_children().find(held.get_parent()) if not spot.is_empty() else -1
	change.call()
	refresh()
	if spot.is_empty():
		return
	var parent: Node = body if home == NodePath(".") else body.get_child(row_of)
	(parent.get_child(place) as Control).grab_focus()


func set_version(i: int) -> void:
	pick_again(func() -> void: version = i)


func set_paint(tone: String) -> void:
	pick_again(func() -> void: paint = tone)


func set_offer(i: int) -> void:
	pick_again(func() -> void: offer = i)


func set_deposit(value: float) -> void:
	wanted = int(value)
	settle_deposit(choice().id)


func act() -> void:
	if not selling:
		chosen.emit(index)
		return
	var cost := Cars.price(choice().id, version)
	bought.emit(choice(), deposit, Bank.offers(cost, deposit, profile.score)[offer] if cost > deposit else {})


func ask_sell() -> void:
	sure.title = "Sell this car"
	sure.dialog_text = "Sell the %s for %s?\nIts loan is paid off first." % [Cars.full_name(choice().id, choice().version), Hud.rupees(profile.worth(index))]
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
	stage.table.add_child(model)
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
