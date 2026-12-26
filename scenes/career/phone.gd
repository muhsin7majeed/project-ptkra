extends Control

# The driver's phone: the bank, and later the people and the ride app.
signal repaid

const Hud := preload("res://scenes/career/driving_hud.gd")
const Bank := preload("res://scenes/career/bank.gd")
const Cars := preload("res://scenes/career/cars.gd")
const PAGES := ["Bank", "People", "Work"]

var profile: RefCounted
var world: Node3D
var page := "Bank"
var tabs := HBoxContainer.new()
var body := VBoxContainer.new()
var close := Button.new()


func _ready() -> void:
	name = "Phone"
	process_mode = Node.PROCESS_MODE_ALWAYS
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var shade := ColorRect.new()
	shade.color = Color(0.03, 0.06, 0.07, 0.6)
	shade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(shade)
	var case := PanelContainer.new()
	var look: StyleBoxFlat = Hud.panel_style(Color("101a1bfa"), 20.0)
	look.set_corner_radius_all(30)
	look.set_border_width_all(6)
	look.border_color = Color("2b3536")
	case.add_theme_stylebox_override("panel", look)
	case.anchor_left = 0.33
	case.anchor_right = 0.67
	case.anchor_top = 0.06
	case.anchor_bottom = 0.94
	add_child(case)
	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation", 12)
	case.add_child(column)
	tabs.add_theme_constant_override("separation", 8)
	column.add_child(tabs)
	for label: String in PAGES:
		var tab := Button.new()
		tab.name = label
		tab.text = label
		tab.custom_minimum_size.y = 42.0
		tab.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		tab.add_theme_font_size_override("font_size", 17)
		tab.pressed.connect(turn_to.bind(label))
		tabs.add_child(tab)
	var scroll := ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	column.add_child(scroll)
	body.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	body.add_theme_constant_override("separation", 8)
	scroll.add_child(body)
	close.text = "Put away  (Tab)"
	close.custom_minimum_size.y = 44.0
	close.pressed.connect(toggle)
	column.add_child(close)
	hide()


func setup(owner_profile: RefCounted, owner_world: Node3D) -> void:
	profile = owner_profile
	world = owner_world


func _input(event: InputEvent) -> void:
	if event.is_action_pressed(&"open_phone") or (visible and (event.is_action_pressed(&"ui_cancel") or event.is_action_pressed(&"game_pause"))):
		if not visible and (get_tree().paused or not world.can_process()):
			return
		toggle()
		get_viewport().set_input_as_handled()


func toggle() -> void:
	visible = not visible
	get_tree().paused = visible
	preload("res://scenes/career/menu_sounds.gd").tell("open" if visible else "back")
	if visible:
		turn_to(page)
		close.grab_focus()


func open_at(label: String) -> void:
	page = label
	if visible:
		turn_to(label)
	else:
		toggle()


func _exit_tree() -> void:
	if visible:
		get_tree().paused = false


func turn_to(label: String) -> void:
	page = label
	for tab: Button in tabs.get_children():
		tab.disabled = tab.name == label
	for old in body.get_children():
		body.remove_child(old)
		old.queue_free()
	match label:
		"Bank": show_bank()
		"People": show_people()
		"Work": show_work()


func say(text: String, size_px := 17, colour := Hud.INK) -> Label:
	var line: Label = Hud.label(size_px, colour)
	line.text = text
	line.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	body.add_child(line)
	return line


func show_bank() -> void:
	say("Theeram Bank", 24, Hud.GOLD)
	say("Balance  %s" % Hud.rupees(profile.balance), 21)
	say("Credit score %d, %s" % [profile.score, Bank.words(profile.score).to_lower()])
	say("You can borrow %s more. Paying on time, clearing loans and good ratings raise it." % Hud.rupees(Bank.available(profile)), 15, Hud.SOFT)
	if profile.loans.is_empty():
		say("No loans. Everything you earn is yours.")
	for loan: Dictionary in profile.loans:
		var card := PanelContainer.new()
		card.add_theme_stylebox_override("panel", Hud.panel_style(Color("1f2d2c"), 14.0))
		var lines := VBoxContainer.new()
		card.add_child(lines)
		body.add_child(card)
		for text: Array in [[loan.name, 19, Hud.INK], ["%s left of %s" % [Hud.rupees(loan.left), Hud.rupees(loan.payment * loan.days)], 17, Hud.INK], ["%s every morning at 6  ·  %d paid, %d missed" % [Hud.rupees(mini(loan.payment, loan.left)), loan.paid, loan.missed], 15, Hud.SOFT]]:
			var line: Label = Hud.label(text[1], text[2])
			line.text = text[0]
			line.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
			lines.add_child(line)
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 8)
		lines.add_child(row)
		for amount: int in [5000, 25000, loan.left]:
			var pay := Button.new()
			pay.text = "Pay all" if amount == loan.left else "Pay %s" % Hud.rupees(amount)
			pay.disabled = profile.balance < mini(amount, loan.left)
			pay.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			pay.pressed.connect(pay_off.bind(loan, amount))
			row.add_child(pay)


func pay_off(loan: Dictionary, amount: int) -> void:
	profile.repay(loan, amount)
	repaid.emit()
	turn_to("Bank")


func show_people() -> void:
	const People := preload("res://scenes/world/people.gd")
	say("People", 24, Hud.GOLD)
	var met := 0
	for person in People.REGULARS:
		var done: int = profile.people.get(person.id, 0)
		if done == 0:
			continue
		met += 1
		say(person.name, 20)
		say("%s  ·  %d of %d rides together" % [person.about, mini(done, person.story.size()), person.story.size()], 15, Hud.SOFT)
		say("“%s”" % person.story[mini(done, person.story.size()) - 1][1], 16)
	if met < People.REGULARS.size():
		say("%d more people around here may ask for your number." % (People.REGULARS.size() - met) if met > 0 else "Nobody has your number yet. Drive well, and some passengers will ask for it.", 16, Hud.SOFT)


func show_work() -> void:
	const Fares := preload("res://scenes/world/career_fares.gd")
	say(profile.driver, 24, Hud.GOLD)
	say(profile.licence, 15, Hud.SOFT)
	say("Rating  %.1f  from %d rides" % [profile.rating, profile.rides] if profile.rides > 0 else "No rides yet", 20)
	say("%d km driven  ·  today %d rides, %s" % [int(profile.distance), profile.today.rides, Hud.rupees(profile.today.fares + profile.today.tips)], 16, Hud.SOFT)
	say("Next", 20, Hud.GOLD)
	for goal in goals():
		say("•  " + goal)


# What to aim for now. Never more than three.
func goals() -> Array[String]:
	const Fares := preload("res://scenes/world/career_fares.gd")
	const People := preload("res://scenes/world/people.gd")
	var result: Array[String] = []
	if profile.has_car() and not profile.car().registered:
		result.append("Register your car in Thottappally.")
	if profile.rides < Fares.APP_RIDES or profile.rating < Fares.APP_RATING:
		result.append("Reach %d rides and a %.1f rating to join the Vazhi ride app." % [Fares.APP_RIDES, Fares.APP_RATING])
	var uncle: int = profile.people.get("raghavan", 0)
	if profile.rides >= Fares.APP_RIDES and uncle < 4:
		result.append("Keep driving. Someone from your family has heard about you.")
	if profile.cars.size() == 1:
		result.append("Save for a second car. The bank will lend %s more today." % Hud.rupees(Bank.available(profile)))
	elif uncle >= 4:
		result.append("Your uncle is ready to talk about the stand. That road opens in a later version.")
	if result.is_empty():
		result.append("Clear your loans, or just enjoy the road.")
	return result.slice(0, 3)
